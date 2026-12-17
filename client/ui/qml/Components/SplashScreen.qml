import QtQuick
import QtQuick.Layouts

import Style 1.0

import "../Controls2/TextTypes"

Rectangle {
    id: root

    readonly property var protocols: ["WireGuard", "AmneziaWG", "OpenVPN", "VLESS", "VMess", "Trojan", "Shadowsocks"]

    color: AmneziaStyle.color.bgBase

    opacity: 1
    visible: opacity > 0

    Timer {
        interval: 2600
        running: true
        onTriggered: root.opacity = 0
    }

    Behavior on opacity {
        NumberAnimation { duration: 350 }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.opacity = 0
    }

    ColumnLayout {
        anchors.centerIn: parent
        width: Math.min(parent.width - 48, 360)
        spacing: 0

        RomaLogo {
            Layout.alignment: Qt.AlignHCenter
            size: 120
        }

        H1TextType {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 20
            text: "ROMASERVER"
        }

        BodyTextType {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 8
            color: AmneziaStyle.color.textTertiary
            text: qsTr("Supports all protocols")
        }

        Flow {
            Layout.fillWidth: true
            Layout.topMargin: 24
            spacing: 8

            Repeater {
                model: root.protocols

                Rectangle {
                    required property string modelData

                    implicitWidth: label.implicitWidth + 24
                    implicitHeight: 32
                    radius: 16
                    color: AmneziaStyle.color.bgSurface
                    border.width: 1
                    border.color: AmneziaStyle.color.borderFaint

                    SmallTextType {
                        id: label

                        anchors.centerIn: parent
                        text: parent.modelData
                    }
                }
            }
        }
    }
}
