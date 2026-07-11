import Belugaga.UI
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// MediaPool.qml — Media bin sidebar (imported sources)
// Belugaga Video Editor
//
// Lists mediaLibrary items. Double-click (or the + button) appends a source
// to the timeline via videoPlayer.appendClip. Import is delegated to the
// parent through the importRequested() signal so a single FileDialog is shared.
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: pool
    color: BelugagaTheme.bgSecondary

    signal importRequested()

    // Right border
    Rectangle {
        anchors.right: parent.right
        width: 1; height: parent.height
        color: BelugagaTheme.borderSubtle
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // ── Panel header ──
        Rectangle {
            Layout.fillWidth: true
            height: 32
            color: BelugagaTheme.bgTertiary

            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width; height: 1
                color: BelugagaTheme.borderSubtle
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: BelugagaTheme.spaceMd
                anchors.rightMargin: BelugagaTheme.spaceSm

                Text {
                    text: "MEDIA POOL"
                    font.family: BelugagaTheme.fontFamily
                    font.pixelSize: BelugagaTheme.fontSizeXs
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.5
                    color: BelugagaTheme.textSecondary
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: mediaLibrary.count > 0 ? mediaLibrary.count : ""
                    font.family: BelugagaTheme.fontFamily
                    font.pixelSize: BelugagaTheme.fontSizeXs
                    color: BelugagaTheme.textTertiary
                }
            }
        }

        // ── Media list / empty state ──
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            // Empty state
            Column {
                anchors.centerIn: parent
                spacing: BelugagaTheme.spaceMd
                visible: mediaLibrary.count === 0

                Rectangle {
                    width: 56; height: 56; radius: 28
                    color: BelugagaTheme.bgTertiary
                    border.color: BelugagaTheme.borderSubtle
                    border.width: 1
                    anchors.horizontalCenter: parent.horizontalCenter

                    Text {
                        anchors.centerIn: parent
                        text: "+"
                        font.pixelSize: 24
                        font.weight: Font.Light
                        color: BelugagaTheme.textSecondary
                    }
                }
                Text {
                    text: "Import Media"
                    font.family: BelugagaTheme.fontFamily
                    font.pixelSize: BelugagaTheme.fontSizeSm
                    color: BelugagaTheme.textSecondary
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                Text {
                    text: "Click Import below or\nFile > Open"
                    font.family: BelugagaTheme.fontFamily
                    font.pixelSize: BelugagaTheme.fontSizeXs
                    color: BelugagaTheme.textTertiary
                    horizontalAlignment: Text.AlignHCenter
                    anchors.horizontalCenter: parent.horizontalCenter
                }
            }

            // Item list
            ListView {
                id: list
                anchors.fill: parent
                anchors.margins: BelugagaTheme.spaceSm
                spacing: BelugagaTheme.spaceXs
                clip: true
                visible: mediaLibrary.count > 0
                model: mediaLibrary
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                delegate: Rectangle {
                    id: card
                    required property int index
                    required property string path
                    required property string name
                    required property int mediaWidth
                    required property int mediaHeight
                    required property string durationText

                    width: ListView.view.width
                    height: 60
                    radius: BelugagaTheme.radiusSm
                    color: cardMouse.containsMouse
                        ? BelugagaTheme.bgQuaternary : BelugagaTheme.bgTertiary
                    border.color: cardMouse.containsMouse
                        ? BelugagaTheme.accentPrimary : BelugagaTheme.borderSubtle
                    border.width: 1

                    Behavior on color { ColorAnimation { duration: BelugagaTheme.animFast } }

                    MouseArea {
                        id: cardMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onDoubleClicked: videoPlayer.appendClip("file:///" + card.path)
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: BelugagaTheme.spaceSm
                        spacing: BelugagaTheme.spaceSm

                        // Thumbnail placeholder
                        Rectangle {
                            Layout.preferredWidth: 42
                            Layout.preferredHeight: 42
                            radius: BelugagaTheme.radiusXs
                            color: BelugagaTheme.clipVideo
                            opacity: 0.25

                            Text {
                                anchors.centerIn: parent
                                text: "▶"
                                font.pixelSize: 16
                                color: BelugagaTheme.clipVideo
                                opacity: 1.0
                            }
                        }

                        Column {
                            Layout.fillWidth: true
                            spacing: 2

                            Text {
                                text: card.name
                                font.family: BelugagaTheme.fontFamily
                                font.pixelSize: BelugagaTheme.fontSizeSm
                                color: BelugagaTheme.textPrimary
                                elide: Text.ElideMiddle
                                width: parent.width
                            }
                            Text {
                                text: card.mediaWidth + "×" + card.mediaHeight
                                      + "  •  " + card.durationText
                                font.family: BelugagaTheme.fontFamily
                                font.pixelSize: BelugagaTheme.fontSizeXs
                                color: BelugagaTheme.textTertiary
                            }
                        }

                        // Add-to-timeline button (appears on hover)
                        AbstractButton {
                            id: addBtn
                            Layout.preferredWidth: 24
                            Layout.preferredHeight: 24
                            Layout.alignment: Qt.AlignVCenter
                            opacity: cardMouse.containsMouse || addBtn.hovered ? 1.0 : 0.0
                            ToolTip.visible: addBtn.hovered
                            ToolTip.text: "Add to timeline"

                            Behavior on opacity { NumberAnimation { duration: BelugagaTheme.animFast } }

                            contentItem: Text {
                                text: "+"
                                font.pixelSize: 16
                                font.weight: Font.Bold
                                color: BelugagaTheme.textOnAccent
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                            background: Rectangle {
                                radius: BelugagaTheme.radiusXs
                                color: addBtn.hovered
                                    ? BelugagaTheme.accentHover : BelugagaTheme.accentPrimary
                            }
                            onClicked: videoPlayer.appendClip("file:///" + card.path)
                        }
                    }
                }
            }
        }

        // ── Import button ──
        Rectangle {
            Layout.fillWidth: true
            height: 40
            color: BelugagaTheme.bgTertiary

            Rectangle {
                width: parent.width; height: 1
                color: BelugagaTheme.borderSubtle
            }

            AbstractButton {
                id: importBtn
                anchors.fill: parent
                anchors.margins: BelugagaTheme.spaceXs

                contentItem: Row {
                    anchors.centerIn: parent
                    spacing: BelugagaTheme.spaceXs

                    Text {
                        text: "+"
                        font.pixelSize: 14
                        font.weight: Font.Bold
                        color: BelugagaTheme.accentPrimary
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        text: "Import"
                        font.family: BelugagaTheme.fontFamily
                        font.pixelSize: BelugagaTheme.fontSizeSm
                        color: importBtn.hovered ? BelugagaTheme.textPrimary : BelugagaTheme.textSecondary
                        anchors.verticalCenter: parent.verticalCenter

                        Behavior on color { ColorAnimation { duration: BelugagaTheme.animFast } }
                    }
                }

                background: Rectangle {
                    radius: BelugagaTheme.radiusSm
                    color: importBtn.hovered ? BelugagaTheme.bgQuaternary : "transparent"

                    Behavior on color { ColorAnimation { duration: BelugagaTheme.animFast } }
                }

                onClicked: pool.importRequested()
            }
        }
    }
}
