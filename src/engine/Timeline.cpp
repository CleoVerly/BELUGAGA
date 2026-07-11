// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// Timeline.cpp — Multitrack project model implementation
// Belugaga Video Editor
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

#include "Timeline.h"

#include <MltProfile.h>
#include <MltProducer.h>
#include <MltPlaylist.h>
#include <MltTractor.h>
#include <MltTransition.h>

#include <QDebug>

namespace belugaga {

namespace {
    // Track layout, in tractor index order.
    struct TrackSpec { const char* name; TrackType type; };
    constexpr TrackSpec kTracks[] = {
        { "V1", TrackType::Video }, // 0 — bottom video
        { "V2", TrackType::Video }, // 1 — top video (composited over V1)
        { "A1", TrackType::Audio }, // 2 — audio
    };

    /// Try a list of transition services and return the first that loads.
    std::unique_ptr<Mlt::Transition> makeTransition(
        Mlt::Profile& profile, std::initializer_list<const char*> services)
    {
        for (const char* svc : services) {
            auto t = std::make_unique<Mlt::Transition>(profile, svc);
            if (t->is_valid()) {
                return t;
            }
        }
        return nullptr;
    }
}

Timeline::Timeline(Mlt::Profile& profile)
    : m_profile(profile)
{
    // Root multitrack producer.
    m_tractor = std::make_unique<Mlt::Tractor>(profile);

    // Build the tracks and mount each on the tractor at its index.
    constexpr int trackCountConst = sizeof(kTracks) / sizeof(kTracks[0]);
    for (int i = 0; i < trackCountConst; ++i) {
        auto pl = std::make_unique<Mlt::Playlist>(profile);
        m_tractor->set_track(*pl, i);
        m_trackTypes.push_back(kTracks[i].type);
        m_trackNames.emplace_back(QString::fromLatin1(kTracks[i].name));
        m_tracks.push_back(std::move(pl));
    }

    // Composite V2 (track 1) over V1 (track 0). cairoblend honours alpha and
    // is a frei0r plugin; fall back to core services if it is unavailable.
    if (auto blend = makeTransition(m_profile, {"frei0r.cairoblend", "qtblend", "composite"})) {
        m_tractor->plant_transition(*blend, 0, 1);
        blend.release(); // ownership transfers to the tractor's field
    } else {
        qWarning() << "[Timeline] No video compositing transition available; "
                      "V2 will not blend over V1.";
    }

    // Mix the audio track (2) into the master so all tracks are audible.
    if (auto mix = makeTransition(m_profile, {"mix"})) {
        mix->set("combine", 1);
        m_tractor->plant_transition(*mix, 0, 2);
        mix.release();
    } else {
        qWarning() << "[Timeline] No audio mix transition available.";
    }

    qInfo() << "[Timeline] Created (" << trackCount() << "tracks: V1, V2, A1).";
}

Timeline::~Timeline() = default;

Mlt::Playlist* Timeline::playlist(int track) const {
    if (track < 0 || track >= static_cast<int>(m_tracks.size())) {
        return nullptr;
    }
    return m_tracks[track].get();
}

int Timeline::trackCount() const {
    return static_cast<int>(m_tracks.size());
}

QString Timeline::trackName(int track) const {
    if (track < 0 || track >= static_cast<int>(m_trackNames.size())) {
        return {};
    }
    return m_trackNames[track];
}

TrackType Timeline::trackType(int track) const {
    if (track < 0 || track >= static_cast<int>(m_trackTypes.size())) {
        return TrackType::Video;
    }
    return m_trackTypes[track];
}

int Timeline::appendClip(const QString& path, int track) {
    Mlt::Playlist* pl = playlist(track);
    if (!pl) {
        qWarning() << "[Timeline] appendClip: invalid track" << track;
        return -1;
    }

    // Stack-scoped wrapper: mlt_playlist_append takes its own reference to the
    // underlying producer, so the clip survives after this wrapper is destroyed.
    Mlt::Producer clip(m_profile, path.toUtf8().constData());
    if (!clip.is_valid()) {
        qWarning() << "[Timeline] Failed to load clip:" << path;
        return -1;
    }

    pl->append(clip);
    m_tractor->refresh();

    const int index = pl->count() - 1;
    qInfo() << "[Timeline] Appended clip" << index << "to" << trackName(track)
            << ":" << path << "| timeline length:" << lengthFrames() << "frames";
    return index;
}

void Timeline::clear() {
    for (auto& pl : m_tracks) {
        pl->clear();
    }
    if (m_tractor) {
        m_tractor->refresh();
    }
}

bool Timeline::removeClip(int track, int clipIndex) {
    Mlt::Playlist* pl = playlist(track);
    if (!pl || clipIndex < 0 || clipIndex >= pl->count()) {
        return false;
    }
    pl->remove(clipIndex);
    m_tractor->refresh();
    qInfo() << "[Timeline] Removed clip" << clipIndex << "from" << trackName(track);
    return true;
}

bool Timeline::splitAt(int track, int frame) {
    Mlt::Playlist* pl = playlist(track);
    if (!pl) {
        return false;
    }

    // Find the clip spanning `frame`.
    for (int i = 0; i < pl->count(); ++i) {
        const ClipInfo info = clipInfo(track, i);
        if (!info.valid || info.isBlank) continue;
        const int begin = info.start;
        const int end   = info.start + info.frameCount; // exclusive
        if (frame <= begin || frame >= end) {
            continue; // outside this clip, or exactly on its edge
        }
        // Offset within the clip; split() cuts after `local - 1`, so the first
        // part keeps `local` frames and the playhead lands on the second part.
        const int local = frame - begin;
        if (local <= 0 || local >= info.frameCount) {
            return false;
        }
        pl->split(i, local - 1);
        m_tractor->refresh();
        qInfo() << "[Timeline] Split" << trackName(track) << "clip" << i
                << "at frame" << frame;
        return true;
    }
    return false;
}

int Timeline::clipCount(int track) const {
    Mlt::Playlist* pl = playlist(track);
    return pl ? pl->count() : 0;
}

ClipInfo Timeline::clipInfo(int track, int clipIndex) const {
    ClipInfo out;
    Mlt::Playlist* pl = playlist(track);
    if (!pl || clipIndex < 0 || clipIndex >= pl->count()) {
        return out; // valid == false
    }

    // Mlt::ClipInfo owns short-lived producer/cut wrappers freed on scope exit;
    // the resource string is copied out before then, so nothing dangles.
    Mlt::ClipInfo info;
    pl->clip_info(clipIndex, &info);

    out.valid      = true;
    out.isBlank    = pl->is_blank(clipIndex);
    out.resource   = QString::fromUtf8(info.resource ? info.resource : "");
    out.start      = info.start;
    out.frameIn    = info.frame_in;
    out.frameOut   = info.frame_out;
    out.frameCount = info.frame_count;
    return out;
}

int Timeline::lengthFrames() const {
    return m_tractor ? m_tractor->get_length() : 0;
}

Mlt::Producer& Timeline::producer() {
    return *m_tractor;
}

} // namespace belugaga
