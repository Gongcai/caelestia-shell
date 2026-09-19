#pragma once

#include <qmutex.h>
#include <qobject.h>
#include <qset.h>
#include <qsize.h>
#include <qstring.h>

class QImage;
class QThreadPool;

namespace caelestia::images {

class ImageCacher : public QObject {
    Q_OBJECT

public:
    enum class FillMode {
        Crop,
        Fit,
        Stretch,
    };

    static ImageCacher* instance();

    static const QString& cacheDir();
    static QString cachePathFor(const QString& sourcePath, const QSize& size, FillMode fillMode);

    // Bounded pool shared by image decoding and cache writing. Decoding a
    // wallpaper-sized PNG needs the full-resolution buffer (a 4K image is
    // 32 MB) even when only a thumbnail is requested, so running one job per
    // core on the global pool spikes memory by hundreds of MB and leaves the
    // allocator holding it. A few workers keep the peak bounded.
    static QThreadPool* pool();

    void schedule(const QString& cachePath, const QImage& image);

private:
    explicit ImageCacher(QObject* parent = nullptr);

    static void runJob(const QString& cachePath, QImage image);

    QMutex m_mutex;
    QSet<QString> m_inflight;
};

} // namespace caelestia::images
