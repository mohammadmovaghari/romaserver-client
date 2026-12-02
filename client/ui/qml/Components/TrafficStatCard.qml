import QtQuick
import QtQuick.Controls.impl
import QtQuick.Layouts

import Style 1.0

import "../Controls2/TextTypes"

Rectangle {
    id: root

    property string iconSource
    property string caption
    property string valueText
    property string unitText
    property string detailText

    implicitHeight: content.implicitHeight + 24
    radius: 16
    color: AmneziaStyle.color.bgSurface
    border.width: 1
    border.color: AmneziaStyle.color.borderFaint

    ColumnLayout {
        id: content

        anchors.fill: parent
        anchors.margins: 12
        spacing: 2

        RowLayout {
            spacing: 4

            IconImage {
                Layout.preferredWidth: 16
                Layout.preferredHeight: 16
                source: root.iconSource
                sourceSize: Qt.size(16, 16)
                color: AmneziaStyle.color.iconSecondary
            }

            CaptionTextType {
                color: AmneziaStyle.color.textTertiary
                text: root.caption
            }
        }

        RowLayout {
            spacing: 4

            BodyTextType {
                font.family: "Fira Code"
                font.weight: 600
                color: AmneziaStyle.color.textPrimary
                text: root.valueText
            }

            CaptionTextType {
                Layout.alignment: Qt.AlignBottom
                font.family: "Fira Code"
                color: AmneziaStyle.color.textTertiary
                text: root.unitText
            }
        }

        CaptionTextType {
            font.family: "Fira Code"
            color: AmneziaStyle.color.textTertiary
            text: root.detailText
        }
    }
}
