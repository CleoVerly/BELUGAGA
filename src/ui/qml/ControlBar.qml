import Belugaga.UI
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// ControlBar.qml — Professional Transport Controls
// Inspired by DaVinci Resolve / Premiere Pro
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
import QtQuick

import QtQuick.Controls
import QtQuick.Layouts


Rectangle {
    id: controlBar
    height: BelugagaTheme.controlBarHeight
    color: BelugagaTheme.transportBg

    // Top border
    Rectangle {
        width: parent.width; height: 1
        color: BelugagaTheme.borderSubtle
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: 1
        spacing: 0

        // ─── Seek Slider ──────────────────────────────────
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 20

            // Track background
            Rectangle {
                id: seekTrack
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: BelugagaTheme.spaceLg
                anchors.rightMargin: BelugagaTheme.spaceLg
                height: seekMouse.containsMouse || seekMouse.pressed ? 6 : 3
                radius: height / 2
                color: BelugagaTheme.bgQuaternary

                Behavior on height {
                    NumberAnimation { duration: BelugagaTheme.animFast; easing.type: Easing.OutCubic }
                }

                // Progress fill
                Rectangle {
                    width: videoPlayer.duration > 0
                        ? parent.width * (videoPlayer.position / videoPlayer.duration) : 0
                    height: parent.height
                    radius: parent.radius
                    color: BelugagaTheme.accentPrimary

                    Behavior on width {
                        enabled: !seekMouse.pressed
                        NumberAnimation { duration: 50 }
                    }

                    // Glow effect on the progress bar
                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        color: "transparent"
                        border.color: BelugagaTheme.glowAccent
                        border.width: seekMouse.containsMouse ? 2 : 0

                        Behavior on border.width {
                            NumberAnimation { duration: BelugagaTheme.animFast }
                        }
                    }
                }

                // Seek handle
                Rectangle {
                    id: seekHandle
                    x: videoPlayer.duration > 0
                        ? Math.min(parent.width - width,
                            parent.width * (videoPlayer.position / videoPlayer.duration) - width / 2)
                        : -width / 2
                    anchors.verticalCenter: parent.verticalCenter
                    width: seekMouse.containsMouse || seekMouse.pressed ? 14 : 0
                    height: width
                    radius: width / 2
                    color: BelugagaTheme.accentPrimary
                    border.color: "#FFFFFF"
                    border.width: 2
                    opacity: seekMouse.containsMouse || seekMouse.pressed ? 1 : 0

                    Behavior on width {
                        NumberAnimation { duration: BelugagaTheme.animFast; easing.type: Easing.OutCubic }
                    }
                    Behavior on opacity {
                        NumberAnimation { duration: BelugagaTheme.animFast }
                    }

                    // Outer glow
                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width + 6; height: width; radius: width / 2
                        color: "transparent"
                        border.color: BelugagaTheme.glowAccent
                        border.width: 3
                        visible: seekMouse.pressed
                    }
                }

                // Mouse interaction area
                MouseArea {
                    id: seekMouse
                    anchors.fill: parent
                    anchors.topMargin: -8
                    anchors.bottomMargin: -8
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor

                    onPressed: function(mouse) {
                        seekToMouse(mouse.x)
                    }
                    onPositionChanged: function(mouse) {
                        if (pressed) seekToMouse(mouse.x)
                    }

                    function seekToMouse(mouseX) {
                        var ratio = Math.max(0, Math.min(1, mouseX / seekTrack.width))
                        videoPlayer.seek(ratio * videoPlayer.duration)
                    }
                }
            }
        }

        // ─── Transport Buttons + Timecode ─────────────────
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.leftMargin: BelugagaTheme.spaceLg
            Layout.rightMargin: BelugagaTheme.spaceLg
            spacing: BelugagaTheme.spaceSm

            // ── Left: Timecode ────────────────────────────
            Row {
                spacing: BelugagaTheme.spaceXs
                Layout.alignment: Qt.AlignVCenter

                // Current position
                Text {
                    text: videoPlayer.formatTimecode(videoPlayer.position)
                    font.family: "Consolas, monospace"
                    font.pixelSize: BelugagaTheme.fontSizeMd
                    font.weight: Font.DemiBold
                    color: BelugagaTheme.textPrimary
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: "/"
                    font.family: BelugagaTheme.fontFamily
                    font.pixelSize: BelugagaTheme.fontSizeSm
                    color: BelugagaTheme.textTertiary
                    anchors.verticalCenter: parent.verticalCenter
                }

                // Duration
                Text {
                    text: videoPlayer.formatTimecode(videoPlayer.duration)
                    font.family: "Consolas, monospace"
                    font.pixelSize: BelugagaTheme.fontSizeSm
                    color: BelugagaTheme.textSecondary
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            Item { Layout.fillWidth: true }

            // ── Center: Transport Buttons ─────────────────
            Row {
                spacing: BelugagaTheme.spaceMd
                Layout.alignment: Qt.AlignVCenter

                // Go to start
                TransportButton {
                    iconText: "⏮"
                    tooltip: "Go to Start (Home)"
                    onClicked: videoPlayer.seek(0)
                }

                // Step back
                TransportButton {
                    iconText: "◀◀"
                    tooltip: "Step Back (←)"
                    onClicked: {
                        var step = 1000.0 / (videoPlayer.fps > 0 ? videoPlayer.fps : 30)
                        videoPlayer.seek(Math.max(0, videoPlayer.position - step))
                    }
                }

                // Play / Pause (larger)
                AbstractButton {
                    id: playBtn
                    width: 44; height: 44

                    contentItem: Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: {
                            if (playBtn.pressed) return BelugagaTheme.accentPressed
                            if (playBtn.hovered) return BelugagaTheme.accentHover
                            return BelugagaTheme.accentPrimary
                        }

                        Behavior on color { ColorAnimation { duration: BelugagaTheme.animFast } }

                        // Subtle shadow
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: -2
                            radius: width / 2
                            z: -1
                            color: "transparent"
                            border.color: BelugagaTheme.glowAccent
                            border.width: playBtn.hovered ? 3 : 0

                            Behavior on border.width {
                                NumberAnimation { duration: BelugagaTheme.animNormal }
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: videoPlayer.state === 1 ? "⏸" : "▶"
                            font.pixelSize: 18
                            color: BelugagaTheme.textOnAccent
                        }
                    }

                    background: Item {}

                    onClicked: videoPlayer.togglePlayPause()

                    ToolTip.visible: hovered
                    ToolTip.text: videoPlayer.state === 1 ? "Pause (Space)" : "Play (Space)"
                    ToolTip.delay: 600
                }

                // Step forward
                TransportButton {
                    iconText: "▶▶"
                    tooltip: "Step Forward (→)"
                    onClicked: {
                        var step = 1000.0 / (videoPlayer.fps > 0 ? videoPlayer.fps : 30)
                        videoPlayer.seek(Math.min(videoPlayer.duration, videoPlayer.position + step))
                    }
                }

                // Go to end
                TransportButton {
                    iconText: "⏭"
                    tooltip: "Go to End (End)"
                    onClicked: videoPlayer.seek(videoPlayer.duration)
                }
            }

            Item { Layout.fillWidth: true }

            // ── Right: Volume + State Badge ───────────────
            Row {
                spacing: BelugagaTheme.spaceMd
                Layout.alignment: Qt.AlignVCenter

                // Volume
                Row {
                    spacing: BelugagaTheme.spaceXs
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        text: videoPlayer.volume > 0.5 ? "🔊"
                            : videoPlayer.volume > 0 ? "🔉" : "🔇"
                        font.pixelSize: 14
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Slider {
                        id: volumeSlider
                        width: 80
                        from: 0; to: 1
                        value: videoPlayer.volume
                        anchors.verticalCenter: parent.verticalCenter

                        onMoved: videoPlayer.volume = value

                        background: Rectangle {
                            x: volumeSlider.leftPadding
                            y: volumeSlider.topPadding + volumeSlider.availableHeight / 2 - height / 2
                            width: volumeSlider.availableWidth
                            height: 3; radius: 1.5
                            color: BelugagaTheme.bgQuaternary

                            Rectangle {
                                width: volumeSlider.visualPosition * parent.width
                                height: parent.height; radius: parent.radius
                                color: BelugagaTheme.accentSecondary
                            }
                        }

                        handle: Rectangle {
                            x: volumeSlider.leftPadding + volumeSlider.visualPosition
                                * (volumeSlider.availableWidth - width)
                            y: volumeSlider.topPadding + volumeSlider.availableHeight / 2 - height / 2
                            width: volumeSlider.hovered || volumeSlider.pressed ? 12 : 0
                            height: width; radius: width / 2
                            color: BelugagaTheme.accentSecondary
                            border.color: "#FFFFFF"; border.width: 1.5

                            Behavior on width {
                                NumberAnimation { duration: BelugagaTheme.animFast }
                            }
                        }
                    }
                }

                // State badge
                Rectangle {
                    width: stateLabel.implicitWidth + BelugagaTheme.spaceMd * 2
                    height: 22
                    radius: BelugagaTheme.radiusXs
                    color: {
                        switch(videoPlayer.state) {
                            case 1: return Qt.rgba(0.133, 0.773, 0.369, 0.15)  // Playing
                            case 2: return Qt.rgba(0.961, 0.620, 0.043, 0.15)  // Paused
                            default: return BelugagaTheme.bgQuaternary            // Stopped
                        }
                    }
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        id: stateLabel
                        anchors.centerIn: parent
                        text: {
                            switch(videoPlayer.state) {
                                case 1: return "● PLAYING"
                                case 2: return "● PAUSED"
                                default: return "● READY"
                            }
                        }
                        font.family: BelugagaTheme.fontFamily
                        font.pixelSize: BelugagaTheme.fontSizeXs
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.5
                        color: {
                            switch(videoPlayer.state) {
                                case 1: return BelugagaTheme.success
                                case 2: return BelugagaTheme.warning
                                default: return BelugagaTheme.textTertiary
                            }
                        }
                    }
                }
            }
        }
    }

    // ═══════════════════════════════════════════════════════
    // TRANSPORT BUTTON COMPONENT
    // ═══════════════════════════════════════════════════════
    component TransportButton: AbstractButton {
        id: tBtn
        property string iconText: ""
        property string tooltip: ""

        width: 32; height: 32

        contentItem: Text {
            text: tBtn.iconText
            font.pixelSize: 13
            color: tBtn.hovered ? BelugagaTheme.textPrimary : BelugagaTheme.textSecondary
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter

            Behavior on color { ColorAnimation { duration: BelugagaTheme.animFast } }
        }

        background: Rectangle {
            radius: BelugagaTheme.radiusSm
            color: {
                if (tBtn.pressed) return Qt.rgba(1, 1, 1, BelugagaTheme.opacityPressed)
                if (tBtn.hovered) return Qt.rgba(1, 1, 1, BelugagaTheme.opacityHover)
                return "transparent"
            }

            Behavior on color { ColorAnimation { duration: BelugagaTheme.animFast } }
        }

        ToolTip.visible: hovered && tooltip
        ToolTip.text: tooltip
        ToolTip.delay: 600
    }
}
