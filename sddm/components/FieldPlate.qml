import QtQuick 2.15

Item {
    id: plate

    property color line: "#e6e6e6"
    property color lineDim: "#5a5a5a"
    property color lineFaint: "#2a2a2a"
    property color hot: "#ff7a18"
    property bool lit: false
    property bool warn: false

    readonly property real scale: (width - 8) / 210
    readonly property real fieldLeft: plate.px(48)
    readonly property real fieldRight: width - plate.px(190)
    readonly property real capY: plate.py(2)
    readonly property real lineY: plate.py(26)

    function px(x) {
        return 4 + x * plate.scale
    }

    function py(y) {
        return height - 4 - (40 - y) * plate.scale
    }

    Canvas {
        id: ink
        anchors.fill: parent
        renderTarget: Canvas.Image
        renderStrategy: Canvas.Immediate

        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        Connections {
            target: plate
            function onLitChanged() { ink.requestPaint() }
            function onWarnChanged() { ink.requestPaint() }
            function onLineChanged() { ink.requestPaint() }
            function onHotChanged() { ink.requestPaint() }
        }

        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            const edge = plate.warn ? plate.hot : plate.line

            function X(x) { return plate.px(x) }
            function Y(y) { return plate.py(y) }

            ctx.strokeStyle = edge
            ctx.fillStyle = edge
            ctx.lineCap = "butt"
            ctx.lineJoin = "miter"
            ctx.miterLimit = 2
            ctx.globalAlpha = plate.lit || plate.warn ? 1 : 0.82

            const tipX = 3.4
            const tipY = 35.2

            ctx.lineWidth = 1.35
            ctx.beginPath()
            ctx.moveTo(X(tipX), Y(tipY))
            ctx.lineTo(X(13), Y(15))
            ctx.lineTo(X(34), Y(15))
            ctx.stroke()

            ctx.beginPath()
            ctx.moveTo(X(92), Y(29))
            ctx.lineTo(X(198.5), Y(29))
            ctx.stroke()

            ctx.lineWidth = 2.2
            ctx.beginPath()
            ctx.moveTo(X(39.5), Y(0))
            ctx.lineTo(X(29), Y(29))
            ctx.stroke()

            ctx.beginPath()
            ctx.moveTo(X(208.5), Y(0))
            ctx.lineTo(X(198.5), Y(29))
            ctx.stroke()

            ctx.beginPath()
            ctx.arc(X(tipX), Y(tipY), 3.1, 0, Math.PI * 2)
            ctx.fill()

            ctx.globalAlpha = 1
        }
    }
}
