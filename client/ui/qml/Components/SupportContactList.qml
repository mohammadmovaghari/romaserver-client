import QtQuick
import QtQuick.Layouts

import Style 1.0

import "../Controls2"
import "../Controls2/TextTypes"
import "../Config"
import "PanelFormat.js" as PanelFormat

ColumnLayout {
    id: root

    readonly property var support: PanelController.support
    readonly property string telegramUrl: root.support.telegram || ""
    readonly property string telegramHandle: PanelFormat.telegramHandle(root.telegramUrl)
    readonly property bool hasContacts: root.telegramUrl !== "" || !!root.support.email || !!root.support.website

    spacing: 0

    function copy(text) {
        GC.copyToClipBoard(text)
        PageController.showNotificationMessage(qsTr("Copied"))
    }

    ListItemType {
        Layout.fillWidth: true
        visible: root.telegramUrl !== ""
        text: root.telegramHandle !== "" ? root.telegramHandle : root.telegramUrl
        subtitle: qsTr("Telegram")
        icon.source: "qrc:/images/controls/telegram.svg"
        trailingIconSource: "qrc:/images/controls/external-link.svg"
        onClicked: Qt.openUrlExternally(root.telegramUrl)

        IconButtonType {
            icon.source: "qrc:/images/controls/copy.svg"
            Accessible.name: qsTr("Copy")
            onClicked: root.copy(root.telegramHandle !== "" ? root.telegramHandle : root.telegramUrl)
        }
    }

    ListItemType {
        Layout.fillWidth: true
        visible: !!root.support.email
        text: root.support.email || ""
        subtitle: qsTr("Email")
        icon.source: "qrc:/images/controls/mail.svg"
        trailingIconSource: "qrc:/images/controls/external-link.svg"
        onClicked: Qt.openUrlExternally("mailto:" + root.support.email)

        IconButtonType {
            icon.source: "qrc:/images/controls/copy.svg"
            Accessible.name: qsTr("Copy")
            onClicked: root.copy(root.support.email)
        }
    }

    ListItemType {
        Layout.fillWidth: true
        visible: !!root.support.website
        showSeparator: false
        text: root.support.website || ""
        subtitle: qsTr("Website")
        icon.source: "qrc:/images/controls/globe-2.svg"
        trailingIconSource: "qrc:/images/controls/external-link.svg"
        onClicked: Qt.openUrlExternally(root.support.website)
    }
}
