// Solaris 7 CredentialManager stub.  See CredentialManager.h.
#include "CredentialManager.h"

// QObject complete types for the same reason as TMedia.cpp -- QPointer
// specialisations need the full type at instantiation.  CredentialManager
// itself is a QObject but doesn't hold QPointer members; include guards
// against future additions.

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QStandardPaths>

static const quint8 kXorKey = 0x5a;

static QString credentialFilePath(const QString& profileName)
{
    const QString configDir = QStandardPaths::writableLocation(QStandardPaths::AppConfigLocation);
    QDir().mkpath(configDir);
    return configDir + QLatin1Char('/') + profileName + QStringLiteral(".creds");
}

static QByteArray obfuscate(const QByteArray& in)
{
    QByteArray out(in);
    for (int i = 0; i < out.size(); ++i) {
        out[i] = out[i] ^ kXorKey;
    }
    return out.toBase64();
}

static QByteArray deobfuscate(const QByteArray& in)
{
    QByteArray out = QByteArray::fromBase64(in);
    for (int i = 0; i < out.size(); ++i) {
        out[i] = out[i] ^ kXorKey;
    }
    return out;
}

bool CredentialManager::storeCredential(const QString& profileName, const QString& key, const QString& value)
{
    QFile file(credentialFilePath(profileName));
    // Read existing key/value lines; replace or append our entry.
    QList<QPair<QString, QString>> entries;
    if (file.open(QIODevice::ReadOnly | QIODevice::Text)) {
        while (!file.atEnd()) {
            const QByteArray line = file.readLine().trimmed();
            const int sep = line.indexOf('=');
            if (sep > 0) {
                const QString existingKey = QString::fromUtf8(line.left(sep));
                if (existingKey != key) {
                    entries.append({existingKey, QString::fromUtf8(line.mid(sep + 1))});
                }
            }
        }
        file.close();
    }
    entries.append({key, QString::fromLatin1(obfuscate(value.toUtf8()))});
    if (!file.open(QIODevice::WriteOnly | QIODevice::Truncate | QIODevice::Text)) {
        return false;
    }
    file.setPermissions(QFileDevice::ReadOwner | QFileDevice::WriteOwner);
    for (const auto& e : entries) {
        file.write(e.first.toUtf8());
        file.write("=");
        file.write(e.second.toUtf8());
        file.write("\n");
    }
    return true;
}

QString CredentialManager::retrieveCredential(const QString& profileName, const QString& key)
{
    QFile file(credentialFilePath(profileName));
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
        return {};
    }
    while (!file.atEnd()) {
        const QByteArray line = file.readLine().trimmed();
        const int sep = line.indexOf('=');
        if (sep > 0 && QString::fromUtf8(line.left(sep)) == key) {
            return QString::fromUtf8(deobfuscate(line.mid(sep + 1)));
        }
    }
    return {};
}

bool CredentialManager::removeCredential(const QString& profileName, const QString& key)
{
    QFile file(credentialFilePath(profileName));
    if (!file.exists()) {
        return true;
    }
    QList<QPair<QString, QString>> kept;
    if (file.open(QIODevice::ReadOnly | QIODevice::Text)) {
        while (!file.atEnd()) {
            const QByteArray line = file.readLine().trimmed();
            const int sep = line.indexOf('=');
            if (sep > 0 && QString::fromUtf8(line.left(sep)) != key) {
                kept.append({QString::fromUtf8(line.left(sep)), QString::fromUtf8(line.mid(sep + 1))});
            }
        }
        file.close();
    }
    if (!file.open(QIODevice::WriteOnly | QIODevice::Truncate | QIODevice::Text)) {
        return false;
    }
    for (const auto& e : kept) {
        file.write(e.first.toUtf8());
        file.write("=");
        file.write(e.second.toUtf8());
        file.write("\n");
    }
    return true;
}

void CredentialManager::storePassword(const QString& profileName, const QString& key, const QString& password, CredentialCallback callback)
{
    const bool ok = storeCredential(profileName, key, password);
    if (callback) {
        callback(ok, ok ? QString() : QStringLiteral("file write failed"));
    }
}

void CredentialManager::retrievePassword(const QString& profileName, const QString& key, CredentialRetrievalCallback callback)
{
    const QString pw = retrieveCredential(profileName, key);
    if (callback) {
        callback(!pw.isEmpty(), pw, pw.isEmpty() ? QStringLiteral("not found") : QString());
    }
}

void CredentialManager::removePassword(const QString& profileName, const QString& key, CredentialCallback callback)
{
    const bool ok = removeCredential(profileName, key);
    if (callback) {
        callback(ok, ok ? QString() : QStringLiteral("file write failed"));
    }
}
