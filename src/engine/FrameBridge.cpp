// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// FrameBridge.cpp — MLT Frame to Qt Frame Conversion
// Belugaga Video Editor
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

#include "FrameBridge.h"

#include <MltFrame.h>

#include <QDebug>
#include <cstring>

namespace belugaga {

QImage FrameBridge::toQImage(mlt_frame_s* framePtr, int width, int height) {
    if (!framePtr) return {};

    Mlt::Frame frame(framePtr);
    // Prevent Mlt::Frame destructor from closing the frame we don't own
    frame.set("test_audio", 0);

    // Use frame's native dimensions if not specified
    if (width <= 0)  width  = frame.get_int("width");
    if (height <= 0) height = frame.get_int("height");

    if (width <= 0 || height <= 0) {
        qWarning() << "[FrameBridge] Invalid frame dimensions:" << width << "x" << height;
        return {};
    }

    // Request RGBA format from MLT
    mlt_image_format format = mlt_image_rgba;
    const uint8_t* image = frame.get_image(format, width, height);

    if (!image) {
        qWarning() << "[FrameBridge] Failed to get image data from MLT frame.";
        return {};
    }

    // Deep copy the pixel data — MLT will reclaim its buffer
    const int bytesPerLine = width * 4; // RGBA = 4 bytes per pixel
    QImage result(width, height, QImage::Format_RGBA8888);

    for (int y = 0; y < height; ++y) {
        std::memcpy(result.scanLine(y), image + y * bytesPerLine, bytesPerLine);
    }

    return result;
}

} // namespace belugaga
