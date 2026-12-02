import QtQuick 2.15

Canvas {
    id: marks

    property color stroke: "#5a5a5a"

    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onStrokeChanged: requestPaint()

    renderTarget: Canvas.Image
    renderStrategy: Canvas.Immediate

    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        ctx.clearRect(0, 0, width, height)
        ctx.strokeStyle = marks.stroke
        ctx.lineWidth = 1.4
        ctx.lineJoin = "miter"

        function corner(x, y, dx, dy) {
            const len = 26
            ctx.beginPath()
            ctx.moveTo(x + dx * len, y)
            ctx.lineTo(x, y)
            ctx.lineTo(x, y + dy * len)
            ctx.stroke()
        }

        const m = 28
        corner(m, m, 1, 1)
        corner(width - m, m, -1, 1)
        corner(m, height - m, 1, -1)
        corner(width - m, height - m, -1, -1)
    }
}
