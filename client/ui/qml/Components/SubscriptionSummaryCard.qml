import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Style 1.0

import "../Controls2"
import "../Controls2/TextTypes"
import "PanelFormat.js" as PanelFormat

AbstractButton {
    id: root

    property var account: ({})

    readonly property var traffic: root.account.traffic || ({})
    readonly property int daysLeft: PanelFormat.daysLeft(root.account.expires_at)
    readonly property bool isUnlimitedTraffic: !root.traffic.limit_bytes

    implicitHeight: content.implicitHeight + topPadding + bottomPadding
    padding: 16
    hoverEnabled: true

    background: Rectangle {
        radius: 18
        color: root.down ? AmneziaStyle.color.bgSurfaceAlt : AmneziaStyle.color.bgSurface
        border.width: 1
        border.color: AmneziaStyle.color.borderFaint
    }

    contentItem: ColumnLayout {
        id: content

        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            H3TextType {
                Layout.fillWidth: true
                elide: Text.ElideRight
                maximumLineCount: 1
                text: root.account.plan_name || root.account.username || ""
            }

            StatusBadgeType {
                dot: true
                variant: {
                    switch (root.account.status) {
                    case "active": return StatusBadgeType.Success
                    case "expired":
                    case "traffic_exhausted":
                    case "disabled": return StatusBadgeType.Destructive
                    default: return StatusBadgeType.Neutral
                    }
                }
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

        ProgressBarType {
            Layout.fillWidth: true
            visible: !root.isUnlimitedTraffic
            value: PanelFormat.usageFraction(root.traffic)
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            CaptionTextType {
                Layout.fillWidth: true
                color: AmneziaStyle.color.textTertiary
                text: root.isUnlimitedTraffic
                      ? qsTr("Unlimited traffic")
                      : qsTr("%1 of %2 used").arg(PanelFormat.gigabytes(root.traffic.used_bytes, Qt.locale()))
                                             .arg(PanelFormat.gigabytes(root.traffic.limit_bytes, Qt.locale()))
            }

            CaptionTextType {
                color: root.daysLeft >= 0 && root.daysLeft <= 3 ? AmneziaStyle.color.statusWarning
                                                                : AmneziaStyle.color.textTertiary
                text: root.daysLeft < 0 ? qsTr("No expiry date") : qsTr("%n day(s) left", "", root.daysLeft)
            }
        }
    }
}
