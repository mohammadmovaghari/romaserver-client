import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Style 1.0

import "./"
import "../Controls2"
import "../Controls2/TextTypes"
import "../Components"

PageType {
    id: root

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
                title: qsTr("Support")
            }

            BodyTextType {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.bottomMargin: 12
                visible: contacts.hasContacts
                color: AmneziaStyle.color.textTertiary
                text: qsTr("Contact support for renewal, traffic and any problems with the service.")
            }

            SupportContactList {
                id: contacts

                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
            }

            EmptyStateType {
                Layout.fillWidth: true
                Layout.topMargin: 24
                visible: !contacts.hasContacts
                iconSource: "qrc:/images/controls/headphones.svg"
                title: qsTr("Support contacts are not set up yet")
            }

            Item {
                Layout.preferredHeight: 24
            }
        }
    }
}
