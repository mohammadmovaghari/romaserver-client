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

    Connections {
        target: AgencyRequestController

        function onSubmitted() {
            PageController.showBusyIndicator(false)
            PageController.showNotificationMessage(qsTr("Your request has been registered. We will contact you after reviewing it."))
            PageController.closePage()
        }

        function onSubmitFailed(message) {
            PageController.showBusyIndicator(false)
            PageController.showErrorMessage(message)
        }
    }

    FlickableType {
        id: flickable

        anchors.top: parent.top
        anchors.bottom: bottomBar.top

        contentHeight: content.implicitHeight + 16

        ColumnLayout {
            id: content

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right

            spacing: 0

            NavigationBarType {
                Layout.fillWidth: true

                title: qsTr("Become a reseller")
                description: qsTr("Fill in the form and we will contact you")
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16

                spacing: 16

                TextFieldType {
                    id: fullNameField

                    Layout.fillWidth: true

                    headerText: qsTr("Full name")
                    textField.placeholderText: qsTr("Full name")
                    textField.maximumLength: 255
                }

                TextFieldType {
                    id: mobileField

                    Layout.fillWidth: true

                    headerText: qsTr("Mobile number")
                    textField.placeholderText: "09xxxxxxxxx"
                    textField.maximumLength: 11
                    textField.inputMethodHints: Qt.ImhDialableCharactersOnly
                }

                TextFieldType {
                    id: emailField

                    Layout.fillWidth: true

                    headerText: qsTr("Email (optional)")
                    textField.placeholderText: qsTr("Email")
                    textField.inputMethodHints: Qt.ImhEmailCharactersOnly
                }

                TextFieldType {
                    id: telegramField

                    Layout.fillWidth: true

                    headerText: qsTr("Telegram username (optional)")
                    textField.placeholderText: qsTr("Telegram username")
                    textField.maximumLength: 64
                }

                TextAreaType {
                    id: descriptionArea

                    Layout.fillWidth: true

                    placeholderText: qsTr("Description (optional)")
                    maximumLength: 2000
                }
            }
        }
    }

    BottomBarType {
        id: bottomBar

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom

        ButtonType {
            Layout.fillWidth: true

            text: qsTr("Submit request")

            onClicked: {
                PageController.showBusyIndicator(true)
                AgencyRequestController.submit(fullNameField.textField.text,
                                               mobileField.textField.text,
                                               emailField.textField.text,
                                               telegramField.textField.text,
                                               descriptionArea.textAreaText)
            }
        }
    }
}
