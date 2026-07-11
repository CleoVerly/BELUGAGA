import Belugaga.UI
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// VideoMonitor.qml — Professional Video Preview Panel
// Belugaga Video Editor
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
import QtQuick

import QtQuick.Controls
import QtQuick.Layouts
import QtMultimedia


Rectangle {
    id: monitorRoot
    color: BelugagaTheme.bgPrimary

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // ─── Monitor Header ───────────────────────────────
        Rectangle {
            Layout.fillWidth: true
            height: 32
            color: BelugagaTheme.bgTertiary

            // Bottom border
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width; height: 1
                color: BelugagaTheme.borderSubtle
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: BelugagaTheme.spaceMd
                anchors.rightMargin: BelugagaTheme.spaceMd

                Text {
                    text: "PROGRAM"
                    font.family: BelugagaTheme.fontFamily
                    font.pixelSize: BelugagaTheme.fontSizeXs
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.5
                    color: BelugagaTheme.textSecondary
                }

                Item { Layout.fillWidth: true }

                // Resolution indicator
                Rectangle {
                    visible: videoPlayer.videoWidth > 0
                    width: resLabel.implicitWidth + BelugagaTheme.spaceMd * 2
                    height: 20
                    radius: BelugagaTheme.radiusXs
                    color: BelugagaTheme.bgQuaternary
                    Layout.alignment: Qt.AlignVCenter

                    Text {
                        id: resLabel
                        anchors.centerIn: parent
                        text: videoPlayer.videoWidth + "×" + videoPlayer.videoHeight
                        font.family: BelugagaTheme.fontFamily
                        font.pixelSize: BelugagaTheme.fontSizeXs
                        color: BelugagaTheme.textTertiary
                    }
                }

                // FPS indicator
                Rectangle {
                    visible: videoPlayer.fps > 0
                    width: fpsLabel.implicitWidth + BelugagaTheme.spaceMd * 2
                    height: 20
                    radius: BelugagaTheme.radiusXs
                    color: BelugagaTheme.bgQuaternary
                    Layout.alignment: Qt.AlignVCenter

                    Text {
                        id: fpsLabel
                        anchors.centerIn: parent
                        text: videoPlayer.fps.toFixed(1) + " fps"
                        font.family: BelugagaTheme.fontFamily
                        font.pixelSize: BelugagaTheme.fontSizeXs
                        color: BelugagaTheme.textTertiary
                    }
                }
            }
        }

        // ─── Video Display Area ───────────────────────────
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: BelugagaTheme.bgMonitor

            // Video output
            VideoOutput {
                id: videoOutput
                anchors.fill: parent
                fillMode: VideoOutput.PreserveAspectFit
            }

            // Empty state overlay
            Column {
                anchors.centerIn: parent
                spacing: BelugagaTheme.spaceLg
                visible: !videoPlayer.source
                opacity: 0.6

                // Monitor icon
                Rectangle {
                    width: 80; height: 56
                    radius: BelugagaTheme.radiusSm
                    color: "transparent"
                    border.color: BelugagaTheme.textTertiary
                    border.width: 1.5
                    anchors.horizontalCenter: parent.horizontalCenter

                    // Play triangle
                    Canvas {
                        anchors.centerIn: parent
                        width: 24; height: 24
                        onPaint: {
                            var ctx = getContext("2d")
                            ctx.fillStyle = BelugagaTheme.textTertiary
                            ctx.beginPath()
                            ctx.moveTo(7, 4)
                            ctx.lineTo(20, 12)
                            ctx.lineTo(7, 20)
                            ctx.closePath()
                            ctx.fill()
                        }
                    }

                    // Stand
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.bottom
                        anchors.topMargin: 2
                        width: 2; height: 8
                        color: BelugagaTheme.textTertiary
                    }
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.bottom
                        anchors.topMargin: 10
                        width: 24; height: 2
                        radius: 1
                        color: BelugagaTheme.textTertiary
                    }
                }

                Text {
                    text: "No Media Loaded"
                    font.family: BelugagaTheme.fontFamily
                    font.pixelSize: BelugagaTheme.fontSizeLg
                    font.weight: Font.DemiBold
                    color: BelugagaTheme.textTertiary
                    anchors.horizontalCenter: parent.horizontalCenter
                }

                Text {
                    text: "Open a file (Ctrl+O) or drag media to begin"
                    font.family: BelugagaTheme.fontFamily
                    font.pixelSize: BelugagaTheme.fontSizeSm
                    color: BelugagaTheme.textTertiary
                    opacity: 0.6
                    anchors.horizontalCenter: parent.horizontalCenter
                }
            }

            // ─── Timecode Overlay (top-left) ──────────────
            Rectangle {
                visible: !!videoPlayer.source
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.margins: BelugagaTheme.spaceMd
                width: tcText.implicitWidth + BelugagaTheme.spaceLg
                height: 24
                radius: BelugagaTheme.radiusXs
                color: Qt.rgba(0, 0, 0, 0.65)

                Text {
                    id: tcText
                    anchors.centerIn: parent
                    text: videoPlayer.formatTimecode(videoPlayer.position)
                    font.family: "Consolas, monospace"
                    font.pixelSize: BelugagaTheme.fontSizeSm
                    color: BelugagaTheme.textPrimary
                }
            }

            // ─── Duration Overlay (top-right) ─────────────
            Rectangle {
                visible: !!videoPlayer.source
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: BelugagaTheme.spaceMd
                width: durText.implicitWidth + BelugagaTheme.spaceLg
                height: 24
                radius: BelugagaTheme.radiusXs
                color: Qt.rgba(0, 0, 0, 0.65)

                Text {
                    id: durText
                    anchors.centerIn: parent
                    text: videoPlayer.formatTimecode(videoPlayer.duration)
                    font.family: "Consolas, monospace"
                    font.pixelSize: BelugagaTheme.fontSizeSm
                    color: BelugagaTheme.textSecondary
                }
            }

            // Click to play/pause
            MouseArea {
                anchors.fill: parent
                onDoubleClicked: {
                    // Toggle fullscreen (future)
                }
                onClicked: {
                    if (videoPlayer.source) {
                        videoPlayer.togglePlayPause()
                    } else {
                        fileDialog.open()
                    }
                }
            }

            // ─── Play/Pause Indicator (center fade) ───────
            Rectangle {
                id: playIndicator
                anchors.centerIn: parent
                width: 64; height: 64; radius: 32
                color: Qt.rgba(0, 0, 0, 0.5)
                opacity: 0
                visible: opacity > 0

                Text {
                    anchors.centerIn: parent
                    text: videoPlayer.state === 1 ? "▶" : "⏸"
                    font.pixelSize: 24
                    color: "#FFFFFF"
                }

                // Fade animation
                SequentialAnimation {
                    id: indicatorAnim
                    PropertyAnimation {
                        target: playIndicator; property: "opacity"
                        to: 1; duration: 80
                    }
                    PauseAnimation { duration: 400 }
                    PropertyAnimation {
                        target: playIndicator; property: "opacity"
                        to: 0; duration: 300; easing.type: Easing.OutCubic
                    }
                }

                Connections {
                    target: videoPlayer
                    function onStateChanged() {
                        if (videoPlayer.source) indicatorAnim.restart()
                    }
                }
            }
        }
    }

    // Connect VideoOutput sink to our player
    Component.onCompleted: {
        videoPlayer.videoSink = videoOutput.videoSink
    }
}
