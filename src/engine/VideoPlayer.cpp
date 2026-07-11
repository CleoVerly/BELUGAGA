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
#include <MltProfile.h>
#include <MltFrame.h>

#include <QDebug>
#include <QFileInfo>
#include <QTimer>
#include <QAudioSink>
#include <QAudioFormat>
#include <QMediaDevices>
#include <QIODevice>
#include <QVideoFrame>
#include <QVideoFrameFormat>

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
    teardownPlayback();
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
    if (m_audioSink) {
        m_audioSink->setVolume(m_volume);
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

    // Prepare the playback timer + audio output for this timeline.
    setupPlayback();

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

    // Playback is set up lazily with the first clip on the timeline.
    const bool firstClip = !m_playTimer;
    const int index = m_timeline->appendClip(path, track);
    if (index < 0) {
        emit errorOccurred(QString("Failed to append: %1").arg(path));
        return -1;
    }

    if (firstClip) {
        m_source = path;
        setupPlayback();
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
    if (!m_timeline || !m_playTimer) return;
    if (m_state == PlayingState) return;

    // Restart from the beginning if we were parked at the very end.
    if (m_timeline->producer().position() >= m_timeline->lengthFrames() - 1) {
        m_timeline->producer().seek(0);
    }

    m_timeline->producer().set_speed(1.0);
    if (m_audioSink && m_audioSink->state() == QAudio::SuspendedState) {
        m_audioSink->resume();
    }
    m_playTimer->start();

    setState(PlayingState);
    qInfo() << "[VideoPlayer] Playing.";
}

void VideoPlayer::pause() {
    if (m_state != PlayingState) return;

    if (m_playTimer) m_playTimer->stop();
    if (m_timeline)  m_timeline->producer().set_speed(0.0);
    if (m_audioSink) m_audioSink->suspend();

    setState(PausedState);
    qInfo() << "[VideoPlayer] Paused at frame"
            << (m_timeline ? m_timeline->producer().position() : 0);
}

void VideoPlayer::stop() {
    if (m_playTimer) m_playTimer->stop();
    if (m_audioSink) m_audioSink->suspend();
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

// ─── Playback Setup (self-clocked timer + audio sink) ───────

void VideoPlayer::setupPlayback() {
    teardownPlayback();

    // Frame pump: fires at the project frame rate on the main thread.
    m_playTimer = std::make_unique<QTimer>();
    m_playTimer->setTimerType(Qt::PreciseTimer);
    const int interval = m_fps > 0 ? qRound(1000.0 / m_fps) : 33;
    m_playTimer->setInterval(interval);
    connect(m_playTimer.get(), &QTimer::timeout, this, &VideoPlayer::pumpFrame);

    // Audio output via Qt Multimedia (best-effort). If no device is available
    // the preview still plays video; audio is simply silent.
    QAudioFormat fmt;
    fmt.setSampleRate(48000);
    fmt.setChannelCount(2);
    fmt.setSampleFormat(QAudioFormat::Int16);

    const QAudioDevice dev = QMediaDevices::defaultAudioOutput();
    if (!dev.isNull() && dev.isFormatSupported(fmt)) {
        m_audioSink = std::make_unique<QAudioSink>(dev, fmt);
        m_audioSink->setVolume(m_volume);
        m_audioDevice = m_audioSink->start(); // push mode: write() to this device
        m_audioSink->suspend();               // stay silent until play()
    } else {
        m_audioSink.reset();
        m_audioDevice = nullptr;
        qWarning() << "[VideoPlayer] No suitable audio output; playing video only.";
    }

    qInfo() << "[VideoPlayer] Playback ready (" << interval << "ms/frame, audio"
            << (m_audioDevice ? "on" : "off") << ").";
}

void VideoPlayer::teardownPlayback() {
    if (m_playTimer) {
        m_playTimer->stop();
        m_playTimer.reset();
    }
    if (m_audioSink) {
        m_audioSink->stop();
        m_audioSink.reset();
    }
    m_audioDevice = nullptr;
}

void VideoPlayer::pumpFrame() {
    if (!m_timeline) return;

    // Pulling a frame from the tractor runs the whole graph (compositing,
    // mixing) and, at non-zero speed, advances the playhead by one frame.
    Mlt::Frame* frame = m_timeline->producer().get_frame();
    if (!frame) return;

    QImage image = FrameBridge::toQImage(frame->get_frame(), m_width, m_height);
    if (!image.isNull()) {
        pushImage(image);
    }

    // Feed audio only while actually playing (scrub/pause render video only).
    if (m_state == PlayingState && m_audioDevice) {
        mlt_audio_format afmt = mlt_audio_s16;
        int frequency = 48000;
        int channels  = 2;
        int samples   = 0;
        void* buffer = frame->get_audio(afmt, frequency, channels, samples);
        if (buffer && samples > 0) {
            // s16 → 2 bytes per sample per channel.
            m_audioDevice->write(static_cast<const char*>(buffer),
                                 static_cast<qint64>(samples) * channels * 2);
        }
    }

    delete frame;

    emit positionChanged();

    // Stop cleanly at the end of the timeline.
    if (m_state == PlayingState
        && m_timeline->producer().position() >= m_timeline->lengthFrames() - 1) {
        pause();
    }
}

void VideoPlayer::pushImage(const QImage& image) {
    if (!m_videoSink) return;

    QVideoFrameFormat format(image.size(), QVideoFrameFormat::Format_RGBA8888);
    QVideoFrame videoFrame(format);
    if (!videoFrame.map(QVideoFrame::WriteOnly)) return;

    const int lineBytes = std::min(static_cast<int>(image.bytesPerLine()),
                                   videoFrame.bytesPerLine(0));
    for (int y = 0; y < image.height(); ++y) {
        std::memcpy(
            videoFrame.bits(0) + y * videoFrame.bytesPerLine(0),
            image.constScanLine(y),
            lineBytes
        );
    }
    videoFrame.unmap();
    m_videoSink->setVideoFrame(videoFrame);
}

void VideoPlayer::renderCurrentFrame() {
    if (!m_timeline || !m_playTimer) return;

    // Speed 0 → get_frame does not advance the playhead, so this renders the
    // frame at the current position (video only) for seek/scrub/pause.
    m_timeline->producer().set_speed(0.0);
    pumpFrame();
}

} // namespace belugaga
