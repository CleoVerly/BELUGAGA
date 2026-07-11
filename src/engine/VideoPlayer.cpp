// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// VideoPlayer.cpp — Playback Controller Implementation
// Belugaga Video Editor
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

#include "VideoPlayer.h"
#include "MltEngine.h"
#include "FrameBridge.h"
#include "Timeline.h"
#include "TimelineModel.h"

#include <MltProducer.h>
#include <MltConsumer.h>
#include <MltProfile.h>
#include <MltFrame.h>

#include <QDebug>
#include <QFileInfo>

namespace belugaga {

// ─── Construction / Destruction ──────────────────────────────

VideoPlayer::VideoPlayer(QObject* parent)
    : QObject(parent)
    , m_timelineModel(std::make_unique<TimelineModel>())
{
    qInfo() << "[VideoPlayer] Created.";
}

VideoPlayer::~VideoPlayer() {
    stop();
    qInfo() << "[VideoPlayer] Destroyed.";
}

// ─── Property Accessors ─────────────────────────────────────

QVideoSink* VideoPlayer::videoSink() const { return m_videoSink; }

void VideoPlayer::setVideoSink(QVideoSink* sink) {
    if (m_videoSink != sink) {
        m_videoSink = sink;
        emit videoSinkChanged();
    }
}

qint64 VideoPlayer::position() const {
    if (!m_timeline || m_fps <= 0) return 0;
    // MLT position is in frames, convert to ms
    const int frame = m_timeline->producer().position();
    return static_cast<qint64>(frame * 1000.0 / m_fps);
}

qint64 VideoPlayer::duration() const {
    if (!m_timeline || m_fps <= 0) return 0;
    const int frames = m_timeline->lengthFrames();
    return static_cast<qint64>(frames * 1000.0 / m_fps);
}

VideoPlayer::PlaybackState VideoPlayer::state() const { return m_state; }
QString VideoPlayer::source() const { return m_source; }
int VideoPlayer::videoWidth() const { return m_width; }
int VideoPlayer::videoHeight() const { return m_height; }
double VideoPlayer::fps() const { return m_fps; }

double VideoPlayer::volume() const { return m_volume; }

TimelineModel* VideoPlayer::timelineModel() const { return m_timelineModel.get(); }

void VideoPlayer::setVolume(double vol) {
    vol = std::clamp(vol, 0.0, 1.0);
    if (qFuzzyCompare(m_volume, vol)) return;
    m_volume = vol;
    if (m_consumer) {
        m_consumer->set("volume", m_volume);
    }
    emit volumeChanged();
}

// ─── State Management ───────────────────────────────────────

void VideoPlayer::setState(PlaybackState newState) {
    if (m_state != newState) {
        m_state = newState;
        emit stateChanged();
    }
}

// ─── File Opening ───────────────────────────────────────────

bool VideoPlayer::ensureTimeline() {
    auto& engine = MltEngine::instance();
    if (!engine.isInitialized()) {
        emit errorOccurred("MLT engine not initialized.");
        return false;
    }
    if (!m_timeline) {
        m_timeline = std::make_unique<Timeline>(engine.profile());
        // The timeline renders at the project profile's resolution/rate.
        m_width  = engine.profile().width();
        m_height = engine.profile().height();
        m_fps    = engine.profile().fps();
        // Bind the QML model to this timeline for the frame→ms conversions.
        m_timelineModel->setTimeline(m_timeline.get(), m_fps);
    }
    return true;
}

void VideoPlayer::open(const QUrl& url) {
    const QString path = url.toLocalFile();
    if (path.isEmpty()) {
        emit errorOccurred("Invalid file URL.");
        return;
    }

    qInfo() << "[VideoPlayer] Opening:" << path;

    // Stop any existing playback and reset the timeline to just this clip.
    stop();
    if (!ensureTimeline()) return;
    m_timeline->clear();

    if (m_timeline->appendClip(path, 0) < 0) {
        emit errorOccurred(QString("Failed to open: %1").arg(path));
        return;
    }

    m_source = path;

    qInfo() << "[VideoPlayer] Timeline output:" << m_width << "x" << m_height
            << "@" << m_fps << "fps"
            << "| Duration:" << m_timeline->lengthFrames() << "frames";

    // Setup consumer for playback (connected to the timeline tractor).
    setupConsumer();

    // Park the playhead at the start and show the first frame immediately.
    m_timeline->producer().seek(0);
    renderCurrentFrame();

    m_timelineModel->refresh();
    emit sourceChanged();
    emit durationChanged();
    emit videoInfoChanged();
    emit fileOpened(QFileInfo(path).fileName());
}

int VideoPlayer::appendClip(const QUrl& url) {
    return appendClipToTrack(url, 0);
}

int VideoPlayer::appendClipToTrack(const QUrl& url, int track) {
    const QString path = url.toLocalFile();
    if (path.isEmpty()) {
        emit errorOccurred("Invalid file URL.");
        return -1;
    }
    if (!ensureTimeline()) return -1;

    // The consumer is created lazily with the first clip on the timeline.
    const bool firstClip = !m_consumer;
    const int index = m_timeline->appendClip(path, track);
    if (index < 0) {
        emit errorOccurred(QString("Failed to append: %1").arg(path));
        return -1;
    }

    if (firstClip) {
        m_source = path;
        setupConsumer();
        m_timeline->producer().seek(0);
        renderCurrentFrame();
        emit sourceChanged();
        emit videoInfoChanged();
        emit fileOpened(QFileInfo(path).fileName());
    } else if (m_state != PlayingState) {
        // Reflect the new clip in the paused preview without resuming playback.
        renderCurrentFrame();
    }

    m_timelineModel->refresh();
    emit durationChanged();
    return index;
}

int VideoPlayer::clipCount() const {
    return m_timeline ? m_timeline->clipCount(0) : 0;
}

void VideoPlayer::splitAtPlayhead(int track) {
    if (!m_timeline) return;
    const int frame = m_timeline->producer().position();
    if (m_timeline->splitAt(track, frame)) {
        m_timelineModel->refresh();
        emit durationChanged();
        if (m_state != PlayingState) renderCurrentFrame();
    }
}

void VideoPlayer::removeClip(int track, int clipIndex) {
    if (!m_timeline) return;
    if (m_timeline->removeClip(track, clipIndex)) {
        m_timelineModel->refresh();
        emit durationChanged();
        emit positionChanged();
        if (m_state != PlayingState) renderCurrentFrame();
    }
}

// ─── Playback Controls ──────────────────────────────────────

void VideoPlayer::play() {
    if (!m_timeline || !m_consumer) return;

    // Resume from the current playhead — the consumer may already be running
    // (paused/scrubbed) or fully stopped. Speed drives play/pause; we only
    // start the consumer thread when it is actually stopped.
    m_timeline->producer().set_speed(1.0);
    if (m_consumer->is_stopped()) {
        m_consumer->start();
    }

    setState(PlayingState);
    qInfo() << "[VideoPlayer] Playing.";
}

void VideoPlayer::pause() {
    if (!m_timeline || m_state != PlayingState) return;

    auto& producer = m_timeline->producer();
    producer.set_speed(0.0);
    // Don't stop the consumer — keep showing the current frame
    setState(PausedState);
    qInfo() << "[VideoPlayer] Paused at frame" << producer.position();
}

void VideoPlayer::stop() {
    if (m_consumer) {
        m_consumer->stop();
    }
    if (m_timeline) {
        auto& producer = m_timeline->producer();
        producer.set_speed(0.0);
        producer.seek(0);
    }
    setState(StoppedState);
}

void VideoPlayer::togglePlayPause() {
    if (m_state == PlayingState) {
        pause();
    } else {
        play();
    }
}

void VideoPlayer::seek(qint64 positionMs) {
    if (!m_timeline || m_fps <= 0) return;

    // Convert ms to frame number
    const int frame = static_cast<int>(positionMs * m_fps / 1000.0);
    m_timeline->producer().seek(frame);

    // While playing, the running consumer picks up the new position on its own.
    // Otherwise push a single frame so the monitor tracks the scrub.
    if (m_state != PlayingState) {
        renderCurrentFrame();
    }

    emit positionChanged();
}

QString VideoPlayer::formatTimecode(qint64 ms) const {
    if (ms < 0) ms = 0;
    const int totalSeconds = static_cast<int>(ms / 1000);
    const int hours   = totalSeconds / 3600;
    const int minutes = (totalSeconds % 3600) / 60;
    const int seconds = totalSeconds % 60;
    const int frames  = m_fps > 0
        ? static_cast<int>((ms % 1000) * m_fps / 1000.0)
        : 0;

    return QString("%1:%2:%3:%4")
        .arg(hours,   2, 10, QChar('0'))
        .arg(minutes, 2, 10, QChar('0'))
        .arg(seconds, 2, 10, QChar('0'))
        .arg(frames,  2, 10, QChar('0'));
}

// ─── Consumer Setup ─────────────────────────────────────────

void VideoPlayer::setupConsumer() {
    destroyConsumer();

    auto& engine = MltEngine::instance();

    // Use SDL2 audio consumer — handles audio output
    // Video frames are captured via the frame-show callback
    m_consumer = std::make_unique<Mlt::Consumer>(engine.profile(), "sdl2_audio");

    if (!m_consumer || !m_consumer->is_valid()) {
        qWarning() << "[VideoPlayer] sdl2_audio consumer failed, trying 'sdl2'...";
        m_consumer = std::make_unique<Mlt::Consumer>(engine.profile(), "sdl2");

        if (!m_consumer || !m_consumer->is_valid()) {
            qCritical() << "[VideoPlayer] Failed to create any consumer!";
            m_consumer.reset();
            emit errorOccurred("Failed to initialize audio/video consumer.");
            return;
        }
    }

    // Configure consumer for low latency on Ryzen 3 5300U
    m_consumer->set("real_time", 1);       // Real-time processing (1 = normal)
    m_consumer->set("buffer", 1);          // Minimal frame buffer
    m_consumer->set("prefill", 1);         // Minimal prefill
    m_consumer->set("volume", m_volume);
    m_consumer->set("frequency", 48000);   // Audio sample rate
    // Keep the consumer thread alive when the producer speed is 0. SDL
    // consumers default this to 1, which would auto-stop the consumer the
    // moment we pause or show a still frame — breaking resume-from-pause and
    // scrubbing. We manage stopping explicitly in stop().
    m_consumer->set("terminate_on_pause", 0);

    // Connect the timeline (tractor) to the consumer
    m_consumer->connect(m_timeline->producer());

    // Register frame callback (runs on MLT's consumer thread)
    m_consumer->listen("consumer-frame-show", this,
        reinterpret_cast<mlt_listener>(onFrameShow));

    qInfo() << "[VideoPlayer] Consumer ready.";
}

void VideoPlayer::destroyConsumer() {
    if (m_consumer) {
        m_consumer->stop();
        m_consumer.reset();
    }
}

void VideoPlayer::renderCurrentFrame() {
    if (!m_timeline || !m_consumer) return;

    // Hold the producer still and make sure the consumer thread is alive so it
    // can service the refresh (starting it here leaves us paused, not playing).
    m_timeline->producer().set_speed(0.0);
    if (m_consumer->is_stopped()) {
        m_consumer->start();
    }
    // MLT clears this flag after rendering one frame; the frame-show callback
    // then delivers it to the QVideoSink like any other frame.
    m_consumer->set("refresh", 1);
}

// ─── Frame Callback (MLT Thread → Qt Main Thread) ──────────

void VideoPlayer::onFrameShow(mlt_consumer_s*, VideoPlayer* self, mlt_frame_s* frame) {
    if (!self || !frame) return;

    // Convert MLT frame to QImage on the MLT thread (fast copy)
    QImage image = FrameBridge::toQImage(frame, self->m_width, self->m_height);
    if (image.isNull()) return;

    // Transfer to the Qt main thread via queued connection
    QMetaObject::invokeMethod(self, "onNewFrame", Qt::QueuedConnection,
                              Q_ARG(QImage, image));
}

void VideoPlayer::onNewFrame(const QImage& image) {
    if (!m_videoSink) return;

    // Convert QImage to QVideoFrame and push to the sink
    QVideoFrameFormat format(image.size(), QVideoFrameFormat::Format_RGBA8888);
    QVideoFrame videoFrame(format);

    if (!videoFrame.map(QVideoFrame::WriteOnly)) return;

    const int lineBytes = std::min(static_cast<int>(image.bytesPerLine()), videoFrame.bytesPerLine(0));
    for (int y = 0; y < image.height(); ++y) {
        std::memcpy(
            videoFrame.bits(0) + y * videoFrame.bytesPerLine(0),
            image.constScanLine(y),
            lineBytes
        );
    }
    videoFrame.unmap();

    m_videoSink->setVideoFrame(videoFrame);

    // Update position (throttled — this fires every frame)
    emit positionChanged();
}

} // namespace belugaga
