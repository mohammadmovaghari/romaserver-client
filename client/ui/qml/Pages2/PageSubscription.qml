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

    readonly property var account: PanelController.account
    readonly property var limits: root.account.limits || ({})
    readonly property var usage: root.account.usage || ({})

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
                title: qsTr("My subscription")

                IconButtonType {
                    icon.source: "qrc:/images/controls/refresh-cw.svg"
                    enabled: !PanelController.isBusy
                    Accessible.name: qsTr("Refresh")
                    onClicked: PanelController.refresh()
                }
            }

            SubscriptionSummaryCard {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                account: root.account
            }

            ListItemType {
                Layout.fillWidth: true
                Layout.topMargin: 12
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                interactive: false
                text: qsTr("Username")
                subtitle: root.account.username || PanelController.username
                icon.source: "qrc:/images/controls/user.svg"
            }

            ListItemType {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                interactive: false
                text: qsTr("Expires on")
                subtitle: root.account.expires_at ? new Date(root.account.expires_at).toLocaleDateString(Qt.locale(), Locale.LongFormat)
                                                  : qsTr("No expiry date")
                icon.source: "qrc:/images/controls/history.svg"
            }

            ListItemType {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                text: qsTr("Devices")
                subtitle: qsTr("%1 of %2 signed in").arg(root.usage.logged_in_devices || 0).arg(root.limits.max_devices || 0)
                icon.source: "qrc:/images/controls/smartphone.svg"
                trailingIconSource: "qrc:/images/controls/chevron-right.svg"
                onClicked: PageController.goToPage(PageEnum.PageDevices)
            }

            ListItemType {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                interactive: false
                showSeparator: false
                text: qsTr("Simultaneous connections")
                subtitle: qsTr("%1 of %2 connected now").arg(root.usage.online_devices || 0).arg(root.limits.max_concurrent || 0)
                icon.source: "qrc:/images/controls/activity.svg"
            }

            Item {
                Layout.preferredHeight: 24
            }
        }
    }
}
