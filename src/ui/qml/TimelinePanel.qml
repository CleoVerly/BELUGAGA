import Belugaga.UI
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// TimelinePanel.qml — Multitrack timeline (ruler + lanes + playhead)
// Belugaga Video Editor
//
// One lane per track from videoPlayer.timelineModel. Clips sit on a shared
// millisecond axis with the playhead. Click a clip to select it; Split cuts
// the clip under the playhead, Delete removes the selection. Click the ruler
// or an empty lane to scrub.
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: panel
    color: BelugagaTheme.bgSecondary

    // ── Time scale ────────────────────────────────────────
    property real zoom: 1.0
    readonly property real pxPerMs: 0.05 * zoom
    readonly property int trackHeaderWidth: 48
    readonly property int rulerHeight: 22
    readonly property int laneHeight: 40

    // ── Selection ─────────────────────────────────────────
    property int selectedTrack: 0
    property int selectedClip: -1   // clipIndex within the track, -1 = none

    readonly property real durationMs: videoPlayer.duration
    readonly property real contentWidth:
        Math.max(lanes.width, durationMs * pxPerMs + 40)

    // Convenience helpers used by both the toolbar and global shortcuts.
    function splitAtPlayhead() {
        videoPlayer.splitAtPlayhead(selectedTrack)
        selectedClip = -1
    }
    function deleteSelected() {
        if (selectedClip >= 0) {
            videoPlayer.removeClip(selectedTrack, selectedClip)
            selectedClip = -1
        }
    }

    // Top border
    Rectangle {
        anchors.top: parent.top
        width: parent.width; height: 1
        color: BelugagaTheme.borderSubtle
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // ═══ Header strip ═══════════════════════════════════
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 28
            color: BelugagaTheme.bgTertiary

            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width; height: 1
                color: BelugagaTheme.borderSubtle
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: BelugagaTheme.spaceMd
                anchors.rightMargin: BelugagaTheme.spaceMd
                spacing: BelugagaTheme.spaceMd

                Text {
                    text: "TIMELINE"
                    font.family: BelugagaTheme.fontFamily
                    font.pixelSize: BelugagaTheme.fontSizeXs
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.5
                    color: BelugagaTheme.textSecondary
                }

                // ── Edit tools ──
                Row {
                    spacing: BelugagaTheme.spaceXs
                    Repeater {
                        model: [
                            { key: "split",  label: "Split" },
                            { key: "delete", label: "Delete" }
                        ]
                        delegate: AbstractButton {
                            required property var modelData
                            readonly property bool isDelete: modelData.key === "delete"
                            enabled: isDelete ? panel.selectedClip >= 0 : true
                            height: 20
                            width: toolLabel.implicitWidth + BelugagaTheme.spaceMd

                            contentItem: Text {
                                id: toolLabel
                                text: parent.modelData.label
                                font.family: BelugagaTheme.fontFamily
                                font.pixelSize: BelugagaTheme.fontSizeXs
                                color: parent.enabled
                                    ? (parent.isDelete ? BelugagaTheme.danger : BelugagaTheme.textSecondary)
                                    : BelugagaTheme.textTertiary
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                            background: Rectangle {
                                radius: BelugagaTheme.radiusXs
                                color: parent.hovered && parent.enabled
                                    ? BelugagaTheme.bgQuaternary : "transparent"
                                border.width: 1
                                border.color: BelugagaTheme.borderSubtle
                            }
                            onClicked: isDelete ? panel.deleteSelected() : panel.splitAtPlayhead()
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: videoPlayer.formatTimecode(videoPlayer.position)
                          + " / " + videoPlayer.formatTimecode(videoPlayer.duration)
                    font.family: BelugagaTheme.fontFamily
                    font.pixelSize: BelugagaTheme.fontSizeXs
                    color: BelugagaTheme.textSecondary
                }

                // Zoom out / in
                Row {
                    spacing: BelugagaTheme.spaceXs
                    Repeater {
                        model: [{ t: "−", d: 1 / 1.25 }, { t: "+", d: 1.25 }]
                        delegate: AbstractButton {
                            required property var modelData
                            width: 20; height: 18
                            contentItem: Text {
                                text: parent.modelData.t
                                font.pixelSize: BelugagaTheme.fontSizeSm
                                color: BelugagaTheme.textSecondary
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                            background: Rectangle {
                                radius: BelugagaTheme.radiusXs
                                color: parent.hovered ? BelugagaTheme.bgQuaternary : "transparent"
                            }
                            onClicked: panel.zoom = Math.max(0.1, Math.min(20, panel.zoom * modelData.d))
                        }
                    }
                }
            }
        }

        // ═══ Track area ═════════════════════════════════════
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            // ── Track header column ──
            Rectangle {
                Layout.preferredWidth: panel.trackHeaderWidth
                Layout.fillHeight: true
                color: BelugagaTheme.bgTertiary

                Rectangle {
                    anchors.right: parent.right
                    width: 1; height: parent.height
                    color: BelugagaTheme.borderSubtle
                }

                // Labels aligned with lanes (offset past the ruler).
                Column {
                    y: panel.rulerHeight
                    width: parent.width
                    Repeater {
                        model: videoPlayer.timelineModel.trackCount
                        delegate: Item {
                            required property int index
                            width: parent.width
                            height: panel.laneHeight
                            Text {
                                anchors.centerIn: parent
                                text: videoPlayer.timelineModel.trackName(index)
                                font.family: BelugagaTheme.fontFamily
                                font.pixelSize: BelugagaTheme.fontSizeSm
                                font.weight: Font.DemiBold
                                color: panel.selectedTrack === index
                                    ? BelugagaTheme.textPrimary : BelugagaTheme.textSecondary
                            }
                        }
                    }
                }
            }

            // ── Scrollable lanes ──
            Flickable {
                id: lanes
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                contentWidth: panel.contentWidth
                contentHeight: height
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.horizontal: ScrollBar { policy: ScrollBar.AsNeeded }

                Item {
                    id: timelineContent
                    width: panel.contentWidth
                    height: lanes.height

                    // ── Ruler ──
                    Item {
                        id: ruler
                        width: parent.width
                        height: panel.rulerHeight

                        Rectangle { anchors.fill: parent; color: BelugagaTheme.bgSecondary }
                        Rectangle {
                            anchors.bottom: parent.bottom
                            width: parent.width; height: 1
                            color: BelugagaTheme.timelineRuler
                        }
                        MouseArea {
                            anchors.fill: parent
                            onPressed: (m) => { if (panel.pxPerMs > 0) videoPlayer.seek(m.x / panel.pxPerMs) }
                        }

                        Repeater {
                            model: Math.floor(panel.contentWidth / (1000 * panel.pxPerMs)) + 1
                            delegate: Item {
                                required property int index
                                x: index * 1000 * panel.pxPerMs
                                height: ruler.height
                                Rectangle {
                                    anchors.bottom: parent.bottom
                                    width: 1
                                    height: index % 5 === 0 ? 8 : 4
                                    color: BelugagaTheme.timelineRuler
                                }
                                Text {
                                    visible: index % 5 === 0
                                    x: 3; y: 1
                                    text: {
                                        var m = Math.floor(index / 60)
                                        var s = index % 60
                                        return m + ":" + (s < 10 ? "0" + s : s)
                                    }
                                    font.family: BelugagaTheme.fontFamily
                                    font.pixelSize: BelugagaTheme.fontSizeXs
                                    color: BelugagaTheme.textTertiary
                                }
                            }
                        }
                    }

                    // ── Lanes (one per track) ──
                    Repeater {
                        model: videoPlayer.timelineModel.trackCount
                        delegate: Item {
                            id: lane
                            required property int index
                            readonly property bool isAudio:
                                videoPlayer.timelineModel.trackType(index) === "audio"
                            readonly property color clipColor:
                                isAudio ? BelugagaTheme.clipAudio : BelugagaTheme.clipVideo

                            y: panel.rulerHeight + index * panel.laneHeight
                            width: timelineContent.width
                            height: panel.laneHeight

                            // Lane background (alternating tint) + separator.
                            Rectangle {
                                anchors.fill: parent
                                color: index % 2 === 0 ? BelugagaTheme.bgPrimary : BelugagaTheme.bgSecondary
                            }
                            Rectangle {
                                anchors.bottom: parent.bottom
                                width: parent.width; height: 1
                                color: BelugagaTheme.borderSubtle
                            }

                            // Click empty lane → select track + scrub.
                            MouseArea {
                                anchors.fill: parent
                                onPressed: (m) => {
                                    panel.selectedTrack = lane.index
                                    panel.selectedClip = -1
                                    if (panel.pxPerMs > 0) videoPlayer.seek(m.x / panel.pxPerMs)
                                }
                            }

                            // Clips. The revision comma-dependency forces a
                            // re-query whenever the timeline changes.
                            Repeater {
                                model: (videoPlayer.timelineModel.revision,
                                        videoPlayer.timelineModel.clipsForTrack(lane.index))
                                delegate: Rectangle {
                                    id: clip
                                    required property var modelData
                                    readonly property bool selected:
                                        panel.selectedTrack === lane.index
                                        && panel.selectedClip === modelData.clipIndex

                                    x: modelData.startMs * panel.pxPerMs
                                    y: 3
                                    width: Math.max(2, modelData.durationMs * panel.pxPerMs)
                                    height: lane.height - 7
                                    radius: BelugagaTheme.radiusSm
                                    color: clipMouse.containsMouse
                                        ? Qt.lighter(lane.clipColor, 1.2) : lane.clipColor
                                    border.color: selected
                                        ? BelugagaTheme.textPrimary : BelugagaTheme.borderSubtle
                                    border.width: selected ? 2 : 1
                                    clip: true

                                    Behavior on color { ColorAnimation { duration: BelugagaTheme.animFast } }

                                    Rectangle {
                                        width: parent.width; height: 3
                                        radius: BelugagaTheme.radiusSm
                                        color: Qt.lighter(lane.clipColor, 1.5)
                                    }

                                    Text {
                                        anchors.left: parent.left
                                        anchors.leftMargin: BelugagaTheme.spaceSm
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: parent.width - BelugagaTheme.spaceSm * 2
                                        text: clip.modelData.name
                                        elide: Text.ElideMiddle
                                        font.family: BelugagaTheme.fontFamily
                                        font.pixelSize: BelugagaTheme.fontSizeXs
                                        color: BelugagaTheme.textOnAccent
                                    }

                                    MouseArea {
                                        id: clipMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onClicked: {
                                            panel.selectedTrack = lane.index
                                            panel.selectedClip = clip.modelData.clipIndex
                                        }
                                        onDoubleClicked:
                                            videoPlayer.seek(clip.modelData.startMs)
                                    }
                                }
                            }
                        }
                    }

                    // ── Playhead ──
                    Rectangle {
                        x: videoPlayer.position * panel.pxPerMs
                        y: 0
                        width: 2
                        height: panel.rulerHeight
                               + videoPlayer.timelineModel.trackCount * panel.laneHeight
                        color: BelugagaTheme.timelinePlayhead

                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 0
                            width: 10; height: 8
                            radius: 2
                            color: BelugagaTheme.timelinePlayhead
                        }
                    }
                }
            }
        }
    }

    // Empty-state hint.
    Text {
        anchors.centerIn: parent
        visible: videoPlayer.timelineModel.clipCount(0) === 0
                 && videoPlayer.timelineModel.clipCount(1) === 0
        text: "No clips — import media and add it to the timeline"
        font.family: BelugagaTheme.fontFamily
        font.pixelSize: BelugagaTheme.fontSizeXs
        color: BelugagaTheme.textTertiary
        opacity: 0.6
    }
}
