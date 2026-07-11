pragma Singleton
import QtQuick

QtObject {
    // ─── Background Colors ────────────────────────────────
    // Ultra-dark palette like DaVinci Resolve
    readonly property color bgPrimary:    "#0D0D12"   // Deepest background (window)
    readonly property color bgSecondary:  "#151519"   // Panel backgrounds
    readonly property color bgTertiary:   "#1C1C24"   // Elevated surfaces / cards
    readonly property color bgQuaternary: "#242430"   // Hover states / inputs
    readonly property color bgMonitor:    "#000000"   // Video monitor background

    // ─── Accent Colors ────────────────────────────────────
    readonly property color accentPrimary:   "#6C5CE7"  // Main accent (deep violet)
    readonly property color accentHover:     "#7C6FF7"  // Hover state
    readonly property color accentPressed:   "#5A4BD6"  // Pressed state
    readonly property color accentSecondary: "#00B4D8"  // Secondary (cyan/teal)
    readonly property color accentWarm:      "#F59E0B"  // Warm accent (amber)

    // ─── Text Colors ──────────────────────────────────────
    readonly property color textPrimary:    "#E8E8ED"   // Primary text
    readonly property color textSecondary:  "#8B8B9A"   // Subdued text
    readonly property color textTertiary:   "#5C5C6E"   // Disabled / hints
    readonly property color textOnAccent:   "#FFFFFF"   // Text on accent bg

    // ─── Semantic Colors ──────────────────────────────────
    readonly property color success:   "#22C55E"
    readonly property color warning:   "#F59E0B"
    readonly property color danger:    "#EF4444"
    readonly property color info:      "#3B82F6"

    // ─── Border / Separator ───────────────────────────────
    readonly property color borderSubtle:   "#2A2A38"   // Panel separators
    readonly property color borderFocus:    Qt.rgba(0.42, 0.36, 0.91, 0.6)  // Focus ring
    readonly property color borderHover:    "#3A3A4A"

    // ─── Shadows & Glows ──────────────────────────────────
    readonly property color shadowDark:     Qt.rgba(0, 0, 0, 0.4)
    readonly property color glowAccent:     Qt.rgba(0.42, 0.36, 0.91, 0.15)

    // ─── Transport Control Colors ─────────────────────────
    readonly property color transportBg:    "#111116"
    readonly property color transportPlay:  "#22C55E"   // Play = green
    readonly property color transportPause: "#F59E0B"   // Pause = amber
    readonly property color transportStop:  "#EF4444"   // Stop = red

    // ─── Timeline Colors (for future phases) ──────────────
    readonly property color timelineRuler:    "#3A3A4A"
    readonly property color timelinePlayhead: "#6C5CE7"
    readonly property color clipVideo:        "#3B82F6"
    readonly property color clipAudio:        "#22C55E"

    // ─── Corner Radii ─────────────────────────────────────
    readonly property int radiusXs:  4
    readonly property int radiusSm:  6
    readonly property int radiusMd:  8
    readonly property int radiusLg:  12
    readonly property int radiusXl:  16

    // ─── Spacing ──────────────────────────────────────────
    readonly property int spaceXxs: 2
    readonly property int spaceXs:  4
    readonly property int spaceSm:  8
    readonly property int spaceMd:  12
    readonly property int spaceLg:  16
    readonly property int spaceXl:  24
    readonly property int spaceXxl: 32

    // ─── Typography ───────────────────────────────────────
    readonly property string fontFamily:  "Inter, Segoe UI, system-ui, sans-serif"
    readonly property int fontSizeXs:     10
    readonly property int fontSizeSm:     11
    readonly property int fontSizeMd:     13
    readonly property int fontSizeLg:     15
    readonly property int fontSizeXl:     18
    readonly property int fontSizeTitle:  22

    // ─── Panel Dimensions ─────────────────────────────────
    readonly property int headerHeight:    36   // Top menu bar
    readonly property int controlBarHeight: 72  // Transport controls
    readonly property int statusBarHeight:  28  // Bottom status bar
    readonly property int sidebarWidth:    240  // Side panels

    // ─── Animation Durations ──────────────────────────────
    readonly property int animFast:   120
    readonly property int animNormal: 200
    readonly property int animSlow:   350

    // ─── Opacity Levels ───────────────────────────────────
    readonly property real opacityDisabled:  0.38
    readonly property real opacitySubdued:   0.60
    readonly property real opacityHover:     0.08
    readonly property real opacityPressed:   0.16
}
