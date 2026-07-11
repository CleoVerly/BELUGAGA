#pragma once
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// VideoPlayer.h — Playback Controller (QObject exposed to QML)
// Belugaga Video Editor
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

#include <QObject>
#include <QUrl>
#include <QVideoSink>
#include <QVideoFrame>
#include <QImage>
#include <memory>

// Forward declarations — keep MLT out of the header
namespace Mlt {
    class Producer;
    class Consumer;
    class Profile;
}
struct mlt_consumer_s;
struct mlt_frame_s;

namespace belugaga {

class Timeline;
class TimelineModel;

/// Video playback controller bridging MLT engine with QML UI.
/// Manages producer/consumer lifecycle and pushes frames to QVideoSink.
class VideoPlayer : public QObject {
    Q_OBJECT

    // ─── QML Properties ───────────────────────────────────
    Q_PROPERTY(QVideoSink* videoSink READ videoSink WRITE setVideoSink NOTIFY videoSinkChanged)
    Q_PROPERTY(qint64 position READ position NOTIFY positionChanged)
    Q_PROPERTY(qint64 duration READ duration NOTIFY durationChanged)
    Q_PROPERTY(PlaybackState state READ state NOTIFY stateChanged)
    Q_PROPERTY(QString source READ source NOTIFY sourceChanged)
    Q_PROPERTY(int videoWidth READ videoWidth NOTIFY videoInfoChanged)
    Q_PROPERTY(int videoHeight READ videoHeight NOTIFY videoInfoChanged)
    Q_PROPERTY(double fps READ fps NOTIFY videoInfoChanged)
    Q_PROPERTY(double volume READ volume WRITE setVolume NOTIFY volumeChanged)
    Q_PROPERTY(belugaga::TimelineModel* timelineModel READ timelineModel CONSTANT)

public:
    enum PlaybackState {
        StoppedState,
        PlayingState,
        PausedState
    };
    Q_ENUM(PlaybackState)

    explicit VideoPlayer(QObject* parent = nullptr);
    ~VideoPlayer() override;

    // ─── Property Accessors ───────────────────────────────
    QVideoSink* videoSink() const;
    void setVideoSink(QVideoSink* sink);

    [[nodiscard]] qint64 position() const;
    [[nodiscard]] qint64 duration() const;
    [[nodiscard]] PlaybackState state() const;
    [[nodiscard]] QString source() const;
    [[nodiscard]] int videoWidth() const;
    [[nodiscard]] int videoHeight() const;
    [[nodiscard]] double fps() const;
    [[nodiscard]] double volume() const;
    void setVolume(double vol);

    /// The list model of timeline clips, for binding to a QML ListView.
    [[nodiscard]] TimelineModel* timelineModel() const;

    // ─── QML Invokable Methods ────────────────────────────
    /// Replace the timeline with this single file and start previewing it.
    Q_INVOKABLE void open(const QUrl& url);
    /// Append a file to the end of the first video track (V1).
    Q_INVOKABLE int appendClip(const QUrl& url);
    /// Append a file to the end of a specific track.
    Q_INVOKABLE int appendClipToTrack(const QUrl& url, int track);
    /// @return number of clips currently on the first video track (V1).
    Q_INVOKABLE int clipCount() const;

    /// Split whichever clip on @p track sits under the playhead into two.
    Q_INVOKABLE void splitAtPlayhead(int track);
    /// Remove a clip, leaving a gap in its place.
    Q_INVOKABLE void removeClip(int track, int clipIndex);
    Q_INVOKABLE void play();
    Q_INVOKABLE void pause();
    Q_INVOKABLE void stop();
    Q_INVOKABLE void togglePlayPause();
    Q_INVOKABLE void seek(qint64 positionMs);

    /// Format milliseconds as HH:MM:SS:FF timecode
    Q_INVOKABLE QString formatTimecode(qint64 ms) const;

signals:
    void videoSinkChanged();
    void positionChanged();
    void durationChanged();
    void stateChanged();
    void sourceChanged();
    void videoInfoChanged();
    void volumeChanged();
    void fileOpened(const QString& filename);
    void errorOccurred(const QString& message);

private slots:
    /// Called on the main thread when a new frame is ready
    void onNewFrame(const QImage& image);

private:
    void setupConsumer();
    void destroyConsumer();
    void setState(PlaybackState newState);

    /// Render exactly one frame at the producer's current position while
    /// paused/stopped. Starts the consumer (held at speed 0) if needed, then
    /// pokes its "refresh" flag so the monitor reflects a seek/scrub.
    void renderCurrentFrame();

    /// Static callback invoked by MLT on its consumer thread
    static void onFrameShow(mlt_consumer_s*, VideoPlayer* self, mlt_frame_s* frame);

    /// Ensure a Timeline exists (created lazily on first open/append).
    /// @return true if a valid timeline is available.
    bool ensureTimeline();

    // ─── Members ──────────────────────────────────────────
    QVideoSink* m_videoSink{nullptr};
    std::unique_ptr<Timeline>      m_timeline;
    std::unique_ptr<TimelineModel> m_timelineModel;
    std::unique_ptr<Mlt::Consumer> m_consumer;
    PlaybackState m_state{StoppedState};
    QString m_source;
    double m_volume{1.0};
    int m_width{0};
    int m_height{0};
    double m_fps{0.0};
};

} // namespace belugaga
