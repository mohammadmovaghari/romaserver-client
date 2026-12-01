pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Style 1.0

import "../Controls2"
import "../Controls2/TextTypes"
import "../Config"
import "PanelFormat.js" as PanelFormat

SheetType {
    id: root

    property string headerText
    property string descriptionText
    property var devices: []
    property string actionText

    signal deviceChosen(string deviceId)

    expandedHeight: Math.min(windowHeight * 0.8, content.implicitHeight + 8 + PageController.safeAreaBottomMargin)

    FlickableType {
        anchors.top: parent.top
        contentHeight: content.implicitHeight

        ColumnLayout {
            id: content

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: 0

            SectionHeaderType {
                Layout.fillWidth: true
                Layout.topMargin: 16
                Layout.bottomMargin: 12
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                headerText: root.headerText
                descriptionText: root.descriptionText
            }

            Repeater {
                model: root.devices

                delegate: ListItemType {
                    required property var modelData

                    Layout.fillWidth: true
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                    interactive: root.actionText !== ""
                    text: modelData.name || modelData.device_name || ""
                    subtitle: modelData.server_name || modelData.app_version || ""
                    icon.source: PanelFormat.platformIcon(modelData.platform)
                    trailingIconSource: root.actionText !== "" ? "qrc:/images/controls/log-out.svg" : ""
                    onClicked: root.deviceChosen(modelData.id || modelData.device_id)
                }
            }

            ButtonType {
                Layout.fillWidth: true
                Layout.topMargin: 16
                Layout.bottomMargin: 8
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                variant: ButtonType.Secondary
                text: qsTr("Close")
                onClicked: root.close()
            }
        }
    }
}
