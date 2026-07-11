#pragma once
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// FrameBridge.h — Converts Mlt::Frame to QVideoFrame
// Belugaga Video Editor
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

#include <QImage>

// Forward declare MLT types to avoid header pollution
struct mlt_frame_s;

namespace belugaga {

/// Utility class converting MLT frames to Qt images.
class FrameBridge {
public:
    /// Convert an MLT frame pointer to a QImage.
    /// The returned QImage owns a deep copy of the pixel data.
    /// @param frame     Raw MLT frame pointer
    /// @param width     Desired output width (0 = use frame's native width)
    /// @param height    Desired output height (0 = use frame's native height)
    /// @return QImage in RGBA8888 format, or null QImage on failure
    static QImage toQImage(mlt_frame_s* frame, int width = 0, int height = 0);
};

} // namespace belugaga
