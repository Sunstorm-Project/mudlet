// Solaris 7 qtkeychain stub.  Mudlet's mudlet.cpp/h uses QKeychain::Job /
// ReadPasswordJob / DeletePasswordJob to migrate legacy credential
// storage into the OS keychain.  Solaris 7 has no OS keychain, so we
// provide QObject-derived stubs.
//
// Deliberately NO Q_OBJECT: without AUTOMOC wiring in mudlet's
// src/CMakeLists.txt picking up this injected header, moc would never
// generate staticMetaObject/qt_metacall and link would fail.  By
// inheriting QObject publicly we still get setProperty/property/
// deleteLater/qt_metacall (virtual on QObject), which is everything
// mudlet.cpp's migration code calls.  connect() to `finished` is a
// non-signal member function and will no-op at runtime -- fine, the
// migration paths are best-effort on Solaris 7.
#ifndef MUDLET_SOLARIS7_QKEYCHAIN_STUB_H
#define MUDLET_SOLARIS7_QKEYCHAIN_STUB_H

#include <QObject>
#include <QString>

namespace QKeychain {

enum Error {
    NoError = 0,
    EntryNotFound,
    CouldNotDeleteEntry,
    AccessDeniedByUser,
    AccessDenied,
    NoBackendAvailable,
    NotImplemented,
    OtherError,
};

class Job : public QObject
{
public:
    explicit Job(QObject* parent = nullptr) : QObject(parent) {}
    void start() {}
    void setKey(const QString&) {}
    void setAutoDelete(bool) {}
    void setInsecureFallback(bool) {}
    Error error() const { return NoBackendAvailable; }
    QString errorString() const { return QStringLiteral("Keychain unsupported on Solaris 7"); }
    void finished(Job*) {}
};

class ReadPasswordJob : public Job
{
public:
    explicit ReadPasswordJob(const QString&, QObject* parent = nullptr) : Job(parent) {}
    QString textData() const { return {}; }
};

class WritePasswordJob : public Job
{
public:
    explicit WritePasswordJob(const QString&, QObject* parent = nullptr) : Job(parent) {}
    void setTextData(const QString&) {}
};

class DeletePasswordJob : public Job
{
public:
    explicit DeletePasswordJob(const QString&, QObject* parent = nullptr) : Job(parent) {}
};

} // namespace QKeychain

#endif // MUDLET_SOLARIS7_QKEYCHAIN_STUB_H
