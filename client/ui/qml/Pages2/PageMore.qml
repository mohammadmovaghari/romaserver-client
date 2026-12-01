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

PageType {
    id: root

    readonly property var support: PanelController.support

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
                title: qsTr("Settings")
            }

            ListItemType {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                interactive: false
                text: PanelController.username
                subtitle: qsTr("Signed in")
                icon.source: "qrc:/images/controls/user.svg"
            }

            SectionHeaderType {
                Layout.fillWidth: true
                Layout.topMargin: 16
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                level: SectionHeaderType.Section
                headerText: qsTr("Settings")
            }

            ListItemType {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                text: qsTr("Connection")
                subtitle: qsTr("Kill Switch, split tunneling, DNS")
                icon.source: "qrc:/images/controls/lock.svg"
                trailingIconSource: "qrc:/images/controls/chevron-right.svg"
                onClicked: PageController.goToPage(PageEnum.PageSettingsConnection)
            }

            ListItemType {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                text: qsTr("Application")
                subtitle: qsTr("Auto connect, notifications, logs")
                icon.source: "qrc:/images/controls/sliders.svg"
                trailingIconSource: "qrc:/images/controls/chevron-right.svg"
                onClicked: PageController.goToPage(PageEnum.PageSettingsApplication)
            }

            SectionHeaderType {
                Layout.fillWidth: true
                Layout.topMargin: 16
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                level: SectionHeaderType.Section
                visible: telegramItem.visible || emailItem.visible || websiteItem.visible || termsItem.visible || privacyItem.visible
                headerText: qsTr("Support")
            }

            ListItemType {
                id: telegramItem

                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                visible: !!root.support.telegram
                text: qsTr("Telegram support")
                icon.source: "qrc:/images/controls/telegram.svg"
                trailingIconSource: "qrc:/images/controls/external-link.svg"
                onClicked: Qt.openUrlExternally(root.support.telegram)
            }

            ListItemType {
                id: emailItem

                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                visible: !!root.support.email
                text: qsTr("Email support")
                subtitle: root.support.email || ""
                icon.source: "qrc:/images/controls/mail.svg"
                trailingIconSource: "qrc:/images/controls/external-link.svg"
                onClicked: Qt.openUrlExternally("mailto:" + root.support.email)
            }

            ListItemType {
                id: websiteItem

                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                visible: !!root.support.website
                text: qsTr("Website")
                icon.source: "qrc:/images/controls/globe-2.svg"
                trailingIconSource: "qrc:/images/controls/external-link.svg"
                onClicked: Qt.openUrlExternally(root.support.website)
            }

            ListItemType {
                id: termsItem

                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                visible: PanelController.termsUrl !== ""
                text: qsTr("Terms of use")
                icon.source: "qrc:/images/controls/file-check-2.svg"
                trailingIconSource: "qrc:/images/controls/external-link.svg"
                onClicked: Qt.openUrlExternally(PanelController.termsUrl)
            }

            ListItemType {
                id: privacyItem

                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                visible: PanelController.privacyUrl !== ""
                text: qsTr("Privacy policy")
                icon.source: "qrc:/images/controls/shield.svg"
                trailingIconSource: "qrc:/images/controls/external-link.svg"
                onClicked: Qt.openUrlExternally(PanelController.privacyUrl)
            }

            ListItemType {
                Layout.fillWidth: true
                Layout.topMargin: 16
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                showSeparator: false
                destructive: true
                text: qsTr("Sign out")
                icon.source: "qrc:/images/controls/log-out.svg"
                onClicked: Dialogs.askQuestion(qsTr("Sign out of your account?"),
                                               qsTr("You will be disconnected and this device will lose access until you sign in again."),
                                               qsTr("Sign out"), qsTr("Cancel"),
                                               function() {
                                                   if (ConnectionController.isConnected || ConnectionController.isConnectionInProgress) {
                                                       ConnectionController.closeConnection()
                                                   }
                                                   PanelController.logout()
                                               }, function() {})
            }

            CaptionTextType {
                Layout.fillWidth: true
                Layout.topMargin: 16
                Layout.bottomMargin: 24
                horizontalAlignment: Text.AlignHCenter
                color: AmneziaStyle.color.textQuaternary
                text: qsTr("Version %1").arg(SettingsController.getAppVersion())
            }
        }
    }
}
