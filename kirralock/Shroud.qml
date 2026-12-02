import Quickshell
import Quickshell.Wayland
import QtQuick
import "components"
import "svc"

Variants {
    model: Quickshell.screens

    Scope {
        required property var modelData

        PanelWindow {
            id: veilPane

            screen: modelData
            visible: !Gate.covered && !Gate.skip
            color: "transparent"
            anchors.left: true
            anchors.right: true
            anchors.top: true
            anchors.bottom: true
            exclusiveZone: -1
            exclusionMode: ExclusionMode.Ignore

            WlrLayershell.namespace: "kirralock-veil"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            Canvas {
                id: speckInk
                anchors.fill: parent
                property var specks: []
                property int speckW: 0
                property int speckH: 0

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
                    speckInk.specks = list
                    speckInk.speckW = w
                    speckInk.speckH = h
                }

                function ensure() {
                    const w = speckInk.width
                    const h = speckInk.height
                    if (w < 1 || h < 1)
                        return
                    if (speckInk.speckW === w && speckInk.speckH === h && speckInk.specks.length > 0)
                        return
                    speckInk.build(w, h)
                }

                onWidthChanged: speckInk.ensure()
                onHeightChanged: speckInk.ensure()

                Connections {
                    target: Gate
                    function onGlitchChanged() {
                        speckInk.ensure()
                        speckInk.requestPaint()
                    }
                }

                onPaint: {
                    const ctx = getContext("2d")
                    ctx.reset()
                    const w = width
                    const h = height
                    ctx.clearRect(0, 0, w, h)
                    const p = Gate.glitch
                    if (p <= 0 || w < 1 || h < 1)
                        return
                    const list = speckInk.specks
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

            Machine {
                anchors.centerIn: parent
                width: Math.min(veilPane.width, veilPane.height) * 0.64
                height: width
                boot: 1
                markBlend: Gate.morph
                line: "#e6e6e6"
                lineDim: "#5a5a5a"
                lineFaint: "#2a2a2a"
                warn: Gate.warn
                onLoaded: Gate.noteDial()
            }
        }
    }
}
