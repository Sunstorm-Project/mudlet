// Solaris 7 TMediaPlaylist stub — the upstream class held QList of
// QUrl entries navigated by QMediaPlayer.  With TMedia stubbed out
// nothing ever instantiates this, but TMedia.h's old member declaration
// used it so we keep an empty shell for linker/moc safety.
#ifndef MUDLET_TMEDIAPLAYLIST_H
#define MUDLET_TMEDIAPLAYLIST_H

#include <QObject>

class TMediaPlaylist : public QObject
{
    Q_OBJECT
public:
    explicit TMediaPlaylist(QObject* parent = nullptr) : QObject(parent) {}
    ~TMediaPlaylist() override = default;
};

#endif // MUDLET_TMEDIAPLAYLIST_H
