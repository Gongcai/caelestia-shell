#include "sharedvideoplayer.hpp"

#include <qdebug.h>
#include <qlist.h>
#include <qmediaplayer.h>
#include <qvideoframe.h>
#include <qvideosink.h>
#include <utility>

namespace caelestia::internal {

struct SharedVideoPlayer::Entry : QObject {
    explicit Entry(const QUrl& videoSource)
        : QObject(nullptr)
        , source(videoSource)
        , player(new QMediaPlayer(this))
        , sink(new QVideoSink(this)) {
        player->setVideoOutput(sink);
        player->setLoops(QMediaPlayer::Infinite);
        player->setSource(videoSource);

        QObject::connect(
            player, &QMediaPlayer::errorOccurred, this, [](QMediaPlayer::Error error, const QString& errorString) {
                if (error != QMediaPlayer::NoError)
                    qWarning("Failed to play video wallpaper: %s", qUtf8Printable(errorString));
            });

        QObject::connect(sink, &QVideoSink::videoFrameChanged, this, [this](const QVideoFrame& frame) {
            for (auto* client : std::as_const(clients)) {
                if (client && client->m_sink)
                    client->m_sink->setVideoFrame(frame);
            }
        });
    }

    QUrl source;
    QMediaPlayer* player;
    QVideoSink* sink;
    QList<SharedVideoPlayer*> clients;
};

QHash<QString, SharedVideoPlayer::Entry*>& SharedVideoPlayer::entries() {
    static QHash<QString, Entry*> map;
    return map;
}

SharedVideoPlayer::SharedVideoPlayer(QObject* parent)
    : QObject(parent) {}

SharedVideoPlayer::~SharedVideoPlayer() {
    unsubscribe();
}

QUrl SharedVideoPlayer::source() const {
    return m_source;
}

void SharedVideoPlayer::setSource(const QUrl& source) {
    if (m_source == source)
        return;

    unsubscribe();
    m_source = source;
    emit sourceChanged();
    subscribe();
}

QObject* SharedVideoPlayer::sink() const {
    return m_sink.data();
}

void SharedVideoPlayer::setSink(QObject* sink) {
    auto* const videoSink = qobject_cast<QVideoSink*>(sink);
    if (m_sink == videoSink)
        return;

    unsubscribe();
    m_sink = videoSink;
    emit sinkChanged();
    subscribe();
}

bool SharedVideoPlayer::active() const {
    return m_active;
}

void SharedVideoPlayer::setActive(bool active) {
    if (m_active == active)
        return;

    m_active = active;
    emit activeChanged();
    if (m_active)
        subscribe();
    else
        unsubscribe();
}

void SharedVideoPlayer::subscribe() {
    if (!m_active || m_entry || m_source.isEmpty() || !m_sink)
        return;

    const auto key = m_source.toString();
    auto& map = entries();
    auto* entry = map.value(key);
    if (!entry) {
        entry = new Entry(m_source);
        map.insert(key, entry);
        entry->player->play();
    }

    entry->clients.append(this);
    m_entry = entry;

    const auto frame = entry->sink->videoFrame();
    if (frame.isValid())
        m_sink->setVideoFrame(frame);
}

void SharedVideoPlayer::unsubscribe() {
    if (m_sink)
        m_sink->setVideoFrame(QVideoFrame());

    if (!m_entry)
        return;

    auto* const entry = m_entry;
    m_entry = nullptr;
    entry->clients.removeAll(this);

    if (entry->clients.isEmpty()) {
        entries().remove(entry->source.toString());
        // Pausing or stopping QMediaPlayer retains FFmpeg's hardware decoder
        // context and frame pool in VRAM; clearing the source releases them.
        entry->player->stop();
        entry->player->setSource(QUrl());
        entry->sink->setVideoFrame(QVideoFrame());
        entry->deleteLater();
    }
}

} // namespace caelestia::internal
