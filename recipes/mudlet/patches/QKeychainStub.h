// Report that Solaris 7 has no desktop keychain using QtKeychain job semantics.
#ifndef MUDLET_SOLARIS7_QKEYCHAIN_STUB_H
#define MUDLET_SOLARIS7_QKEYCHAIN_STUB_H

#include <QObject>
#include <QPointer>
#include <QString>
#include <QTimer>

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
    Q_OBJECT

public:
    explicit Job(QObject* parent = nullptr) : QObject(parent) {}
    void start()
    {
        QTimer::singleShot(0, this, [this] {
            QPointer<Job> job(this);
            emit finished(this);
            if (job && job->mAutoDelete) {
                job->deleteLater();
            }
        });
    }
    void setKey(const QString&) {}
    void setAutoDelete(bool autoDelete) { mAutoDelete = autoDelete; }
    void setInsecureFallback(bool) {}
    Error error() const { return NoBackendAvailable; }
    QString errorString() const { return QStringLiteral("Keychain unsupported on Solaris 7"); }
signals:
    void finished(QKeychain::Job* job);

private:
    bool mAutoDelete = true;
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
