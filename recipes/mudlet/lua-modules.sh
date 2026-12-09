# Build the Lua 5.1 extensions used by Mudlet's normal startup.
build_mudlet_lua_modules() (
    set -e
    local install_root="$1"
    local recipe_directory="${PACKAGES_DIR}/mudlet"
    local source_directory="${WORK}/mudlet-lua-modules"
    local modules="${install_root}/lib/mudlet/lua"
    local scripts="${install_root}/share/mudlet/lua"
    local notices="${install_root}/share/doc/mudlet/licenses"
    local checksum archive url source_file

    rm -rf "$source_directory" || exit 1
    mkdir -p "$source_directory" "$modules/brimworks" "$modules/luasql" "$scripts" "$notices" || exit 1
    cd "$source_directory" || exit 1
    while read -r checksum archive url; do
        source_file="${SOURCES}/$archive"
        download "$url" "$source_file" || exit 1
        verify_sha256 "$source_file" "$checksum" || exit 1
        case "$archive" in
            *.src.rock) python3 -m zipfile -e "$source_file" . || exit 1 ;;
            *.tar.gz) tar -xzf "$source_file" || exit 1 ;;
            *) die "Unsupported Mudlet Lua source archive: $archive" ;;
        esac
    done < "$recipe_directory/lua-module-sources.txt"
    tar -xzf lpeg-1.1.0.tar.gz || exit 1
    tar -xzf 0.2.1.tar.gz || exit 1

    local yajl=yajl-2.1.0/src
    mkdir -p include/yajl || exit 1
    cp "$yajl"/api/*.h include/yajl/ || exit 1
    local -a compile_flags=($COMMON_CFLAGS $COMMON_CPPFLAGS -fPIC)
    local -a link_flags=($COMMON_LDFLAGS $COMMON_LIBS)
    compile_module() {
        "$CC" "${compile_flags[@]}" -shared "$@" "${link_flags[@]}"
    }

    compile_module -o "$modules/lfs.so" luafilesystem/src/lfs.c || exit 1
    compile_module -o "$modules/brimworks/zip.so" lua-zip/lua_zip.c -lzip || exit 1
    compile_module -o "$modules/rex_pcre2.so" -DVERSION='"2.9.4"' -DLUA_LIB= -DPCRE2_CODE_UNIT_WIDTH=8 \
        lrexlib/src/common.c lrexlib/src/pcre2/lpcre2.c lrexlib/src/pcre2/lpcre2_f.c -lpcre2-8 || exit 1
    compile_module -o "$modules/luasql/sqlite3.so" luasql-*/src/{luasql,ls_sqlite3}.c -lsqlite3 || exit 1
    compile_module -o "$modules/lua-utf8.so" luautf8-0.2.1/lutf8lib.c || exit 1
    compile_module -o "$modules/yajl.so" -Iinclude lua-yajl-*/lua_yajl.c \
        "$yajl"/{yajl,yajl_alloc,yajl_buf,yajl_encode,yajl_gen,yajl_lex,yajl_parser,yajl_tree}.c -lm || exit 1
    compile_module -o "$modules/lpeg.so" lpeg-1.1.0/{lpcap,lpcode,lpcset,lpprint,lptree,lpvm}.c || exit 1
    cp lpeg-1.1.0/re.lua "$scripts/" || exit 1
    cp lpeg-1.1.0/lpeg.html "$notices/lpeg.html" || exit 1
    cp lrexlib/LICENSE "$notices/lrexlib.txt" || exit 1
    cp lua-yajl-*/LICENSE.md "$notices/lua-yajl.md" || exit 1
    cp lua-zip/README.txt "$notices/lua-zip.txt" || exit 1
    cp luafilesystem/LICENSE "$notices/luafilesystem.txt" || exit 1
    cp luasql-*/doc/us/license.html "$notices/luasql.html" || exit 1
    cp luautf8-0.2.1/LICENSE "$notices/luautf8.txt" || exit 1
    cp yajl-2.1.0/COPYING "$notices/yajl.txt" || exit 1
)
