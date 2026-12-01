import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl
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

    readonly property var selection: PanelFormat.findService(PanelController.servers, PanelController.selectedServiceId)

    signal serversRequested()
    signal subscriptionRequested()

    Connections {
        target: ConnectionController

        function onPanelConnectionRefused(message, activeSessions) {
            if (activeSessions.length > 0) {
                activeSessionsSheet.descriptionText = message
                activeSessionsSheet.devices = activeSessions
                activeSessionsSheet.open()
            } else {
                PageController.showErrorMessage(message)
            }
        }
    }

    FlickableType {
        anchors.top: parent.top
        contentHeight: content.implicitHeight

        ColumnLayout {
            id: content

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            spacing: 0

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: PageController.safeAreaTopMargin + 12
                spacing: 10

                Rectangle {
                    implicitWidth: 34
                    implicitHeight: 34
                    radius: 10
                    color: AmneziaStyle.color.accentDefault

                    IconImage {
                        anchors.centerIn: parent
                        width: 20
                        height: 20
                        source: "qrc:/images/controls/shield.svg"
                        color: AmneziaStyle.color.iconInverted
                    }
                }

                H3TextType {
                    Layout.fillWidth: true
                    text: "RomaServer"
                }
            }

            NotificationType {
                Layout.fillWidth: true
                Layout.topMargin: 16
                visible: PanelController.isOffline
                variant: NotificationType.Warning
                text: qsTr("The panel is unreachable. Saved configurations are used.")
            }

            NotificationType {
                Layout.fillWidth: true
                Layout.topMargin: 16
                visible: PanelController.isUpdateAvailable
                text: qsTr("Version %1 is available. %2").arg(PanelController.latestVersion).arg(PanelController.releaseNotes)

                TapHandler {
                    enabled: PanelController.updateUrl !== ""
                    onTapped: Qt.openUrlExternally(PanelController.updateUrl)
                }
            }

            StatusBadgeType {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 24
                dot: true
                variant: ConnectionController.isConnected ? StatusBadgeType.Success : StatusBadgeType.Neutral
                text: ConnectionController.isConnected ? qsTr("Connected · protected") : qsTr("Not connected")
            }

            ConnectButton {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 28
                Layout.bottomMargin: 28
                enabled: root.selection !== null
            }

            ListItemType {
                Layout.fillWidth: true
                visible: root.selection !== null
                showSeparator: false
                text: root.selection ? root.selection.server.name : ""
                subtitle: root.selection ? root.selection.service.title : ""
                flagCode: root.selection ? PanelFormat.flagCode(root.selection.server.country_code) : ""
                trailingIconSource: "qrc:/images/controls/chevron-right.svg"
                onClicked: root.serversRequested()
            }

            EmptyStateType {
                Layout.fillWidth: true
                visible: root.selection === null
                title: PanelController.isBusy ? qsTr("Loading your servers…") : qsTr("No servers are available on your subscription yet")
            }

            SubscriptionSummaryCard {
                Layout.fillWidth: true
                Layout.topMargin: 16
                visible: PanelController.account.status !== undefined
                account: PanelController.account
                onClicked: root.subscriptionRequested()
            }

            Item {
                Layout.preferredHeight: 24
            }
        }
    }

    PanelDeviceListSheet {
        id: activeSessionsSheet

        headerText: qsTr("Connection limit reached")
    }
}
