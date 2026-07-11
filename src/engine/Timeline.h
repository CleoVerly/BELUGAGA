#pragma once
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// Timeline.h — Multitrack project model (Mlt::Tractor + tracks)
// Belugaga Video Editor
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

#include <QString>
#include <memory>
#include <vector>

// Forward declarations — keep MLT out of the header
namespace Mlt {
    class Profile;
    class Producer;
    class Tractor;
    class Playlist;
}

namespace belugaga {

enum class TrackType { Video, Audio };

/// Immutable snapshot of one clip's placement on a track, in frames.
/// Plain data so callers (e.g. the QML model) never touch MLT types.
struct ClipInfo {
    bool    valid{false};   ///< false when the queried index was out of range
    bool    isBlank{false}; ///< true for an empty gap (e.g. after a delete)
    QString resource;       ///< source media path
    int     start{0};       ///< first frame on the track (timeline position)
    int     frameIn{0};     ///< in point within the source
    int     frameOut{0};    ///< out point within the source
    int     frameCount{0};  ///< playtime in frames (out - in + 1)
};

/// Multitrack timeline built on an MLT tractor.
///
/// Layout: two video tracks (V1 bottom, V2 top) composited with a blend
/// transition so V2 draws over V1, plus one audio track (A1) mixed in. Each
/// track is an Mlt::Playlist whose clips play back-to-back; gaps are blanks.
/// The tractor is the single root producer fed to the playback consumer.
class Timeline {
public:
    explicit Timeline(Mlt::Profile& profile);
    ~Timeline();

    // Non-copyable
    Timeline(const Timeline&) = delete;
    Timeline& operator=(const Timeline&) = delete;

    // ─── Tracks ───────────────────────────────────────────
    /// @return number of tracks (video + audio).
    [[nodiscard]] int trackCount() const;
    /// @return display name of a track (e.g. "V1"), or empty if out of range.
    [[nodiscard]] QString trackName(int track) const;
    /// @return the kind of a track; defaults to Video when out of range.
    [[nodiscard]] TrackType trackType(int track) const;

    // ─── Clips ────────────────────────────────────────────
    /// Append a whole media file to the end of @p track.
    /// @return the new clip's index within the track, or -1 on failure.
    int appendClip(const QString& path, int track = 0);

    /// Remove every clip from every track.
    void clear();

    /// Remove a single clip, leaving a blank gap in its place.
    /// @return true if a clip was removed.
    bool removeClip(int track, int clipIndex);

    /// Split whichever clip on @p track spans @p frame into two clips.
    /// No-op at clip boundaries or in a gap.
    /// @return true if a split occurred.
    bool splitAt(int track, int frame);

    /// @return number of clips on @p track.
    [[nodiscard]] int clipCount(int track) const;

    /// Metadata for clip @p clipIndex on @p track.
    /// @return a ClipInfo; `valid` is false when either index is out of range.
    [[nodiscard]] ClipInfo clipInfo(int track, int clipIndex) const;

    /// @return total timeline length in frames (longest track).
    [[nodiscard]] int lengthFrames() const;

    /// The root producer to connect to a consumer (the tractor itself).
    [[nodiscard]] Mlt::Producer& producer();

private:
    /// @return the playlist backing @p track, or nullptr if out of range.
    [[nodiscard]] Mlt::Playlist* playlist(int track) const;

    Mlt::Profile& m_profile;
    std::unique_ptr<Mlt::Tractor> m_tractor;                 ///< Multitrack root / output
    std::vector<std::unique_ptr<Mlt::Playlist>> m_tracks;    ///< index == tractor track index
    std::vector<TrackType> m_trackTypes;
    std::vector<QString>   m_trackNames;
};

} // namespace belugaga
