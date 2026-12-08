// Bastix : écran d'accueil de la session Plasma.
import QtQuick

Rectangle {
    id: root
    color: "#1E2128"

    property int stage

    Image {
        id: logo
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -32
        width: 160
        height: 160
        sourceSize.width: 320
        sourceSize.height: 320
        source: "images/logo.png"
        smooth: true
    }

    Rectangle {
        id: track
        anchors.top: logo.bottom
        anchors.topMargin: 48
        anchors.horizontalCenter: parent.horizontalCenter
        width: 200
        height: 4
        radius: 2
        color: "#32363F"

        Rectangle {
            height: parent.height
            radius: parent.radius
            color: "#0088CC"
            width: parent.width * Math.min(root.stage, 6) / 6
            Behavior on width {
                NumberAnimation { duration: 400; easing.type: Easing.OutCubic }
            }
        }
    }
}
