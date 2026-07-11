// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// TimelineModel.cpp — Track-aware timeline view model implementation
// Belugaga Video Editor
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

#include "TimelineModel.h"
#include "Timeline.h"

#include <QFileInfo>
#include <QVariantMap>

namespace belugaga {

TimelineModel::TimelineModel(QObject* parent)
    : QObject(parent)
{}

void TimelineModel::setTimeline(Timeline* timeline, double fps) {
    m_timeline = timeline;
    m_fps = fps;
    refresh();
}

void TimelineModel::refresh() {
    ++m_revision;
    emit refreshed();
}

int TimelineModel::trackCount() const {
    return m_timeline ? m_timeline->trackCount() : 0;
}

QString TimelineModel::trackName(int track) const {
    return m_timeline ? m_timeline->trackName(track) : QString();
}

QString TimelineModel::trackType(int track) const {
    if (!m_timeline) return QStringLiteral("video");
    return m_timeline->trackType(track) == TrackType::Audio
        ? QStringLiteral("audio")
        : QStringLiteral("video");
}

int TimelineModel::clipCount(int track) const {
    if (!m_timeline) return 0;
    int n = 0;
    const int total = m_timeline->clipCount(track);
    for (int i = 0; i < total; ++i) {
        const ClipInfo c = m_timeline->clipInfo(track, i);
        if (c.valid && !c.isBlank) ++n;
    }
    return n;
}

QVariantList TimelineModel::clipsForTrack(int track) const {
    QVariantList out;
    if (!m_timeline) return out;

    const auto framesToMs = [this](int frames) -> qint64 {
        return m_fps > 0 ? static_cast<qint64>(frames * 1000.0 / m_fps) : 0;
    };

    const int total = m_timeline->clipCount(track);
    for (int i = 0; i < total; ++i) {
        const ClipInfo c = m_timeline->clipInfo(track, i);
        if (!c.valid || c.isBlank) continue; // gaps carry no rectangle

        QVariantMap m;
        m["clipIndex"]      = i;
        m["resource"]       = c.resource;
        m["name"]           = QFileInfo(c.resource).fileName();
        m["startFrame"]     = c.start;
        m["durationFrames"] = c.frameCount;
        m["startMs"]        = framesToMs(c.start);
        m["durationMs"]     = framesToMs(c.frameCount);
        out.append(m);
    }
    return out;
}

} // namespace belugaga
