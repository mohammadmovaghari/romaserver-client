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

PageType {
    id: root

    property bool isCodeMode: false
    property string errorMessage
    property string errorCode

    isTabBarHidden: true

    Connections {
        target: PanelController

        function onLoginFailed(message, code) {
            root.errorMessage = message
            root.errorCode = code
        }

        function onBusyChanged() {
            if (PanelController.isBusy) {
                root.errorMessage = ""
            }
        }

        function onDeviceLimitReached(devices) {
            deviceLimitSheet.devices = devices
            deviceLimitSheet.open()
        }
    }

    Connections {
        target: ImportController

        function onLoginCodeScanned(payload) {
            if (Qt.platform.os === "ios") {
                PageController.closePage()
            }
            PanelController.loginWithCode(payload)
        }
    }

    FlickableType {
        id: flickable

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

            Rectangle {
                Layout.topMargin: PageController.safeAreaTopMargin + 56
                implicitWidth: 56
                implicitHeight: 56
                radius: 16
                color: AmneziaStyle.color.accentDefault

                IconImage {
                    anchors.centerIn: parent
                    width: 30
                    height: 30
                    source: "qrc:/images/controls/shield.svg"
                    color: AmneziaStyle.color.iconInverted
                }
            }

            H1TextType {
                Layout.fillWidth: true
                Layout.topMargin: 20
                text: qsTr("Sign in")
            }

            BodyTextType {
                Layout.fillWidth: true
                Layout.topMargin: 4
                color: AmneziaStyle.color.textTertiary
                text: root.isCodeMode ? qsTr("Enter the login code shown in your panel")
                                      : qsTr("Sign in with the username and password from your subscription")
            }

            NotificationType {
                Layout.fillWidth: true
                Layout.topMargin: 20
                visible: root.errorMessage !== ""
                variant: root.errorCode === "too_many_attempts" || root.errorCode === "code_expired" ? NotificationType.Warning
                                                                                                         : NotificationType.Error
                text: root.errorMessage
            }

            TextFieldType {
                id: usernameField

                Layout.fillWidth: true
                Layout.topMargin: 16
                visible: !root.isCodeMode
                headerText: qsTr("Username")
                textField.inputMethodHints: Qt.ImhPreferNumbers | Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
                textField.onAccepted: passwordField.textField.forceActiveFocus()
            }

            TextFieldType {
                id: passwordField

                Layout.fillWidth: true
                Layout.topMargin: 16
                visible: !root.isCodeMode
                headerText: qsTr("Password")
                passwordToggle: true
                textField.inputMethodHints: Qt.ImhPreferNumbers | Qt.ImhNoPredictiveText
                textField.onAccepted: root.submit()
            }

            TextFieldType {
                id: codeField

                Layout.fillWidth: true
                Layout.topMargin: 16
                visible: root.isCodeMode
                headerText: qsTr("Login code")
                placeholderText: "XXXX-XXXX-XXXX"
                textField.inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhPreferUppercase
                textField.onAccepted: root.submit()
            }

            ButtonType {
                Layout.fillWidth: true
                Layout.topMargin: 24
                text: qsTr("Sign in")
                loading: PanelController.isBusy
                enabled: root.isCodeMode ? codeField.textField.text.trim() !== ""
                                         : usernameField.textField.text.trim() !== "" && passwordField.textField.text !== ""
                onClicked: root.submit()
            }

            ButtonType {
                Layout.fillWidth: true
                Layout.topMargin: 12
                visible: !root.isCodeMode && SettingsController.isCameraPresent()
                variant: ButtonType.Secondary
                text: qsTr("Scan QR code")
                leftImageSource: "qrc:/images/controls/qr-code.svg"
                enabled: !PanelController.isBusy
                onClicked: {
                    ImportController.startDecodingQr()
                    if (Qt.platform.os === "ios") {
                        PageController.goToPage(PageEnum.PageSetupWizardQrReader)
                    }
                }
            }

            ButtonType {
                Layout.fillWidth: true
                Layout.topMargin: 4
                variant: ButtonType.Text
                text: root.isCodeMode ? qsTr("Sign in with username and password") : qsTr("Sign in with a login code")
                onClicked: root.isCodeMode = !root.isCodeMode
            }

            Item {
                Layout.preferredHeight: 24 + PageController.safeAreaBottomMargin
            }
        }
    }

    PanelDeviceListSheet {
        id: deviceLimitSheet

        headerText: qsTr("Device limit reached")
        descriptionText: qsTr("Choose a device to sign out. This device will take its place.")
        actionText: qsTr("Sign out")

        onDeviceChosen: function(deviceId) {
            PanelController.loginReplacingDevice(deviceId)
            deviceLimitSheet.close()
        }

        onClosed: {
            if (!PanelController.isBusy) {
                PanelController.cancelDeviceReplacement()
            }
        }
    }

    function submit() {
        if (PanelController.isBusy) {
            return
        }
        if (root.isCodeMode) {
            PanelController.loginWithCode(codeField.textField.text)
        } else {
            PanelController.login(usernameField.textField.text, passwordField.textField.text)
        }
    }
}
