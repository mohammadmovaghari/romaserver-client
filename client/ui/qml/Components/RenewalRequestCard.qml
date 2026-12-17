import QtQuick
import QtQuick.Layouts

import Style 1.0

import "../Controls2"
import "../Controls2/TextTypes"
import "PanelFormat.js" as PanelFormat

Rectangle {
    id: root

    property var request: ({})

    readonly property string status: root.request.status || ""

    implicitHeight: content.implicitHeight + 32
    radius: 18
    color: AmneziaStyle.color.bgSurface
    border.width: 1
    border.color: AmneziaStyle.color.borderFaint

    ColumnLayout {
        id: content

        anchors.fill: parent
        anchors.margins: 16
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            H3TextType {
                Layout.fillWidth: true
                elide: Text.ElideRight
                maximumLineCount: 1
                text: root.request.plan_name || ""
            }

            StatusBadgeType {
                dot: true
                variant: root.status === "approved" ? StatusBadgeType.Success
                         : root.status === "rejected" ? StatusBadgeType.Destructive : StatusBadgeType.Warning
                text: root.status === "approved" ? qsTr("Approved")
                      : root.status === "rejected" ? qsTr("Rejected") : qsTr("Waiting for approval")
            }
        }

        CaptionTextType {
            Layout.fillWidth: true
            color: AmneziaStyle.color.textTertiary
            text: qsTr("%1 Toman · %2").arg(PanelFormat.formatToman(root.request.amount))
                                       .arg(new Date(root.request.created_at).toLocaleDateString(Qt.locale()))
        }

        SmallTextType {
            Layout.fillWidth: true
            visible: root.status === "pending"
            text: qsTr("Your request was sent. The subscription is renewed after the seller approves the payment.")
        }

        SmallTextType {
            Layout.fillWidth: true
            visible: root.status === "approved"
            color: AmneziaStyle.color.statusSuccess
            text: qsTr("The subscription has been renewed.")
        }

        SmallTextType {
            Layout.fillWidth: true
            visible: root.status === "rejected" && !!root.request.note
            color: AmneziaStyle.color.statusDestructive
            text: qsTr("Seller's note: %1").arg(root.request.note || "")
        }
    }
}
