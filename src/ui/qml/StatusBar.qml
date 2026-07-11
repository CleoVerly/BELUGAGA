import Belugaga.UI
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// StatusBar.qml — Bottom Status Bar
// Belugaga Video Editor
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
import QtQuick

import QtQuick.Layouts


Rectangle {
    id: statusBar
    height: BelugagaTheme.statusBarHeight
    color: BelugagaTheme.bgTertiary

    // Top border
    Rectangle {
        width: parent.width; height: 1
        color: BelugagaTheme.borderSubtle
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: BelugagaTheme.spaceMd
        anchors.rightMargin: BelugagaTheme.spaceMd
        anchors.topMargin: 1
        spacing: 0

        // ── Status indicator ──────────────────────────────
        Row {
            spacing: BelugagaTheme.spaceXs
            Layout.alignment: Qt.AlignVCenter

            Rectangle {
                width: 6; height: 6; radius: 3
                color: videoPlayer.source ? BelugagaTheme.success : BelugagaTheme.textTertiary
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                text: videoPlayer.source ? "Ready" : "No Project"
                font.family: BelugagaTheme.fontFamily
                font.pixelSize: BelugagaTheme.fontSizeXs
                color: BelugagaTheme.textSecondary
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        // ── Separator ──
        Rectangle {
            Layout.preferredWidth: 1
            Layout.preferredHeight: 14
            Layout.leftMargin: BelugagaTheme.spaceMd
            Layout.rightMargin: BelugagaTheme.spaceMd
            color: BelugagaTheme.borderSubtle
            Layout.alignment: Qt.AlignVCenter
        }

        // ── Video info ──
        Text {
            visible: videoPlayer.videoWidth > 0
            text: videoPlayer.videoWidth + "×" + videoPlayer.videoHeight
            font.family: BelugagaTheme.fontFamily
            font.pixelSize: BelugagaTheme.fontSizeXs
            color: BelugagaTheme.textTertiary
            Layout.alignment: Qt.AlignVCenter
        }

        Rectangle {
            visible: videoPlayer.videoWidth > 0
            Layout.preferredWidth: 1
            Layout.preferredHeight: 14
            Layout.leftMargin: BelugagaTheme.spaceMd
            Layout.rightMargin: BelugagaTheme.spaceMd
            color: BelugagaTheme.borderSubtle
            Layout.alignment: Qt.AlignVCenter
        }

        Text {
            visible: videoPlayer.fps > 0
            text: videoPlayer.fps.toFixed(2) + " fps"
            font.family: BelugagaTheme.fontFamily
            font.pixelSize: BelugagaTheme.fontSizeXs
            color: BelugagaTheme.textTertiary
            Layout.alignment: Qt.AlignVCenter
        }

        // ── Spacer ──
        Item { Layout.fillWidth: true }

        // ── Engine info ──
        Text {
            text: "MLT Engine"
            font.family: BelugagaTheme.fontFamily
            font.pixelSize: BelugagaTheme.fontSizeXs
            color: BelugagaTheme.textTertiary
            Layout.alignment: Qt.AlignVCenter
        }

        Rectangle {
            Layout.preferredWidth: 1
            Layout.preferredHeight: 14
            Layout.leftMargin: BelugagaTheme.spaceMd
            Layout.rightMargin: BelugagaTheme.spaceMd
            color: BelugagaTheme.borderSubtle
            Layout.alignment: Qt.AlignVCenter
        }

        // ── Brand ──
        Text {
            text: "Belugaga v0.1.0"
            font.family: BelugagaTheme.fontFamily
            font.pixelSize: BelugagaTheme.fontSizeXs
            font.weight: Font.DemiBold
            color: BelugagaTheme.accentPrimary
            opacity: 0.7
            Layout.alignment: Qt.AlignVCenter
        }
    }
}
