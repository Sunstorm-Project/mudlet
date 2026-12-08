// Solaris 7 TMedia stub.  Upstream uses QtMultimedia (QMediaPlayer,
// QAudioOutput) for MSP/GMCP sound + music; we don't ship those modules.
// This stub preserves the class-surface the rest of mudlet calls through
// (Host.cpp creates `mpMedia`, ctelnet.cpp forwards GMCP, others call
// playMedia / stopMedia / pauseMedia / muteMedia / unmuteMedia /
// playingMedia / pausedMedia / purgeMediaCache / parseGMCP).  All the
// bodies are no-ops; the media subsystem is dormant on Solaris 7 until
// the SDL_mixer port lands.
#ifndef MUDLET_TMEDIA_H
#define MUDLET_TMEDIA_H

#include "TMediaData.h"
// Upstream TMedia.h includes "mudlet.h" as part of its header chain;
// several other TUs (TMxpMudlet.cpp) rely on getting mudlet.h via
// TMedia.h's transitive include.  Preserve that contract in the stub.
#include "mudlet.h"

#include <QObject>
#include <QPointer>
#include <QString>
#include <QList>
#include <memory>

class Host;
class QNetworkAccessManager;
class QNetworkReply;
class TMediaPlaylist;

class TMediaPlayer
{
public:
    TMediaPlayer() = default;
    TMediaPlayer(Host*, TMediaData&) {}
    ~TMediaPlayer() = default;

    TMediaData mediaData() const { return mMediaData; }
    void setMediaData(TMediaData& mediaData) { mMediaData = mediaData; }
    bool isInitialized() const { return false; }

private:
    TMediaData mMediaData;
};

class TMedia : public QObject
{
    Q_OBJECT

public:
    Q_DISABLE_COPY(TMedia)
    TMedia(Host* pHost, const QString& profileName);
    ~TMedia() override = default;

    int getMaxUnprunedPlayers() const { return 0; }
    int getMaxAllowedSoundPlayers() const { return 0; }
    int getMaxAllowedMusicPlayers() const { return 0; }
    int getMaxAllowedVideoPlayers() const { return 0; }

    void playMedia(TMediaData&);
    QList<TMediaData> playingMedia(TMediaData&);
    QList<TMediaData> pausedMedia(TMediaData&);
    void pauseMedia(TMediaData&);
    void stopMedia(TMediaData&);
    void parseGMCP(QString& packageMessage, QString& gmcp);
    bool purgeMediaCache();
    void muteMedia(const TMediaData::MediaProtocol mediaProtocol);
    void unmuteMedia(const TMediaData::MediaProtocol mediaProtocol);
    void printClosedCaption(const TMediaData&, const QString&) const {}

private slots:
    void slot_writeFile(QNetworkReply*);

private:
    QPointer<Host> mpHost;
    QString mProfileName;
};

#endif // MUDLET_TMEDIA_H
