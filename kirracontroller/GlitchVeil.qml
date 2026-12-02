import QtQuick

Canvas {
    id: ink

    property real amount: 0
    property var specks: []
    property int speckW: 0
    property int speckH: 0

    visible: ink.amount > 0

    function build(w, h) {
        const list = []
        const count = Math.floor((w * h) / 220)
        for (let i = 0; i < count; i++) {
            const roll = Math.random()
            let tw = 1 + Math.random() * 4
            let th = 1 + Math.random() * 4
            if (roll > 0.82) {
                tw = 8 + Math.random() * 22
                th = 2 + Math.random() * 8
            }
            if (roll > 0.94) {
                tw = 30 + Math.random() * w * 0.42
                th = 1 + Math.random() * 3
            }
            list.push({
                x: Math.random() * w,
                y: Math.random() * h,
                w: tw,
                h: th,
                hot: Math.random() < 0.16
            })
        }
        for (let i = list.length - 1; i > 0; i--) {
            const j = Math.floor(Math.random() * (i + 1))
            const swap = list[i]
            list[i] = list[j]
            list[j] = swap
        }
        ink.specks = list
        ink.speckW = w
        ink.speckH = h
    }

    function ensure() {
        const w = ink.width
        const h = ink.height
        if (w < 1 || h < 1)
            return
        if (ink.speckW === w && ink.speckH === h && ink.specks.length > 0)
            return
        ink.build(w, h)
    }

    onWidthChanged: ink.ensure()
    onHeightChanged: ink.ensure()
    onAmountChanged: {
        ink.ensure()
        ink.requestPaint()
    }

    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        const w = width
        const h = height
        ctx.clearRect(0, 0, w, h)
        const p = ink.amount
        if (p <= 0 || w < 1 || h < 1)
            return
        const list = ink.specks
        const n = list.length
        const upto = Math.min(n, Math.floor(p * n))
        const edge = Math.max(0, upto - Math.floor(n * 0.045))
        for (let i = 0; i < upto; i++) {
            const s = list[i]
            if (i >= edge && s.hot)
                ctx.fillStyle = Math.random() < 0.45 ? "#ff7a18" : "#e6e6e6"
            else
                ctx.fillStyle = "#070707"
            ctx.globalAlpha = 1
            ctx.fillRect(s.x, s.y, s.w, s.h)
        }
        if (p > 0.9) {
            ctx.globalAlpha = (p - 0.9) / 0.1
            ctx.fillStyle = "#070707"
            ctx.fillRect(0, 0, w, h)
        }
    }
}
