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

    readonly property var account: PanelController.account
    readonly property var limits: root.account.limits || ({})
    readonly property var usage: root.account.usage || ({})
    readonly property var traffic: root.account.traffic || ({})
    readonly property bool isUnlimitedTraffic: !root.traffic.limit_bytes
    readonly property int daysLeft: PanelFormat.daysLeft(root.account.expires_at)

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
                title: qsTr("My account")

                IconButtonType {
                    icon.source: "qrc:/images/controls/refresh-cw.svg"
                    enabled: !PanelController.isBusy
                    Accessible.name: qsTr("Refresh")
                    onClicked: PanelController.refresh()
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                implicitHeight: card.implicitHeight + 36
                radius: 24
                color: AmneziaStyle.color.bgSurface
                border.width: 1
                border.color: AmneziaStyle.color.borderFaint

                ColumnLayout {
                    id: card

                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 14

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            H3TextType {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                maximumLineCount: 1
                                text: root.account.plan_name || root.account.username || ""
                            }

                            CaptionTextType {
                                color: AmneziaStyle.color.textTertiary
                                font.family: "Fira Code"
                                text: root.account.username || PanelController.username
                            }
                        }

                        StatusBadgeType {
                            dot: true
                            variant: root.account.status === "active" ? StatusBadgeType.Success : StatusBadgeType.Destructive
                            text: {
                                switch (root.account.status) {
                                case "active": return qsTr("Active")
                                case "expired": return qsTr("Expired")
                                case "traffic_exhausted": return qsTr("Out of traffic")
                                case "disabled": return qsTr("Disabled")
                                default: return ""
                                }
                            }
                            visible: text !== ""
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 16

                        UsageDonut {
                            Layout.preferredWidth: 128
                            Layout.preferredHeight: 128
                            fraction: root.isUnlimitedTraffic ? 1 : PanelFormat.usageFraction(root.traffic)
                            progressColor: root.isUnlimitedTraffic ? AmneziaStyle.color.statusSuccess : AmneziaStyle.color.accentDefault
                            valueText: root.isUnlimitedTraffic ? "∞" : PanelFormat.gigabytes(Math.max(0, root.traffic.limit_bytes - root.traffic.used_bytes), Qt.locale())
                            captionText: root.isUnlimitedTraffic ? qsTr("Unlimited") : qsTr("left")
                        }

                        GridLayout {
                            Layout.fillWidth: true
                            columns: 2
                            columnSpacing: 12
                            rowSpacing: 6

                            SmallTextType { color: AmneziaStyle.color.textTertiary; text: qsTr("Used") }
                            SmallTextType { font.family: "Fira Code"; text: PanelFormat.gigabytes(root.traffic.used_bytes, Qt.locale()) }

                            SmallTextType { color: AmneziaStyle.color.textTertiary; text: qsTr("Total") }
                            SmallTextType {
                                font.family: "Fira Code"
                                text: root.isUnlimitedTraffic ? qsTr("Unlimited") : PanelFormat.gigabytes(root.traffic.limit_bytes, Qt.locale())
                            }

                            SmallTextType { color: AmneziaStyle.color.textTertiary; text: qsTr("Expires") }
                            SmallTextType {
                                font.family: "Fira Code"
                                text: root.daysLeft < 0 ? qsTr("No expiry date") : qsTr("%n day(s) left", "", root.daysLeft)
                            }
                        }
                    }
                }
            }

            ButtonType {
                Layout.fillWidth: true
                Layout.topMargin: 12
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                text: qsTr("Renew subscription")
                onClicked: PageController.goToPage(PageEnum.PageRenewal)
            }

            ListItemType {
                Layout.fillWidth: true
                Layout.topMargin: 8
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                text: qsTr("Signed-in devices")
                subtitle: qsTr("Manage and sign out")
                icon.source: "qrc:/images/controls/smartphone.svg"
                trailingIconSource: "qrc:/images/controls/chevron-right.svg"
                onClicked: PageController.goToPage(PageEnum.PageDevices)

                CaptionTextType {
                    font.family: "Fira Code"
                    text: qsTr("%1 of %2").arg(root.usage.logged_in_devices || 0).arg(root.limits.max_devices || 0)
                }
            }

            ListItemType {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                interactive: false
                text: qsTr("Simultaneous connections")
                subtitle: qsTr("Devices connected right now")
                icon.source: "qrc:/images/controls/activity.svg"

                CaptionTextType {
                    font.family: "Fira Code"
                    text: qsTr("%1 of %2").arg(root.usage.online_devices || 0).arg(root.limits.max_concurrent || 0)
                }
            }

            ListItemType {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                showSeparator: false
                text: qsTr("Support")
                subtitle: PanelFormat.telegramHandle(PanelController.support.telegram || "")
                icon.source: "qrc:/images/controls/headphones.svg"
                trailingIconSource: "qrc:/images/controls/chevron-right.svg"
                onClicked: PageController.goToPage(PageEnum.PageSupport)
            }

            Item {
                Layout.preferredHeight: 24
            }
        }
    }
}
