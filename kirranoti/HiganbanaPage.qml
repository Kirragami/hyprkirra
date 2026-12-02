import QtQuick
import QtQuick.Effects
import "svc"

Item {
    id: page

    property real shown: 1
    property real bloom: 1
    property int frame: 0

    readonly property int frames: 48
    readonly property int cols: 4
    readonly property int rows: 12

    // Sprite from OsianOHM "Spider Lily (Lycoris Radiata)", CC-BY-4.0
    // 4x12 grid so the sheet stays under GPU max texture size.
    Item {
        anchors.fill: parent
        clip: true
        opacity: page.shown

        Item {
            id: sheet
            anchors.fill: parent

            Image {
                id: higanbana
                width: parent.width * page.cols
                height: parent.height * page.rows
                x: -(page.frame % page.cols) * parent.width
                y: -Math.floor(page.frame / page.cols) * parent.height
                source: Qt.resolvedUrl("higanbana/higan-sheet.png")
                fillMode: Image.Stretch
                smooth: true
                asynchronous: true
            }
        }

        MultiEffect {
            anchors.fill: parent
            source: sheet
            blurEnabled: true
            blurMax: 12
            blur: 0.42
            brightness: 0.08
            colorization: 0.14
            colorizationColor: Theme.higanRed
            opacity: 0.55
        }
    }

    onVisibleChanged: if (page.visible)
        page.frame = 0

    Timer {
        interval: 35
        running: page.visible && page.shown > 0.02 && page.frame < page.frames - 1
        repeat: true
        onTriggered: page.frame += 1
    }
}
