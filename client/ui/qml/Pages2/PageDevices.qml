pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import PageEnum 1.0
import Style 1.0

import "./"
import "../Controls2"
import "../Controls2/TextTypes"
import "../Config"
import "../Components"
import "../Components/PanelFormat.js" as PanelFormat

PageType {
    id: root

    Component.onCompleted: PanelController.refreshDevices()

    FlickableType {
        anchors.top: parent.top
        contentHeight: content.implicitHeight

        ColumnLayout {
            id: content

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: 0

            NavigationBarType {
                Layout.fillWidth: true
                title: qsTr("Devices")
            }

            Repeater {
                model: PanelController.devices

                delegate: ListItemType {
                    required property var modelData

                    Layout.fillWidth: true
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                    text: modelData.name
                    subtitle: modelData.is_current ? qsTr("This device")
                                                   : (modelData.is_online ? qsTr("Connected now") : qsTr("Signed in"))
                    subtitleColor: modelData.is_online ? AmneziaStyle.color.statusSuccess : AmneziaStyle.color.textTertiary
                    icon.source: PanelFormat.platformIcon(modelData.platform)
                    trailingIconSource: modelData.is_current ? "" : "qrc:/images/controls/log-out.svg"
                    interactive: !modelData.is_current
                    onClicked: root.confirmSignOut(modelData)
                }
            }

            EmptyStateType {
                Layout.fillWidth: true
                Layout.topMargin: 24
                visible: PanelController.devices.length === 0 && !PanelController.isBusy
                title: qsTr("No devices")
            }

            Item {
                Layout.preferredHeight: 24
            }
        }
    }

    function confirmSignOut(device) {
        Dialogs.askQuestion(qsTr("Sign out %1?").arg(device.name),
                            qsTr("The device loses access until it signs in again."),
                            qsTr("Sign out"), qsTr("Cancel"),
                            function() { PanelController.removeDevice(device.id) }, function() {})
    }
}
