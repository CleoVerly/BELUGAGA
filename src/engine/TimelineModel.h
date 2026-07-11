#pragma once
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// TimelineModel.h — Track-aware view model exposing the timeline to QML
// Belugaga Video Editor
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

#include <QObject>
#include <QVariantList>

namespace belugaga {

class Timeline;

/// QML-facing view of the multitrack timeline. Rather than one flat list, it
/// exposes per-track queries so the UI can draw a lane per track. Frame values
/// are converted to milliseconds using the project fps so clips sit on the
/// same time axis as the playhead.
///
/// `revision` bumps on every refresh(); bind to it in QML (e.g.
/// `model: (timelineModel.revision, timelineModel.clipsForTrack(i))`) so the
/// lanes re-query whenever the timeline changes.
class TimelineModel : public QObject {
    Q_OBJECT
    Q_PROPERTY(int trackCount READ trackCount NOTIFY refreshed)
    Q_PROPERTY(int revision READ revision NOTIFY refreshed)

public:
    explicit TimelineModel(QObject* parent = nullptr);

    /// Point the model at a timeline (non-owning) and set the fps used for the
    /// frame→ms conversions, then refresh. Pass nullptr to detach.
    void setTimeline(Timeline* timeline, double fps);

    [[nodiscard]] int trackCount() const;
    [[nodiscard]] int revision() const { return m_revision; }

    /// Display name of a track, e.g. "V1".
    Q_INVOKABLE QString trackName(int track) const;
    /// "video" or "audio".
    Q_INVOKABLE QString trackType(int track) const;
    /// Number of real (non-blank) clips on a track.
    Q_INVOKABLE int clipCount(int track) const;

    /// Clips on @p track as a list of maps with keys: name, resource,
    /// clipIndex, startFrame, durationFrames, startMs, durationMs. Blank gaps
    /// are omitted.
    Q_INVOKABLE QVariantList clipsForTrack(int track) const;

public slots:
    /// Bump the revision and notify QML to re-query.
    void refresh();

signals:
    void refreshed();

private:
    Timeline* m_timeline{nullptr}; ///< non-owning; owned by VideoPlayer
    double m_fps{0.0};
    int m_revision{0};
};

} // namespace belugaga
