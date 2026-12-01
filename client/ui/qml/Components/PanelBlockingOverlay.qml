import QtQuick
import QtQuick.Controls

import Style 1.0

Rectangle {
    id: root

    property string dismissedState

    readonly property string currentState: PanelController.blockingState
    readonly property string supportUrl: PanelController.support.telegram || PanelController.support.website || ""

    signal accountRequested()

    visible: currentState !== "" && currentState !== dismissedState
    color: AmneziaStyle.color.bgBase

    onCurrentStateChanged: {
        if (currentState !== dismissedState) {
            dismissedState = ""
        }
    }

    MouseArea {
        anchors.fill: parent
    }

    PanelStateView {
        anchors.fill: parent
        anchors.topMargin: PageController.safeAreaTopMargin
        anchors.bottomMargin: PageController.safeAreaBottomMargin

        iconSource: {
            switch (root.currentState) {
            case "update_required": return "qrc:/images/controls/download.svg"
            case "maintenance": return "qrc:/images/controls/settings-2.svg"
            case "subscription_expired": return "qrc:/images/controls/history.svg"
            case "traffic_exhausted": return "qrc:/images/controls/gauge.svg"
            case "account_disabled": return "qrc:/images/controls/lock.svg"
            default: return "qrc:/images/controls/server.svg"
            }
        }
        iconColor: root.currentState === "account_disabled" ? AmneziaStyle.color.statusDestructive
                   : root.currentState === "subscription_expired" || root.currentState === "traffic_exhausted" ? AmneziaStyle.color.statusWarning
                   : AmneziaStyle.color.accentLight

        title: {
            switch (root.currentState) {
            case "update_required": return qsTr("Update the app")
            case "maintenance": return qsTr("Under maintenance")
            case "subscription_expired": return qsTr("Your subscription has ended")
            case "traffic_exhausted": return qsTr("Your traffic is used up")
            case "account_disabled": return qsTr("Account disabled")
            default: return qsTr("No servers available")
            }
        }

        description: {
            switch (root.currentState) {
            case "update_required": return qsTr("This version is no longer supported.")
            case "maintenance": return PanelController.maintenanceMessage
            case "subscription_expired": return qsTr("Renew your subscription to continue.")
            case "traffic_exhausted": return qsTr("The connection was closed. Contact support for more traffic.")
            case "account_disabled": return qsTr("Access for this account has been closed.")
            default: return PanelController.serversError !== "" ? PanelController.serversError : qsTr("Refresh the list or contact support.")
            }
        }

        primaryText: {
            switch (root.currentState) {
            case "update_required": return PanelController.updateUrl !== "" ? qsTr("Get the new version") : ""
            case "maintenance": return qsTr("Try again")
            case "no_servers": return qsTr("Try again")
            default: return root.supportUrl !== "" ? qsTr("Contact support") : ""
            }
        }

        secondaryText: {
            switch (root.currentState) {
            case "subscription_expired":
            case "traffic_exhausted": return qsTr("View account")
            case "account_disabled": return qsTr("Sign out")
            case "no_servers": return root.supportUrl !== "" ? qsTr("Contact support") : ""
            default: return ""
            }
        }

        onPrimaryClicked: {
            switch (root.currentState) {
            case "update_required": Qt.openUrlExternally(PanelController.updateUrl); break
            case "maintenance":
            case "no_servers": PanelController.refresh(); break
            default: Qt.openUrlExternally(root.supportUrl)
            }
        }

        onSecondaryClicked: {
            switch (root.currentState) {
            case "subscription_expired":
            case "traffic_exhausted":
                root.dismissedState = root.currentState
                root.accountRequested()
                break
            case "account_disabled": PanelController.logout(); break
            default: Qt.openUrlExternally(root.supportUrl)
            }
        }
    }
}
