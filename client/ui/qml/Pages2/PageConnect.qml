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

    readonly property bool isConnecting: ConnectionController.isConnectionInProgress && !ConnectionController.isConnected

    property bool hasConnectionFailed: false
    property real nowMs: Date.now()

    readonly property bool isConnected: ConnectionController.isConnected
    readonly property int handshakeAge: PanelFormat.handshakeAgeSeconds(ConnectionStats.lastHandshakeEpochSec, root.nowMs)

    Timer {
        interval: 1000
        repeat: true
        running: root.isConnected
        triggeredOnStart: true
        onTriggered: root.nowMs = Date.now()
    }

    onIsConnectingChanged: {
        if (root.isConnecting) {
            root.hasConnectionFailed = false
        }
    }

    signal serversRequested()
    signal subscriptionRequested()

    Connections {
        target: ConnectionController

        function onConnectionErrorOccurred(errorCode) {
            root.hasConnectionFailed = true
        }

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

            NotificationType {
                Layout.fillWidth: true
                Layout.topMargin: 16
                visible: root.hasConnectionFailed && !root.isConnecting
                variant: NotificationType.Error
                text: ConnectionController.connectionErrorDetails !== ""
                      ? qsTr("Could not connect. Try another service.") + "\n" + ConnectionController.connectionErrorDetails
                      : qsTr("Could not connect. Try another service.")
            }

            StatusBadgeType {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 24
                dot: true
                variant: ConnectionController.isConnected ? StatusBadgeType.Success
                         : root.isConnecting ? StatusBadgeType.Warning : StatusBadgeType.Neutral
                text: ConnectionController.isConnected ? qsTr("Connected · protected")
                      : root.isConnecting ? qsTr("Connecting…") : qsTr("Not connected")
            }

            CaptionTextType {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 8
                visible: root.isConnecting
                color: AmneziaStyle.color.textTertiary
                text: qsTr("Getting permission from the panel")
            }

            H1TextType {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 4
                visible: root.isConnected && ConnectionStats.connectedSinceMs > 0
                font.family: "Fira Code"
                text: PanelFormat.formatDuration(root.nowMs - ConnectionStats.connectedSinceMs)
            }

            ConnectButton {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 28
                Layout.bottomMargin: 28
                enabled: root.selection !== null
            }

            ButtonType {
                Layout.fillWidth: true
                Layout.bottomMargin: 16
                visible: root.isConnecting
                variant: ButtonType.Secondary
                text: qsTr("Cancel")
                onClicked: ConnectionController.closeConnection()
            }

            ListItemType {
                Layout.fillWidth: true
                visible: root.isConnected
                interactive: false
                text: qsTr("Your IP")
                icon.source: "qrc:/images/controls/globe-2.svg"

                CaptionTextType {
                    font.family: "Fira Code"
                    color: ConnectionStats.ipState === "ready" ? AmneziaStyle.color.textPrimary : AmneziaStyle.color.textTertiary
                    text: ConnectionStats.ipState === "ready" ? ConnectionStats.publicIp
                          : ConnectionStats.ipState === "loading" ? qsTr("Loading…") : qsTr("Unknown")
                }
            }

            ListItemType {
                Layout.fillWidth: true
                visible: root.isConnected && ConnectionStats.isHandshakeSupported
                interactive: false
                text: qsTr("Last handshake")
                icon.source: "qrc:/images/controls/activity.svg"

                CaptionTextType {
                    readonly property bool isStale: root.handshakeAge < 0 || root.handshakeAge > 180

                    color: isStale ? AmneziaStyle.color.statusDestructive : AmneziaStyle.color.statusSuccess
                    text: root.handshakeAge < 0 ? qsTr("Never")
                          : root.handshakeAge < 60 ? qsTr("%n second(s) ago", "", root.handshakeAge)
                          : root.handshakeAge < 3600 ? qsTr("%n minute(s) ago", "", Math.floor(root.handshakeAge / 60))
                          : qsTr("%n hour(s) ago", "", Math.floor(root.handshakeAge / 3600))
                }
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

            NotificationType {
                Layout.fillWidth: true
                Layout.topMargin: 8
                visible: root.selection === null && !PanelController.isBusy
                variant: PanelController.serversError !== "" ? NotificationType.Error : NotificationType.Info
                text: PanelController.serversError !== "" ? PanelController.serversError
                                                           : qsTr("No servers are available on your subscription yet")
            }

            CaptionTextType {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 8
                visible: root.selection === null && PanelController.isBusy
                color: AmneziaStyle.color.textTertiary
                text: qsTr("Loading your servers…")
            }

            ButtonType {
                Layout.fillWidth: true
                Layout.topMargin: 12
                visible: root.selection === null && !PanelController.isBusy
                variant: ButtonType.Secondary
                text: qsTr("Try again")
                onClicked: PanelController.refresh()
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 12
                visible: root.isConnected
                spacing: 12

                TrafficStatCard {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    iconSource: "qrc:/images/controls/arrow-down-to-line.svg"
                    caption: qsTr("Download")
                    valueText: PanelFormat.formatRate(ConnectionStats.downloadSpeed).value
                    unitText: PanelFormat.formatRate(ConnectionStats.downloadSpeed).unit
                    detailText: qsTr("Total: %1").arg(PanelFormat.formatBytes(ConnectionStats.sessionDownloaded))
                }

                TrafficStatCard {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    iconSource: "qrc:/images/controls/arrow-up-from-line.svg"
                    caption: qsTr("Upload")
                    valueText: PanelFormat.formatRate(ConnectionStats.uploadSpeed).value
                    unitText: PanelFormat.formatRate(ConnectionStats.uploadSpeed).unit
                    detailText: qsTr("Total: %1").arg(PanelFormat.formatBytes(ConnectionStats.sessionUploaded))
                }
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
