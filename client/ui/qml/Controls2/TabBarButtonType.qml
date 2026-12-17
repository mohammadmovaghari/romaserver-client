import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl

import Style 1.0

import "TextTypes"

TabButton {
    id: root

    property bool showBadge: false

    implicitWidth: 72
    implicitHeight: 56
    width: 72
    height: 56

    hoverEnabled: true

    padding: 0

    icon.width: 24
    icon.height: 24
    icon.color: root.checked ? AmneziaStyle.color.accentLight : AmneziaStyle.color.iconDefault

    Accessible.name: root.text

    background: Item {
        FocusRingType {
            radius: 12
            visible: root.visualFocus
        }
    }

    contentItem: Column {
        spacing: 4

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 56
            height: 30
            radius: 15
            color: root.checked ? AmneziaStyle.color.bgStateLayerAccent : AmneziaStyle.color.transparent

            IconImage {
                anchors.centerIn: parent
                width: root.icon.width
                height: root.icon.height
                source: root.icon.source
                sourceSize: Qt.size(root.icon.width, root.icon.height)
                color: root.icon.color

                DotBadgeType {
                    anchors.horizontalCenter: parent.left
                    anchors.horizontalCenterOffset: 20.5
                    anchors.verticalCenter: parent.top
                    anchors.verticalCenterOffset: 3.5
                    visible: root.showBadge
                    color: AmneziaStyle.color.accentLight
                }
            }
        }

        CaptionTextType {
            width: root.width
            horizontalAlignment: Text.AlignHCenter
            maximumLineCount: 1
            elide: Text.ElideRight
            color: root.checked ? AmneziaStyle.color.textPrimary : AmneziaStyle.color.textTertiary
            text: root.text
        }
    }

    HoverHandler {
        cursorShape: Qt.PointingHandCursor
    }

    Keys.onEnterPressed: {
        root.checked = true
        root.clicked()
    }
    Keys.onReturnPressed: {
        root.checked = true
        root.clicked()
    }
}
