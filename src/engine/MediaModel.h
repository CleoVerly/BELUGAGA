#pragma once
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// MediaModel.h — Media bin: imported source clips (QAbstractListModel)
// Belugaga Video Editor
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

#include <QAbstractListModel>
#include <QUrl>
#include <QVector>

namespace belugaga {

/// One imported media source with the metadata probed from it.
struct MediaItem {
    QString path;
    QString name;
    int     width{0};
    int     height{0};
    double  fps{0.0};
    qint64  durationMs{0};
};

/// The media bin — a list of source files the user has imported. Each import
/// is probed once (via a throwaway MLT producer) for resolution/fps/duration
/// so the pool can show real metadata. Clips are added to the timeline from
/// here, keeping the bin decoupled from playback.
class MediaModel : public QAbstractListModel {
    Q_OBJECT
    Q_PROPERTY(int count READ rowCount NOTIFY countChanged)

public:
    enum Roles {
        PathRole = Qt::UserRole + 1, ///< full source path (QString)
        NameRole,                    ///< file name (QString)
        WidthRole,                   ///< pixel width (int)
        HeightRole,                  ///< pixel height (int)
        FpsRole,                     ///< frames per second (double)
        DurationMsRole,              ///< duration in ms (qint64)
        DurationTextRole,            ///< HH:MM:SS duration label (QString)
    };

    explicit MediaModel(QObject* parent = nullptr);

    // ─── QAbstractListModel ───────────────────────────────
    int rowCount(const QModelIndex& parent = {}) const override;
    QVariant data(const QModelIndex& index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    // ─── QML API ──────────────────────────────────────────
    /// Import a media file into the bin (probes metadata).
    /// Duplicates and unreadable files are ignored.
    /// @return true if a new item was added.
    Q_INVOKABLE bool add(const QUrl& url);

    /// @return the source path at @p index, or an empty string if invalid.
    Q_INVOKABLE QString pathAt(int index) const;

    /// Remove the item at @p index.
    Q_INVOKABLE void removeAt(int index);

signals:
    void countChanged();

private:
    QVector<MediaItem> m_items;
};

} // namespace belugaga
