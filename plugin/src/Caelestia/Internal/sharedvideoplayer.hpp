#pragma once

#include <qhash.h>
#include <qobject.h>
#include <qpointer.h>
#include <qqmlintegration.h>
#include <qurl.h>

QT_BEGIN_NAMESPACE
class QVideoSink;
QT_END_NAMESPACE

namespace caelestia::internal {

// Decodes one video wallpaper per source and fans the same frames out to
// every screen showing it. Each extra screen then only pays for its own
// VideoOutput texture instead of a whole decoder pipeline.
class SharedVideoPlayer : public QObject {
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(QUrl source READ source WRITE setSource NOTIFY sourceChanged)
    Q_PROPERTY(QObject* sink READ sink WRITE setSink NOTIFY sinkChanged)
    Q_PROPERTY(bool active READ active WRITE setActive NOTIFY activeChanged)

public:
    explicit SharedVideoPlayer(QObject* parent = nullptr);
    ~SharedVideoPlayer() override;

    [[nodiscard]] QUrl source() const;
    void setSource(const QUrl& source);

    [[nodiscard]] QObject* sink() const;
    void setSink(QObject* sink);

    [[nodiscard]] bool active() const;
    void setActive(bool active);

signals:
    void sourceChanged();
    void sinkChanged();
    void activeChanged();

private:
    struct Entry;

    static QHash<QString, Entry*>& entries();

    void subscribe();
    void unsubscribe();

    QUrl m_source;
    QPointer<QVideoSink> m_sink;
    bool m_active = false;
    Entry* m_entry = nullptr;
};

} // namespace caelestia::internal
