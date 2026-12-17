pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Style 1.0

import "./"
import "../Controls2"
import "../Controls2/TextTypes"
import "../Config"
import "../Components/PanelFormat.js" as PanelFormat

PageType {
    id: root

    property var devices: []
    property string selectedDeviceId

    isTabBarHidden: true

    Connections {
        target: PanelController

        function onLoginFailed(message, code) {
            PageController.closePage()
        }
    }

    FlickableType {
        anchors.top: parent.top
        anchors.bottom: actions.top
        contentHeight: content.implicitHeight

        ColumnLayout {
            id: content

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: 0

            NavigationBarType {
                Layout.fillWidth: true
                title: qsTr("Device limit")
                onBackClicked: root.cancel()
            }

            NotificationType {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                variant: NotificationType.Warning
                text: qsTr("At most %1 devices are allowed. Sign out one to sign in on this device.").arg(root.devices.length)
            }

            Repeater {
                model: root.devices

                delegate: RadioItemType {
                    required property var modelData

                    Layout.fillWidth: true
                    Layout.topMargin: 4
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                    text: modelData.name
                    subtitle: modelData.is_online ? qsTr("%1 · Online").arg(PanelFormat.platformName(modelData.platform))
                                                  : qsTr("%1 · Last active: %2").arg(PanelFormat.platformName(modelData.platform))
                                                                                .arg(new Date(modelData.last_seen_at).toLocaleDateString(Qt.locale()))
                    subtitleColor: modelData.is_online ? AmneziaStyle.color.statusSuccess : AmneziaStyle.color.textTertiary
                    checked: root.selectedDeviceId === modelData.id
                    onClicked: root.selectedDeviceId = modelData.id
                }
            }

            Item {
                Layout.preferredHeight: 24
            }
        }
    }

    ColumnLayout {
        id: actions

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        anchors.bottomMargin: 16 + PageController.safeAreaBottomMargin
        spacing: 8

        ButtonType {
            Layout.fillWidth: true
            enabled: root.selectedDeviceId !== "" && !PanelController.isBusy
            loading: PanelController.isBusy
            text: qsTr("Sign out selected device and sign in")
            onClicked: PanelController.loginReplacingDevice(root.selectedDeviceId)
        }

        ButtonType {
            Layout.fillWidth: true
            variant: ButtonType.Text
            text: qsTr("Cancel")
            onClicked: root.cancel()
        }
    }

    function cancel() {
        PanelController.cancelDeviceReplacement()
        PageController.closePage()
    }
}
