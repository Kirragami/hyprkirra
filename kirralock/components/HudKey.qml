import QtQuick 2.15

Text {
    id: key

    property bool allowed: true
    signal act()

    color: key.allowed && hit.containsMouse ? "#f3f3f3" : "#8a8a8a"
    opacity: key.allowed ? 1 : 0.35
    font.family: "JetBrainsMono Nerd Font"
    font.pixelSize: 12
    font.letterSpacing: 1.8

    MouseArea {
        id: hit
        anchors.fill: parent
        anchors.margins: -10
        hoverEnabled: true
        enabled: key.allowed
        cursorShape: key.allowed ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: key.act()
    }
}
