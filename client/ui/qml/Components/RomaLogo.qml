import QtQuick

Item {
    property int size: 56

    implicitWidth: size
    implicitHeight: size

    Image {
        anchors.fill: parent
        sourceSize: Qt.size(parent.size * Screen.devicePixelRatio, parent.size * Screen.devicePixelRatio)
        source: "qrc:/images/romavpnLogo.png"
        fillMode: Image.PreserveAspectFit
        smooth: true
    }
}
