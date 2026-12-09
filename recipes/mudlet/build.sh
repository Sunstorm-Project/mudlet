PKG_CODE="SSTmdlt"
VERSION="4.20.1"
# Mudlet bundles 6 git submodules (edbee-lib, lcf, dblsqd, qt-ordered-map,
# qt-tags-widget, qtkeychain).  GitHub's release tarball at
# archive/refs/tags/Mudlet-${VERSION}.tar.gz does NOT include submodule
# contents, so we'd hit "fatal: not a git repository" in CMake's
# InitGitSubmodule.cmake.  Instead we `git clone --recursive` at the
# release tag, which ships the pinned submodule commits alongside the
# main tree.
REPO_URL="https://github.com/Mudlet/Mudlet.git"
VERSION_TAG="Mudlet-${VERSION}"
SOURCE_COMMIT="895cdd7f24588625a2bb5e36eb544dd3ae095402"

build_mudlet() {
    banner "Building: mudlet ${VERSION}"
    local staging_destination="${STAGING}/mudlet"
    local source_directory="${WORK}/Mudlet-${VERSION}-src"
    local build_directory="${WORK}/mudlet-build"
    rm -rf "$staging_destination" "${build_directory}"

    ensure_deps mudlet

    # Qt's CMake targets reference plugins and platform headers outside lib/.
    # Standalone builds restore those directories from the pinned Qt archive.
    local qt_directory
    for qt_directory in plugins mkspecs; do
        local qt_staged="${STAGING}/qt6${PREFIX}/${qt_directory}"
        if [ -d "$qt_staged" ]; then
            cp -a "$qt_staged" "${SYSROOT}${PREFIX}/" || die "Unable to stage Qt ${qt_directory}"
        fi
    done

    # DAG jobs use fresh containers. Prepare matching native moc, uic,
    # and rcc from the same Qt recipe that produced the target SDK.
    (
        source "${PACKAGES_DIR}/qt6/build.sh"
        build_qt6 host-tools
    ) || die "Unable to prepare native Qt tools"

    # Git clone the source + submodules at the release tag.  --depth=1
    # keeps the clone fast; submodule.shallow=true makes each submodule
    # fetch only its pinned commit.  If the source dir already exists
    # and is at the pinned commit, skip the clone.
    if [ -d "${source_directory}/.git" ] \
        && [ "$(git -C "${source_directory}" rev-parse --verify HEAD)" = "${SOURCE_COMMIT}" ]; then
        log "  Reusing cached git clone at ${source_directory}"
    else
        rm -rf "${source_directory}"
        log "  Cloning Mudlet ${VERSION_TAG} with submodules..."
        git -c submodule.shallow=true clone \
            --depth=1 --branch "${VERSION_TAG}" --recurse-submodules --shallow-submodules \
            "${REPO_URL}" "${source_directory}" \
            > "${LOGS}/mudlet-clone.log" 2>&1 \
        || { log "  Mudlet git clone FAILED:"; tail -30 "${LOGS}/mudlet-clone.log"; return 1; }
    fi

    if [ "$(git -C "${source_directory}" rev-parse --verify HEAD)" != "${SOURCE_COMMIT}" ]; then
        die "Mudlet source does not match ${SOURCE_COMMIT}"
    fi
    local submodules
    submodules=$(git -C "${source_directory}" submodule status --recursive) \
        || die "Unable to verify Mudlet submodule revisions"
    if [ -z "$submodules" ] || printf '%s\n' "$submodules" | grep -Eq '^[-+U]'; then
        die "Mudlet submodules do not match the pinned source"
    fi

    # --- Solaris 7 patches ---
    cd "${source_directory}"
    log "  Applying Solaris 7 compatibility patches..."
    patch -p1 < "${PACKAGES_DIR}/mudlet/patches/solaris-lua-paths.patch" || return 1
    patch -p1 < "${PACKAGES_DIR}/mudlet/patches/solaris-openssl-backend.patch" || return 1

    # Keep the application buildable without Qt Multimedia on Solaris 7.
    cp "${PACKAGES_DIR}/mudlet/patches/TMedia.h"                 src/TMedia.h
    cp "${PACKAGES_DIR}/mudlet/patches/TMedia.cpp"               src/TMedia.cpp
    cp "${PACKAGES_DIR}/mudlet/patches/TMediaPlaylist.h"         src/TMediaPlaylist.h
    cp "${PACKAGES_DIR}/mudlet/patches/TMediaPlaylist.cpp"       src/TMediaPlaylist.cpp
    cp "${PACKAGES_DIR}/mudlet/patches/TLuaInterpreterMedia.cpp" src/TLuaInterpreterMedia.cpp

    local credential_patch="${PACKAGES_DIR}/mudlet/patches/solaris-credential-cipher.patch"
    if ! patch --batch --reverse --force --dry-run -p1 < "$credential_patch" >/dev/null 2>&1; then
        patch --batch --forward -p1 < "$credential_patch" || die "mudlet credential patch failed"
    fi

    python3 - <<'PY_EOF' || die "mudlet CMakeLists patch failed"
import os

def patch_file(path, transforms, marker):
    if not os.path.isfile(path):
        raise SystemExit(f"mudlet: missing {path}")
    with open(path, "r") as f:
        text = f.read()
    if marker in text:
        return False
    for before, after in transforms:
        if before not in text:
            raise SystemExit(f"mudlet: anchor not found in {path}: {before[:80]!r}")
        text = text.replace(before, after, 1)
    with open(path, "w") as f:
        f.write(text)
    return True

# src/CMakeLists.txt — strip Qt modules we don't build:
#   Multimedia, MultimediaWidgets, UiTools, OpenGL (OpenGL is only used
#   inside USE_3DMAPPER blocks but the top-level QT_LIBS list pulls it
#   in unconditionally), and qt6keychain (bundled 3rdparty/qtkeychain is
#   empty in the GitHub archive — it's a git submodule).
patch_file("src/CMakeLists.txt", [
    (
        "find_package(Qt6 6.4.0 REQUIRED\n"
        "    COMPONENTS Core\n"
        "               Multimedia\n"
        "               MultimediaWidgets\n"
        "               Network\n"
        "               OpenGL\n"
        "               UiTools\n"
        "               Widgets\n"
        "               Concurrent\n"
        "               Core5Compat)\n",
        "# Solaris 7: drop Multimedia/MultimediaWidgets (SDL_mixer port TBD)\n"
        "# and OpenGL (only used under USE_3DMAPPER which is OFF).  Keep\n"
        "# UiTools (qttools-built now in our Qt6 super-build).\n"
        "find_package(Qt6 6.4.0 REQUIRED\n"
        "    COMPONENTS Core\n"
        "               Network\n"
        "               UiTools\n"
        "               Widgets\n"
        "               Concurrent\n"
        "               Core5Compat)\n",
    ),
    (
        "set(QT_LIBS Qt6::Concurrent\n"
        "              Qt6::Core\n"
        "              Qt6::Network\n"
        "              Qt6::Multimedia\n"
        "              Qt6::MultimediaWidgets\n"
        "              Qt6::OpenGL\n"
        "              Qt6::UiTools\n"
        "              Qt6::Widgets\n"
        "              Qt6::Core5Compat\n"
        "              qt6keychain)\n",
        "set(QT_LIBS Qt6::Concurrent\n"
        "              Qt6::Core\n"
        "              Qt6::Network\n"
        "              Qt6::UiTools\n"
        "              Qt6::Widgets\n"
        "              Qt6::Core5Compat)\n"
        "if(USE_3DMAPPER)\n"
        "  list(APPEND QT_LIBS Qt6::OpenGL)\n"
        "endif()\n",
    ),
    (
        "if(NOT USE_OWN_QTKEYCHAIN)\n"
        "  # Only use this when we are using a system package and NOT our own local build\n"
        "  find_package(Qt${QT_MAJOR_VERSION}Keychain REQUIRED)\n",
        "# Solaris 7: use the credential manager file backend.\n"
        "if(FALSE AND NOT USE_OWN_QTKEYCHAIN)\n"
        "  find_package(Qt${QT_MAJOR_VERSION}Keychain REQUIRED)\n",
    ),
], marker="# Solaris 7: drop Multimedia/MultimediaWidgets")

# Top-level CMakeLists.txt: skip translations subdir (requires
# Qt6LinguistTools host pkg, which our Stage 1 Qt build doesn't
# ship because mudlet.ts translation builds are scope-creep).
# English UI only until someone needs non-ASCII locales on SPARC.
# Also drop test/ -- it find_package(Qt6 Multimedia REQUIRED).
patch_file("CMakeLists.txt", [
    (
        "add_subdirectory(translations/translated)",
        "# Solaris 7: translations dropped\n"
        "# add_subdirectory(translations/translated)",
    ),
    (
        "add_subdirectory(test)",
        "# Solaris 7: test/ dropped (requires Qt6::Multimedia)\n"
        "# add_subdirectory(test)",
    ),
], marker="Solaris 7: translations dropped")

# Drop the qm.qrc Qt resource -- it lists translations/translated/*.qm
# files that don't exist because we dropped the translations subdir.
# Without this, mudlet_core_autogen looks for mudlet_es_ES.qm etc and
# make errors out.  Replace both the configure_file (copies into build
# dir) and the target_sources entry with no-ops.
patch_file("src/CMakeLists.txt", [
    (
        'configure_file("${mudlet_SOURCE_DIR}/translations/translated/qm.qrc" "${mudlet_BINARY_DIR}/translations/translated/qm.qrc" COPYONLY)',
        '# Solaris 7: qm.qrc translation bundle dropped',
    ),
    (
        'target_sources(${LIB_MUDLET_TARGET} PUBLIC "${mudlet_BINARY_DIR}/translations/translated/qm.qrc")',
        '# Solaris 7: qm.qrc translation bundle dropped (target_sources)',
    ),
], marker="Solaris 7: qm.qrc translation bundle dropped")

# edbee-lib's textmargincomponent.cpp calls
#   controller->moveCaretTo(line, 0, false)
# where `line` is size_t and there are two overloads:
#   moveCaretTo(ptrdiff_t line, ptrdiff_t col, ...)
#   moveCaretTo(size_t line, size_t col, ...)
# On Solaris 7 SPARC 32-bit, size_t (unsigned int) and int are distinct,
# and neither overload wins without a conversion, so the call is
# ambiguous.  On 64-bit Linux size_t == unsigned long which is different
# enough from ptrdiff_t (long) to pick the size_t overload outright.
# Cast the column `0` to size_t at each call site to disambiguate.
tm_cpp = "3rdparty/edbee-lib/edbee-lib/edbee/views/components/textmargincomponent.cpp"
patch_file(tm_cpp, [
    (
        "controller->moveCaretTo(startLine_ + 1, 0, false);",
        "controller->moveCaretTo(startLine_ + 1, size_t(0), false);",
    ),
    (
        "controller->moveCaretTo(line, 0, true);",
        "controller->moveCaretTo(line, size_t(0), true);",
    ),
    (
        "controller->moveCaretTo(line + 1, 0, true);\n        }",
        "controller->moveCaretTo(line + 1, size_t(0), true);\n        }",
    ),
    (
        "controller->moveCaretTo(line, 0, false);",
        "controller->moveCaretTo(line, size_t(0), false);",
    ),
    (
        "controller->moveCaretTo(line + 1, 0, true);\n    startLine_",
        "controller->moveCaretTo(line + 1, size_t(0), true);\n    startLine_",
    ),
], marker="controller->moveCaretTo(startLine_ + 1, size_t(0)")

# TConsole.h / TLabel.h each declare `QVideoWidget* mpVideoWidget = nullptr`
# and include <QVideoWidget>.  QVideoWidget is from QtMultimediaWidgets
# which we don't ship.  The pointer is only ever nullptr (the code that
# would assign it lives in the multimedia path we disabled), so replace
# the header include with a forward declaration.
for vid_header in ("src/TConsole.h", "src/TLabel.h"):
    patch_file(vid_header, [
        (
            "#include <QVideoWidget>",
            "// Solaris 7: QtMultimediaWidgets not shipped — forward-decl only\n"
            "class QVideoWidget;",
        ),
    ], marker="Solaris 7: QtMultimediaWidgets not shipped")

# mudlet.h's keychain includes -- INCLUDE_OWN_QT6_KEYCHAIN path points at
# 3rdparty/qtkeychain (not built), #else path wants <qt6keychain/keychain.h>
# (system pkg we don't ship).  Our QKeychainStub.h already provides the
# QKeychain:: types, so replace the #if/#else block with a stub include.
patch_file("src/mudlet.h", [
    (
        "#if defined(INCLUDE_OWN_QT6_KEYCHAIN)\n"
        "#include <../3rdparty/qtkeychain/keychain.h>\n"
        "#else\n"
        "#include <qt6keychain/keychain.h>\n"
        "#endif",
        '#include "QKeychainStub.h" // Solaris 7 keychain backend',
    ),
], marker="// Solaris 7 keychain backend")

# TAstar.h has `using namespace boost;` at file scope which pulls Boost's
# `template<int> class uint_t` into the global namespace.  Every TU that
# transitively includes TAstar.h and later pulls Solaris `sys/cred.h`
# (which uses bare `uint_t`) sees ambiguity between Solaris's typedef
# and Boost's template.  The header already qualifies everything with
# `boost::` explicitly, so the using is redundant — drop it.
patch_file("src/TAstar.h", [
    (
        "using namespace boost;",
        "// Solaris 7: using namespace boost; removed to avoid uint_t clash",
    ),
], marker="Solaris 7: using namespace boost; removed")

# mudlet.cpp:76 has a bare `#include <QMediaPlayer>` that our TMedia
# stubs don't cover.  Replace with a comment.
patch_file("src/mudlet.cpp", [
    (
        "#include <QMediaPlayer>",
        "// Solaris 7: QMediaPlayer not shipped — handled via TMedia stub",
    ),
], marker="Solaris 7: QMediaPlayer not shipped")

# ctelnet.cpp's TCP keepalive tuning uses TCP_KEEPIDLE / TCP_KEEPINTVL /
# TCP_KEEPCNT (Linux-specific).  Solaris 7 has only TCP_KEEPALIVE and
# uses system-wide defaults for interval/count.  Treat Solaris like
# macOS (TCP_KEEPALIVE only) and skip the INTVL/CNT setsockopts.
patch_file("src/ctelnet.cpp", [
    (
        "#if defined(Q_OS_MACOS)\n"
        "    // TCP_KEEPIDLE is TCP_KEEPALIVE on MacOs\n"
        "    setsockopt(socketHandle, IPPROTO_TCP, TCP_KEEPALIVE, &timeout, sizeof(timeout));\n"
        "#elif defined(Q_OS_OPENBSD)\n",
        "#if defined(Q_OS_MACOS) || defined(Q_OS_SOLARIS)\n"
        "    // TCP_KEEPIDLE is TCP_KEEPALIVE on MacOS and Solaris 7.\n"
        "    setsockopt(socketHandle, IPPROTO_TCP, TCP_KEEPALIVE, &timeout, sizeof(timeout));\n"
        "#elif defined(Q_OS_OPENBSD)\n",
    ),
    (
        "#if !defined(Q_OS_OPENBSD)\n"
        "    // There does not appear to be a per-socket options for these on OpenBSD\n"
        "    // only system wide one:\n"
        "\n"
        "    // Interval between keep-alives, in seconds:\n"
        "    setsockopt(socketHandle, IPPROTO_TCP, TCP_KEEPINTVL, &interval, sizeof(interval));\n"
        "    // Number of failed keep alives before forcing a close:\n"
        "    setsockopt(socketHandle, IPPROTO_TCP, TCP_KEEPCNT, &count, sizeof(count));\n"
        "#endif // !defined(Q_OS_OPENBSD)\n",
        "#if !defined(Q_OS_OPENBSD) && !defined(Q_OS_SOLARIS)\n"
        "    // Solaris 7 lacks per-socket TCP_KEEPINTVL / TCP_KEEPCNT -- falls\n"
        "    // back to system-wide tcp_keepalive_* settings.\n"
        "\n"
        "    // Interval between keep-alives, in seconds:\n"
        "    setsockopt(socketHandle, IPPROTO_TCP, TCP_KEEPINTVL, &interval, sizeof(interval));\n"
        "    // Number of failed keep alives before forcing a close:\n"
        "    setsockopt(socketHandle, IPPROTO_TCP, TCP_KEEPCNT, &count, sizeof(count));\n"
        "#endif // !defined(Q_OS_OPENBSD) && !defined(Q_OS_SOLARIS)\n",
    ),
], marker="Solaris 7 lacks per-socket TCP_KEEPINTVL")

# mudlet.cpp uses Linux's struct sysinfo (totalram/mem_unit) to query
# physical memory.  Solaris has a DIFFERENT struct sysinfo (sysinfo(2)
# syscall for name_to_sysnum etc.) and no totalram field.  Use
# sysconf(_SC_PHYS_PAGES) * sysconf(_SC_PAGE_SIZE) on Solaris instead,
# which is portable and accurate.
patch_file("src/mudlet.cpp", [
    (
        "#elif defined(Q_OS_UNIX)\n"
        "    // Including both GNU/Linux and FreeBSD:\n"
        "    // Prefer sysctl() over sysconf() except sysctl() HW_REALMEM and HW_PHYSMEM\n"
        "    // return static_cast<int64_t>(sysconf(_SC_PHYS_PAGES)) * static_cast<int64_t>(sysconf(_SC_PAGE_SIZE));\n"
        "    struct sysinfo memInfo;\n"
        "    sysinfo(&memInfo);\n"
        "    int64_t const total = memInfo.totalram;\n"
        "    return total * static_cast<int64_t>(memInfo.mem_unit);\n",
        "#elif defined(Q_OS_SOLARIS)\n"
        "    // Solaris 7: sysconf path is the only portable option.\n"
        "    return static_cast<int64_t>(sysconf(_SC_PHYS_PAGES))\n"
        "         * static_cast<int64_t>(sysconf(_SC_PAGE_SIZE));\n"
        "#elif defined(Q_OS_UNIX)\n"
        "    // Including both GNU/Linux and FreeBSD:\n"
        "    struct sysinfo memInfo;\n"
        "    sysinfo(&memInfo);\n"
        "    int64_t const total = memInfo.totalram;\n"
        "    return total * static_cast<int64_t>(memInfo.mem_unit);\n",
    ),
], marker="Solaris 7: sysconf path is the only portable option")

# TMap.cpp uses unqualified boost::num_vertices / astar_search /
# predecessor_map / distance_map inside findPath().  Before our patch
# these resolved via `using namespace boost;` in TAstar.h (pulled in
# via TMap.h -> TAstar.h).  We removed that using to fix the Solaris
# uint_t clash, so TMap.cpp now fails.  Inject a function-local
# `using namespace boost;` inside TMap::findPath -- contained in one
# function body, doesn't pollute other TUs.
patch_file("src/TMap.cpp", [
    (
        "bool TMap::findPath(int from, int to)\n"
        "{",
        "bool TMap::findPath(int from, int to)\n"
        "{\n"
        "    // Solaris 7: local using -- TAstar.h no longer does `using\n"
        "    // namespace boost` at file scope (uint_t clash with sys/types.h).\n"
        "    using namespace boost;",
    ),
], marker="Solaris 7: local using -- TAstar.h no longer does")

# Keep upstream credential handling and report the absent desktop keychain.
patch_file("src/CredentialManager.cpp", [
    (
        '#if defined(INCLUDE_OWN_QT6_KEYCHAIN)\n'
        '#include "../3rdparty/qtkeychain/keychain.h"\n'
        '#else\n'
        '#include <qt6keychain/keychain.h>\n'
        '#endif',
        '#include "QKeychainStub.h"',
    ),
    (
        '    // Otherwise, prefer keychain for better security\n'
        '    qDebug() << "CredentialManager: Using keychain storage";\n'
        '    return true;',
        '    // Solaris 7 has no desktop keychain.\n'
        '    return false;',
    ),
    (
        '            testJob->error() == QKeychain::OtherError)',
        '            testJob->error() == QKeychain::NoBackendAvailable ||\n'
        '            testJob->error() == QKeychain::OtherError)',
    ),
], marker="// Solaris 7 has no desktop keychain.")

patch_file("src/CMakeLists.txt", [
    ("    SecureStringUtils.h\n", "    SecureStringUtils.h\n    QKeychainStub.h\n"),
], marker="    QKeychainStub.h\n")
patch_file("src/CMakeLists.txt", [
    ("target_link_libraries(\n        ${LIB_MUDLET_TARGET}\n        communi",
     "find_package(OpenSSL REQUIRED COMPONENTS Crypto)\n\n"
     "target_link_libraries(\n        ${LIB_MUDLET_TARGET}\n        OpenSSL::Crypto\n        communi"),
], marker="        OpenSSL::Crypto\n")
patch_file("src/CMakeLists.txt", [
    ("find_package(OpenSSL REQUIRED COMPONENTS Crypto)\n",
     "find_package(OpenSSL REQUIRED COMPONENTS Crypto)\n"
     "find_package(BZip2 REQUIRED)\n"
     "find_package(LibLZMA REQUIRED)\n"),
    ("        ZIP::ZIP\n", "        ZIP::ZIP\n        BZip2::BZip2\n        LibLZMA::LibLZMA\n"),
], marker="        LibLZMA::LibLZMA\n")
PY_EOF

    # translation-stats.json is normally produced by a Lua script run
    # during the translations build we disabled.  src/mudlet.qrc embeds
    # it as a Qt resource and src/mudlet.cpp:1356 reads it at runtime.
    # Write an empty JSON so the resource exists; mudlet gets a null
    # stats object, which its code handles as "no translations".
    mkdir -p "${source_directory}/translations/translated"
    : > "${source_directory}/translations/translated/translation-stats.json"
    echo '{}' > "${source_directory}/translations/translated/translation-stats.json"

    cp "${PACKAGES_DIR}/mudlet/patches/QKeychainStub.h" src/QKeychainStub.h

    mkdir -p "${build_directory}"
    cd "${build_directory}"

    log "  Configuring Mudlet with cmake..."
    WITH_3DMAPPER=NO WITH_OWN_QTKEYCHAIN=NO cmake \
        -DCMAKE_SYSTEM_NAME=SunOS \
        -DCMAKE_C_COMPILER="${CC}" \
        -DCMAKE_CXX_COMPILER="${CXX}" \
        -DCMAKE_FIND_ROOT_PATH="${SYSROOT};${SYSROOT}${PREFIX}" \
        -DCMAKE_FIND_ROOT_PATH_MODE_PROGRAM=NEVER \
        -DCMAKE_FIND_ROOT_PATH_MODE_LIBRARY=ONLY \
        -DCMAKE_FIND_ROOT_PATH_MODE_INCLUDE=ONLY \
        -DCMAKE_INSTALL_PREFIX="${PREFIX}" \
        -DCMAKE_C_FLAGS="${COMMON_CFLAGS} ${COMMON_CPPFLAGS}" \
        -DCMAKE_CXX_FLAGS="${COMMON_CFLAGS} ${COMMON_CPPFLAGS} -std=c++20 -fpermissive -Wno-error" \
        -DCMAKE_EXE_LINKER_FLAGS="${COMMON_LDFLAGS} ${COMMON_LIBS} -lssl -lcrypto -Wl,--export-dynamic-symbol=lua*" \
        -DCMAKE_SHARED_LINKER_FLAGS="${COMMON_LDFLAGS} ${COMMON_LIBS} -lssl -lcrypto" \
        -DOPENSSL_ROOT_DIR="${SYSROOT}${PREFIX}" \
        -DQT_HOST_PATH="${WORK}/qt6-host-install" \
        -DQt6_DIR="${SYSROOT}${PREFIX}/lib/cmake/Qt6" \
        -DWITH_UPDATER=OFF \
        -DWITH_3DMAPPER=OFF \
        -DUSE_3DMAPPER=OFF \
        -DUSE_SHADER_HOT_RELOAD=OFF \
        -DWITH_SENTRY=OFF \
        -DUSE_OWN_QTKEYCHAIN=OFF \
        -DUSE_SANITIZER="" \
        -DCMAKE_DISABLE_FIND_PACKAGE_Sparkle=ON \
        -DCMAKE_DISABLE_FIND_PACKAGE_Qt6TextToSpeech=ON \
        -DCMAKE_DISABLE_FIND_PACKAGE_Qt6Multimedia=ON \
        -DCMAKE_DISABLE_FIND_PACKAGE_Qt6MultimediaWidgets=ON \
        -DCMAKE_DISABLE_FIND_PACKAGE_Qt6UiTools=OFF \
        -DCMAKE_DISABLE_FIND_PACKAGE_Qt6OpenGL=ON \
        -DBoost_INCLUDE_DIR="${SYSROOT}${PREFIX}/include" \
        "${source_directory}" \
        > "${LOGS}/mudlet-cmake.log" 2>&1 \
    || { log "  Mudlet cmake FAILED:"; tail -80 "${LOGS}/mudlet-cmake.log"; return 1; }

    log "  Building Mudlet..."
    logged_make "${LOGS}/mudlet-make.log" -j"${NPROC}" || return 1

    log "  Installing Mudlet to staging..."
    logged_make "${LOGS}/mudlet-install.log" install DESTDIR="${staging_destination}" || return 1

    source "${PACKAGES_DIR}/mudlet/lua-modules.sh"
    log "  Building pinned Mudlet Lua modules..."
    build_mudlet_lua_modules "${staging_destination}${PREFIX}" > "${LOGS}/mudlet-lua-modules.log" 2>&1 \
        || { tail -50 "${LOGS}/mudlet-lua-modules.log"; return 1; }

    pkg_staging "${PKG_CODE}" "${VERSION}" "${staging_destination}" "${PACKAGES_DIR}/mudlet"
}
