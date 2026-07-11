import Belugaga.UI
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// Main.qml — Root Window (DaVinci Resolve-style layout)
// Belugaga Video Editor
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
import QtQuick

import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import QtMultimedia


ApplicationWindow {
    id: root
    width: 1280
    height: 800
    minimumWidth: 960
    minimumHeight: 600
    visible: true
    title: videoPlayer.source ? ("BELUGAGA — " + videoPlayer.source.split('/').pop()) : "BELUGAGA"
    color: BelugagaTheme.bgPrimary

    // ═══════════════════════════════════════════════════════
    // HEADER BAR — Top menu/toolbar
    // ═══════════════════════════════════════════════════════
    header: Rectangle {
        width: parent.width
        height: BelugagaTheme.headerHeight
        color: BelugagaTheme.bgSecondary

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
            spacing: 0

            // ── Logo / Brand ──
            Row {
                spacing: BelugagaTheme.spaceXs
                Layout.alignment: Qt.AlignVCenter

                // Accent dot
                Rectangle {
                    width: 8; height: 8; radius: 4
                    color: BelugagaTheme.accentPrimary
                    anchors.verticalCenter: parent.verticalCenter

                    // Glow effect
                    Rectangle {
                        anchors.centerIn: parent
                        width: 14; height: 14; radius: 7
                        color: "transparent"
                        border.color: BelugagaTheme.glowAccent
                        border.width: 3
                    }
                }

                Text {
                    text: "BELUGAGA"
                    font.family: BelugagaTheme.fontFamily
                    font.pixelSize: BelugagaTheme.fontSizeMd
                    font.weight: Font.Bold
                    font.letterSpacing: 2
                    color: BelugagaTheme.textPrimary
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            // ── Spacer ──
            Item { Layout.fillWidth: true }

            // ── Menu Items ──
            Row {
                spacing: BelugagaTheme.spaceXs
                Layout.alignment: Qt.AlignVCenter

                Repeater {
                    model: ["File", "Edit", "View", "Tools", "Help"]
                    delegate: AbstractButton {
                        id: menuBtn
                        width: menuLabel.implicitWidth + BelugagaTheme.spaceLg * 2
                        height: BelugagaTheme.headerHeight

                        contentItem: Text {
                            id: menuLabel
                            text: modelData
                            font.family: BelugagaTheme.fontFamily
                            font.pixelSize: BelugagaTheme.fontSizeSm
                            color: menuBtn.hovered ? BelugagaTheme.textPrimary : BelugagaTheme.textSecondary
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter

                            Behavior on color { ColorAnimation { duration: BelugagaTheme.animFast } }
                        }

                        background: Rectangle {
                            color: menuBtn.hovered ? BelugagaTheme.bgTertiary : "transparent"
                            radius: BelugagaTheme.radiusXs

                            Behavior on color { ColorAnimation { duration: BelugagaTheme.animFast } }
                        }

                        onClicked: {
                            if (modelData === "File") fileDialog.open()
                        }
                    }
                }
            }

            // ── Spacer ──
            Item { Layout.fillWidth: true }

            // ── Right side info ──
            Text {
                text: "v0.1.0"
                font.family: BelugagaTheme.fontFamily
                font.pixelSize: BelugagaTheme.fontSizeXs
                color: BelugagaTheme.textTertiary
                Layout.alignment: Qt.AlignVCenter
            }
        }
    }

    // ═══════════════════════════════════════════════════════
    // MAIN CONTENT AREA
    // ═══════════════════════════════════════════════════════
    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // ─── Upper Section: Panels ────────────────────────
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            // ════════════════════════════════════════════════
            // LEFT SIDEBAR — Media Bin
            // ════════════════════════════════════════════════
            MediaPool {
                Layout.preferredWidth: BelugagaTheme.sidebarWidth
                Layout.fillHeight: true
                onImportRequested: fileDialog.open()
            }

            // ════════════════════════════════════════════════
            // CENTER — Video Monitor
            // ════════════════════════════════════════════════
            VideoMonitor {
                Layout.fillWidth: true
                Layout.fillHeight: true
            }
        }

        // ─── Transport / Control Bar ──────────────────────
        ControlBar {
            Layout.fillWidth: true
        }

        // ─── Timeline ─────────────────────────────────────
        TimelinePanel {
            id: timelinePanel
            Layout.fillWidth: true
            Layout.preferredHeight: 200
        }

        // ─── Status Bar ───────────────────────────────────
        StatusBar {
            Layout.fillWidth: true
        }
    }

    // ═══════════════════════════════════════════════════════
    // FILE DIALOG
    // ═══════════════════════════════════════════════════════
    FileDialog {
        id: fileDialog
        title: "Import Media"
        fileMode: FileDialog.OpenFiles
        nameFilters: [
            "Video Files (*.mp4 *.mkv *.avi *.mov *.webm *.wmv *.flv *.ts *.m4v)",
            "Audio Files (*.mp3 *.wav *.flac *.aac *.ogg *.m4a)",
            "All Files (*)"
        ]
        onAccepted: {
            for (var i = 0; i < selectedFiles.length; ++i)
                mediaLibrary.add(selectedFiles[i])
        }
    }

    // ═══════════════════════════════════════════════════════
    // KEYBOARD SHORTCUTS
    // ═══════════════════════════════════════════════════════
    Shortcut {
        sequence: "Space"
        onActivated: videoPlayer.togglePlayPause()
    }
    Shortcut {
        sequence: "Ctrl+O"
        onActivated: fileDialog.open()
    }
    Shortcut {
        sequence: "S"
        onActivated: timelinePanel.splitAtPlayhead()
    }
    Shortcut {
        sequences: ["Delete", "Backspace"]
        onActivated: timelinePanel.deleteSelected()
    }
    Shortcut {
        sequence: "Home"
        onActivated: videoPlayer.seek(0)
    }
    Shortcut {
        sequence: "End"
        onActivated: videoPlayer.seek(videoPlayer.duration)
    }
    Shortcut {
        sequence: "Left"
        onActivated: {
            var step = 1000.0 / (videoPlayer.fps > 0 ? videoPlayer.fps : 30)
            videoPlayer.seek(Math.max(0, videoPlayer.position - step))
        }
    }
    Shortcut {
        sequence: "Right"
        onActivated: {
            var step = 1000.0 / (videoPlayer.fps > 0 ? videoPlayer.fps : 30)
            videoPlayer.seek(Math.min(videoPlayer.duration, videoPlayer.position + step))
        }
    }
}
