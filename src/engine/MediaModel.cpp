// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// MediaModel.cpp — Media bin implementation
// Belugaga Video Editor
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

#include "MediaModel.h"
#include "MltEngine.h"

#include <MltProfile.h>
#include <MltProducer.h>

#include <QFileInfo>
#include <QDebug>

namespace belugaga {

MediaModel::MediaModel(QObject* parent)
    : QAbstractListModel(parent)
{}

int MediaModel::rowCount(const QModelIndex& parent) const {
    return parent.isValid() ? 0 : m_items.size();
}

static QString formatDuration(qint64 ms) {
    if (ms < 0) ms = 0;
    const int totalSeconds = static_cast<int>(ms / 1000);
    const int h = totalSeconds / 3600;
    const int m = (totalSeconds % 3600) / 60;
    const int s = totalSeconds % 60;
    return QString("%1:%2:%3")
        .arg(h, 2, 10, QChar('0'))
        .arg(m, 2, 10, QChar('0'))
        .arg(s, 2, 10, QChar('0'));
}

QVariant MediaModel::data(const QModelIndex& index, int role) const {
    if (!index.isValid() || index.row() < 0 || index.row() >= m_items.size()) {
        return {};
    }
    const MediaItem& it = m_items.at(index.row());
    switch (role) {
        case PathRole:         return it.path;
        case NameRole:         return it.name;
        case WidthRole:        return it.width;
        case HeightRole:       return it.height;
        case FpsRole:          return it.fps;
        case DurationMsRole:   return it.durationMs;
        case DurationTextRole: return formatDuration(it.durationMs);
        default:               return {};
    }
}

QHash<int, QByteArray> MediaModel::roleNames() const {
    return {
        { PathRole,         "path" },
        { NameRole,         "name" },
        { WidthRole,        "mediaWidth" },
        { HeightRole,       "mediaHeight" },
        { FpsRole,          "fps" },
        { DurationMsRole,   "durationMs" },
        { DurationTextRole, "durationText" },
    };
}

bool MediaModel::add(const QUrl& url) {
    const QString path = url.toLocalFile();
    if (path.isEmpty()) {
        return false;
    }

    // Skip files already in the bin.
    for (const MediaItem& it : m_items) {
        if (it.path == path) {
            qInfo() << "[MediaModel] Already imported:" << path;
            return false;
        }
    }

    auto& engine = MltEngine::instance();
    if (!engine.isInitialized()) {
        qWarning() << "[MediaModel] MLT not initialized; cannot import.";
        return false;
    }

    Mlt::Profile& profile = engine.profile();

    // Probe metadata with a throwaway producer (destroyed at scope exit).
    Mlt::Producer probe(profile, path.toUtf8().constData());
    if (!probe.is_valid()) {
        qWarning() << "[MediaModel] Failed to load media:" << path;
        return false;
    }

    MediaItem item;
    item.path   = path;
    item.name   = QFileInfo(path).fileName();
    item.width  = probe.get_int("meta.media.width");
    item.height = probe.get_int("meta.media.height");
    // Fall back to the project profile when the source exposes no dimensions
    // (e.g. audio-only files).
    if (item.width <= 0)  item.width  = profile.width();
    if (item.height <= 0) item.height = profile.height();

    const double fps = profile.fps();
    item.fps = fps;
    const int lengthFrames = probe.get_length();
    item.durationMs = fps > 0
        ? static_cast<qint64>(lengthFrames * 1000.0 / fps)
        : 0;

    const int row = m_items.size();
    beginInsertRows(QModelIndex(), row, row);
    m_items.push_back(item);
    endInsertRows();
    emit countChanged();

    qInfo() << "[MediaModel] Imported" << item.name
            << "|" << item.width << "x" << item.height
            << "|" << item.durationMs << "ms";
    return true;
}

QString MediaModel::pathAt(int index) const {
    if (index < 0 || index >= m_items.size()) return {};
    return m_items.at(index).path;
}

void MediaModel::removeAt(int index) {
    if (index < 0 || index >= m_items.size()) return;
    beginRemoveRows(QModelIndex(), index, index);
    m_items.remove(index);
    endRemoveRows();
    emit countChanged();
}

} // namespace belugaga
