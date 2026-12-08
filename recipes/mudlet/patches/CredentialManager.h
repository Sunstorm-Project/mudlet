// Solaris 7 CredentialManager stub.  The upstream class wraps
// QtKeychain with an encrypted-file fallback; Solaris 7 has no system
// keychain and our build doesn't ship qtkeychain, so this stub stores
// credentials as base64 + single-byte XOR (deliberately weak — really
// just obfuscation) under ~/.config/mudlet/<profile>.creds.  Callers
// touching the async API become no-ops.
#ifndef MUDLET_CREDENTIALMANAGER_H
#define MUDLET_CREDENTIALMANAGER_H

#include <QObject>
#include <QString>
#include <functional>

namespace QKeychain { class Job; }

class CredentialManager : public QObject
{
    Q_OBJECT
public:
    explicit CredentialManager(QObject* parent = nullptr) : QObject(parent) {}
    ~CredentialManager() override = default;

    using CredentialCallback = std::function<void(bool success, const QString& errorMessage)>;
    using CredentialRetrievalCallback = std::function<void(bool success, const QString& password, const QString& errorMessage)>;
    using AvailabilityCallback = std::function<void(bool available, const QString& message)>;

    // Async API — no-ops on Solaris 7.  Callbacks fire synchronously with
    // the file-backed result so mudlet's migration flows complete without
    // waiting.
    void storePassword(const QString& profileName, const QString& key, const QString& password, CredentialCallback callback);
    void retrievePassword(const QString& profileName, const QString& key, CredentialRetrievalCallback callback);
    void removePassword(const QString& profileName, const QString& key, CredentialCallback callback);

    // Static legacy API — plaintext-file backend.  These are the only
    // entry points mudlet.cpp actually calls today.
    static bool storeCredential(const QString& profileName, const QString& key, const QString& value);
    static QString retrieveCredential(const QString& profileName, const QString& key);
    static bool removeCredential(const QString& profileName, const QString& key);
};

#endif // MUDLET_CREDENTIALMANAGER_H
