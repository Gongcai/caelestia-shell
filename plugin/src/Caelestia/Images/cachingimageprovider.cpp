#include "cachingimageprovider.hpp"

#include "imagecacher.hpp"

#include <algorithm>
#include <qfileinfo.h>
#include <qimage.h>
#include <qimagereader.h>
#include <qloggingcategory.h>
#include <qpainter.h>
#include <qrunnable.h>
#include <qthreadpool.h>

Q_LOGGING_CATEGORY(lcCProv, "caelestia.images.cacheprovider", QtInfoMsg)

namespace caelestia::images {

namespace {

QImage readScaledImage(const QString& path, const QSize& size, ImageCacher::FillMode fillMode, QString& error) {
    QImageReader reader(path);
    const QSize metadataSize = reader.size();
    const bool hasMetadataSize = metadataSize.isValid() && !metadataSize.isEmpty();
    QImage image;

    QSize sourceSize = metadataSize;
    QSize imageSize = size;
    if (!hasMetadataSize) {
        // A few image plugins do not expose dimensions before decoding. Keep
        // those formats working, while the common raster path stays bounded.
        image = reader.read();
        if (image.isNull()) {
            error = QStringLiteral("Failed to decode source: ") + path;
            return {};
        }
        sourceSize = image.size();
    }

    switch (fillMode) {
    case ImageCacher::FillMode::Crop:
        imageSize = sourceSize.scaled(size, Qt::KeepAspectRatioByExpanding);
        break;
    case ImageCacher::FillMode::Fit:
        imageSize = sourceSize.scaled(size, Qt::KeepAspectRatio);
        break;
    case ImageCacher::FillMode::Stretch:
        break;
    }

    // Ask the decoder for the final intermediate size. This keeps a large
    // source image out of memory when the item only needs a thumbnail.
    if (hasMetadataSize) {
        reader.setScaledSize(imageSize);
        image = reader.read();
        if (image.isNull()) {
            // Preserve support for image plugins that expose dimensions but
            // do not implement scaled decoding.
            image = QImage(path);
            if (image.isNull()) {
                error = QStringLiteral("Failed to decode source: ") + path;
                return {};
            }
        }
    }

    if (image.size() != imageSize)
        image = image.scaled(imageSize, Qt::IgnoreAspectRatio, Qt::SmoothTransformation);
    image.convertTo(QImage::Format_ARGB32);

    if (fillMode == ImageCacher::FillMode::Stretch)
        return image;

    if (fillMode == ImageCacher::FillMode::Crop) {
        const int x = std::max(0, (image.width() - size.width()) / 2);
        const int y = std::max(0, (image.height() - size.height()) / 2);
        return image.copy(x, y, size.width(), size.height());
    }

    QImage canvas(size, QImage::Format_ARGB32);
    canvas.fill(Qt::transparent);
    QPainter painter(&canvas);
    painter.drawImage((size.width() - image.width()) / 2, (size.height() - image.height()) / 2, image);
    return canvas;
}

class CachingImageResponse final : public QQuickImageResponse, public QRunnable {
public:
    CachingImageResponse(const QString& id, const QSize& requestedSize, ImageCacher::FillMode fillMode)
        : m_id(id)
        , m_requestedSize(requestedSize)
        , m_fillMode(fillMode) {
        setAutoDelete(false);
    }

    [[nodiscard]] QQuickTextureFactory* textureFactory() const override {
        return QQuickTextureFactory::textureFactoryForImage(m_image);
    }

    [[nodiscard]] QString errorString() const override { return m_error; }

    void run() override {
        process();
        emit finished();
    }

private:
    void process() {
        QString path = QString::fromUtf8(m_id.toUtf8().percentDecoded());
        if (!path.startsWith(QLatin1Char('/')))
            path.prepend(QLatin1Char('/'));

        if (!QFileInfo::exists(path)) {
            m_error = QStringLiteral("Source file does not exist: ") + path;
            qCWarning(lcCProv).noquote() << m_error;
            return;
        }

        QSize size = m_requestedSize;
        const bool needsW = size.width() <= 0;
        const bool needsH = size.height() <= 0;

        // If both dimensions are missing, return the original directly
        if (needsW && needsH) {
            qCDebug(lcCProv).noquote() << "Given source size is invalid, returning original:" << path;
            m_image = QImage(path);
            if (m_image.isNull()) {
                m_error = QStringLiteral("Failed to decode source: ") + path;
                qCWarning(lcCProv).noquote() << m_error;
            }
            return;
        }

        // If one dimension is missing, derive it from the source aspect ratio.
        if (needsW || needsH) {
            const QImageReader sourceReader(path);
            const QSize sourceSize = sourceReader.size();
            if (!sourceSize.isValid() || sourceSize.isEmpty()) {
                m_error = QStringLiteral("Could not determine source size for: ") + path;
                qCWarning(lcCProv).noquote() << m_error;
                return;
            }

            if (needsW)
                size.setWidth(qRound(size.height() * sourceSize.width() / static_cast<qreal>(sourceSize.height())));
            else
                size.setHeight(qRound(size.width() * sourceSize.height() / static_cast<qreal>(sourceSize.width())));
        }

        // Try to use cached image
        const auto cachePath = ImageCacher::cachePathFor(path, size, m_fillMode);
        if (!cachePath.isEmpty()) {
            QImageReader cacheReader(cachePath);
            if (cacheReader.canRead()) {
                m_image = cacheReader.read();
                if (!m_image.isNull())
                    return;
            }
        }

        // Decode the requested size once. The same scaled image is handed to
        // the cache writer, avoiding a second full-resolution decode.
        m_image = readScaledImage(path, size, m_fillMode, m_error);
        if (m_image.isNull()) {
            qCWarning(lcCProv).noquote() << m_error;
            return;
        }

        ImageCacher::instance()->schedule(cachePath, m_image);
    }

    QString m_id;
    QSize m_requestedSize;
    ImageCacher::FillMode m_fillMode;
    QImage m_image;
    QString m_error;
};

} // namespace

CachingImageProvider::CachingImageProvider(FillMode fillMode)
    : m_fillMode(fillMode) {}

QQuickImageResponse* CachingImageProvider::requestImageResponse(const QString& id, const QSize& requestedSize) {
    auto* const response = new CachingImageResponse(id, requestedSize, m_fillMode);
    QThreadPool::globalInstance()->start(response);
    return response;
}

} // namespace caelestia::images
