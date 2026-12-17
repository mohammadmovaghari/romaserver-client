import QtQuick
import QtQuick.Shapes

import Style 1.0

import "../Controls2/TextTypes"

Item {
    id: root

    property real fraction: 0
    property string valueText
    property string captionText
    property color progressColor: AmneziaStyle.color.accentDefault

    readonly property real strokeWidth: 14
    readonly property real radius: (Math.min(width, height) - strokeWidth) / 2

    implicitWidth: 128
    implicitHeight: 128

    Shape {
        anchors.fill: parent

        ShapePath {
            fillColor: AmneziaStyle.color.transparent
            strokeColor: AmneziaStyle.color.bgPanel
            strokeWidth: root.strokeWidth

            PathAngleArc {
                centerX: root.width / 2
                centerY: root.height / 2
                radiusX: root.radius
                radiusY: root.radius
                startAngle: 0
                sweepAngle: 360
            }
        }

        ShapePath {
            fillColor: AmneziaStyle.color.transparent
            strokeColor: root.progressColor
            strokeWidth: root.strokeWidth
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: root.width / 2
                centerY: root.height / 2
                radiusX: root.radius
                radiusY: root.radius
                startAngle: -90
                sweepAngle: 360 * Math.max(0, Math.min(1, root.fraction))
            }
        }
    }

    Column {
        anchors.centerIn: parent

        H3TextType {
            anchors.horizontalCenter: parent.horizontalCenter
            font.family: "Fira Code"
            text: root.valueText
        }

        CaptionTextType {
            anchors.horizontalCenter: parent.horizontalCenter
            color: AmneziaStyle.color.textTertiary
            text: root.captionText
        }
    }
}
