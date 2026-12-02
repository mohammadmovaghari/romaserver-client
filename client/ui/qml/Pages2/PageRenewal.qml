pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts

import Style 1.0

import "./"
import "../Controls2"
import "../Controls2/TextTypes"
import "../Config"
import "../Components"
import "../Components/PanelFormat.js" as PanelFormat

PageType {
    id: root

    readonly property var renewal: PanelController.renewal
    readonly property var plans: root.renewal.plans || []
    readonly property var bankCards: root.renewal.bank_cards || []
    readonly property var lastRequest: root.renewal.last_request || null
    readonly property bool isPending: root.lastRequest !== null && root.lastRequest.status === "pending"
    readonly property real walletBalance: root.renewal.wallet_balance || 0

    property string selectedPlanId
    property bool useWallet: false
    property url receiptUrl

    readonly property var selectedPlan: {
        for (let i = 0; i < root.plans.length; ++i) {
            if (root.plans[i].id === root.selectedPlanId) {
                return root.plans[i]
            }
        }
        return null
    }
    readonly property real price: root.selectedPlan ? root.selectedPlan.price : 0
    readonly property real walletShare: root.useWallet ? Math.min(root.walletBalance, root.price) : 0
    readonly property real amountDue: root.price - root.walletShare
    readonly property bool needsReceipt: root.selectedPlan !== null && root.amountDue > 0
    readonly property bool canSubmit: root.selectedPlan !== null && !root.isPending && !PanelController.isRenewalSubmitting
                                      && (!root.needsReceipt || root.receiptUrl.toString() !== "")

    onPlansChanged: {
        if (root.selectedPlanId === "" && root.plans.length > 0) {
            root.selectedPlanId = root.plans[0].id
        }
    }

    Component.onCompleted: PanelController.refreshRenewal()

    Timer {
        interval: 30000
        repeat: true
        running: root.isPending
        onTriggered: {
            PanelController.refreshRenewal()
            PanelController.refresh()
        }
    }

    Connections {
        target: PanelController

        function onRenewalSubmitted(status) {
            root.receiptUrl = ""
            descriptionField.textAreaText = ""
            if (status === "extended") {
                PageController.showNotificationMessage(qsTr("The subscription has been renewed."))
                PageController.closePage()
            } else {
                PageController.showNotificationMessage(qsTr("Request sent. Waiting for the seller's approval."))
            }
        }

        function onRenewalFailed(message) {
            PageController.showErrorMessage(message)
        }
    }

    FileDialog {
        id: receiptDialog

        nameFilters: [qsTr("Images (*.jpg *.jpeg *.png *.webp)")]
        onAccepted: root.receiptUrl = receiptDialog.selectedFile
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

            NavigationBarType {
                Layout.fillWidth: true
                Layout.leftMargin: -16
                Layout.rightMargin: -16
                title: qsTr("Renew subscription")
            }

            RenewalRequestCard {
                Layout.fillWidth: true
                visible: root.lastRequest !== null
                request: root.lastRequest || ({})
            }

            NotificationType {
                Layout.fillWidth: true
                Layout.topMargin: 12
                visible: root.renewal.available === false
                text: qsTr("To renew, contact support.")
            }

            SupportContactList {
                Layout.fillWidth: true
                Layout.topMargin: 8
                visible: root.renewal.available === false
            }

            ColumnLayout {
                Layout.fillWidth: true
                visible: root.renewal.available === true
                spacing: 0

                SectionHeaderType {
                    Layout.fillWidth: true
                    Layout.topMargin: 16
                    level: SectionHeaderType.Section
                    headerText: qsTr("Choose a plan")
                }

                Repeater {
                    model: root.plans

                    delegate: RadioItemType {
                        required property var modelData

                        Layout.fillWidth: true
                        text: modelData.name
                        subtitle: qsTr("%1 days").arg(modelData.duration_days) + " · "
                                  + (modelData.total_gb ? qsTr("%1 GB").arg(modelData.total_gb) : qsTr("Unlimited")) + " · "
                                  + qsTr("%1 Toman").arg(PanelFormat.formatToman(modelData.price))
                        maximumLineCount: 3
                        checked: root.selectedPlanId === modelData.id
                        onClicked: root.selectedPlanId = modelData.id
                    }
                }

                SectionHeaderType {
                    Layout.fillWidth: true
                    Layout.topMargin: 16
                    level: SectionHeaderType.Section
                    headerText: qsTr("Payment")
                }

                SwitchRowType {
                    Layout.fillWidth: true
                    visible: root.walletBalance > 0
                    text: qsTr("Pay from wallet")
                    descriptionText: qsTr("Balance: %1 Toman").arg(PanelFormat.formatToman(root.walletBalance))
                    checked: root.useWallet
                    onToggled: root.useWallet = checked
                }

                ListItemType {
                    Layout.fillWidth: true
                    interactive: false
                    showSeparator: false
                    visible: root.selectedPlan !== null
                    text: qsTr("Amount due")

                    BodyTextType {
                        font.family: "Fira Code"
                        font.weight: 600
                        color: AmneziaStyle.color.textPrimary
                        text: qsTr("%1 Toman").arg(PanelFormat.formatToman(root.amountDue))
                    }
                }

                CaptionTextType {
                    Layout.fillWidth: true
                    visible: root.selectedPlan !== null && !root.needsReceipt
                    color: AmneziaStyle.color.statusSuccess
                    text: qsTr("The wallet covers the full price. No receipt is needed.")
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.needsReceipt
                    spacing: 0

                    CaptionTextType {
                        Layout.fillWidth: true
                        Layout.topMargin: 8
                        visible: root.bankCards.length > 0
                        color: AmneziaStyle.color.textTertiary
                        text: qsTr("Transfer the amount to one of these cards:")
                    }

                    Repeater {
                        model: root.bankCards

                        delegate: ListItemType {
                            required property var modelData

                            Layout.fillWidth: true
                            text: PanelFormat.formatCardNumber(modelData.card_number)
                            subtitle: modelData.holder + " · " + modelData.bank_name
                            icon.source: "qrc:/images/controls/server.svg"
                            interactive: false

                            IconButtonType {
                                icon.source: "qrc:/images/controls/copy.svg"
                                Accessible.name: qsTr("Copy")
                                onClicked: {
                                    GC.copyToClipBoard(modelData.card_number.replace(/\D/g, ""))
                                    PageController.showNotificationMessage(qsTr("Copied"))
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 16
                        spacing: 12

                        Image {
                            Layout.preferredWidth: 56
                            Layout.preferredHeight: 56
                            visible: root.receiptUrl.toString() !== ""
                            source: root.receiptUrl
                            sourceSize: Qt.size(112, 112)
                            fillMode: Image.PreserveAspectCrop
                            clip: true
                        }

                        ButtonType {
                            Layout.fillWidth: true
                            variant: ButtonType.Secondary
                            text: root.receiptUrl.toString() === "" ? qsTr("Choose receipt photo") : qsTr("Change receipt photo")
                            onClicked: receiptDialog.open()
                        }
                    }

                    TextAreaType {
                        id: descriptionField

                        Layout.fillWidth: true
                        Layout.topMargin: 12
                        placeholderText: qsTr("Description (amount, date, tracking number)")
                        maximumLength: 500
                    }
                }

                CaptionTextType {
                    Layout.fillWidth: true
                    Layout.topMargin: 16
                    visible: root.isPending
                    color: AmneziaStyle.color.statusWarning
                    text: qsTr("Your previous request is still waiting for approval.")
                }

                ButtonType {
                    Layout.fillWidth: true
                    Layout.topMargin: 12
                    enabled: root.canSubmit
                    loading: PanelController.isRenewalSubmitting
                    text: qsTr("Confirm and send")
                    onClicked: PanelController.submitRenewal(root.selectedPlanId, root.useWallet && root.walletShare > 0,
                                                             root.needsReceipt ? root.receiptUrl.toString() : "",
                                                             root.needsReceipt ? descriptionField.textAreaText : "")
                }
            }

            Item {
                Layout.preferredHeight: 24
            }
        }
    }
}
