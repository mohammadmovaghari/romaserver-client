import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl
import QtQuick.Layouts

import Style 1.0

import "../Controls2"
import "../Controls2/TextTypes"

Item {
    id: root

    property string iconSource
    property color iconColor: AmneziaStyle.color.accentLight
    property string title
    property string description
    property string primaryText
    property string secondaryText
    property string tertiaryText

    signal primaryClicked()
    signal secondaryClicked()
    signal tertiaryClicked()

    ColumnLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: 24
        anchors.rightMargin: 24
        spacing: 0

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 72
            implicitHeight: 72
            radius: 22
            color: AmneziaStyle.color.bgSurfaceAlt

            IconImage {
                anchors.centerIn: parent
                width: 32
                height: 32
                source: root.iconSource
                sourceSize: Qt.size(32, 32)
                color: root.iconColor
            }
        }

        H2TextType {
            Layout.fillWidth: true
            Layout.topMargin: 20
            horizontalAlignment: Text.AlignHCenter
            text: root.title
        }

        BodyTextType {
            Layout.fillWidth: true
            Layout.topMargin: 8
            horizontalAlignment: Text.AlignHCenter
            color: AmneziaStyle.color.textTertiary
            text: root.description
            visible: text !== ""
        }

        ButtonType {
            Layout.fillWidth: true
            Layout.topMargin: 28
            visible: root.primaryText !== ""
            text: root.primaryText
            onClicked: root.primaryClicked()
        }

        ButtonType {
            Layout.fillWidth: true
            Layout.topMargin: 12
            visible: root.secondaryText !== ""
            variant: ButtonType.Secondary
            text: root.secondaryText
            onClicked: root.secondaryClicked()
        }

        ButtonType {
            Layout.fillWidth: true
            Layout.topMargin: 4
            visible: root.tertiaryText !== ""
            variant: ButtonType.Text
            text: root.tertiaryText
            onClicked: root.tertiaryClicked()
        }
    }
}
