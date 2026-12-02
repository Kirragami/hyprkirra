pragma ComponentBehavior: Bound

import Quickshell
import QtQuick
import QtQuick.Effects
import "svc"

Item {
    id: toast

    property var notif: null
    property var pending: null
    property real boot: 0
    property real swap: 1
    property bool leaving: false
    property bool frozen: false
    property string heldSum: ""
    property string heldBody: ""
    property string heldIcon: ""
    property bool heldHiganbana: false
    property string matchApp: ""
    property string matchTitle: ""

    readonly property int tileS: 76
    readonly property int boxW: 400
    readonly property int cardW: toast.tileS + toast.boxW
    readonly property int cardH: toast.tileS

    readonly property string appNameRaw: toast.notif ? String(toast.notif.appName || toast.notif.desktopEntry || "") : ""
    readonly property string sumRaw: toast.notif ? String(toast.notif.summary || "") : ""
    readonly property string bodyRaw: toast.notif ? String(toast.notif.body || "") : ""
    readonly property string appLabel: {
        const app = toast.clip(toast.plain(toast.appNameRaw), 22)
        return app.length ? app.toUpperCase() : "SYS"
    }
    readonly property string sumText: toast.frozen ? toast.heldSum : toast.packTitle()
    readonly property string bodyText: toast.frozen ? toast.heldBody : toast.packBody()
    readonly property string iconSrc: toast.frozen ? toast.heldIcon : toast.iconOf(toast.notif)
    readonly property bool higanbana: toast.frozen ? toast.heldHiganbana : toast.plain(toast.sumRaw) === "みなみ"
    readonly property real bloom: 1
    readonly property real slide: toast.higanbana ? 1 : toast.gate(0.80, 0.94)
    readonly property real iconOn: toast.higanbana || toast.leaving ? 1 : toast.gate(0.60, 0.78)
    readonly property real copyOn: toast.higanbana || toast.leaving ? 1 : toast.gate(0.82, 0.94)
    readonly property real stripH: toast.higanbana ? Math.max(5, toast.tileS * toast.gate(0.0, 0.16)) : toast.tileS
    readonly property real lead: toast.higanbana ? toast.gate(0.16, 0.70) : 1
    readonly property real trail: toast.higanbana ? Math.min(toast.lead, toast.gate(0.38, 0.92)) : 1
    readonly property real tileW: toast.morphW()
    readonly property real tileH: toast.morphH()
    readonly property real tileX: toast.higanbana ? 0 : (toast.boxW + (toast.tileS - toast.tileW) * 0.5) * (1 - toast.slide)
    readonly property real tileY: toast.higanbana ? 0 : (toast.tileS - toast.tileH) * 0.5

    signal done()
    signal hide()
    signal swapCommitted(var n)

    width: toast.cardW
    height: toast.cardH
    opacity: toast.fade()

    function gate(a: real, b: real): real {
        if (toast.boot >= 1)
            return 1
        return Math.max(0, Math.min(1, (toast.boot - a) / Math.max(0.001, b - a)))
    }

    function fade(): real {
        return toast.boot > 0.001 ? 1 : 0
    }

    function inMs(): int {
        return toast.higanbana ? 2100 : 1100
    }

    function outMs(): int {
        return toast.higanbana ? 1600 : 1100
    }

    function morphW(): real {
        if (toast.higanbana)
            return toast.tileS
        const dot = 5
        if (toast.boot < 0.16)
            return Math.max(0.5, dot * toast.gate(0, 0.16))
        return 5 + (toast.tileS - 5) * toast.gate(0.16, 0.42)
    }

    function morphH(): real {
        if (toast.higanbana)
            return toast.tileS
        const thin = 5
        if (toast.boot < 0.42)
            return toast.boot < 0.16 ? Math.max(0.5, thin * toast.gate(0, 0.16)) : thin
        return thin + (toast.tileS - thin) * toast.gate(0.42, 0.58)
    }

    function plain(s: string): string {
        return String(s || "").replace(/<[^>]+>/g, " ").replace(/\s+/g, " ").trim()
    }

    function isOrigin(s: string): bool {
        const t = String(s || "").trim()
        if (!t.length)
            return false
        if (/^https?:\/\//i.test(t))
            return true
        if (/^[a-z0-9][a-z0-9-]*(\.[a-z0-9-]+)+(:\d+)?$/i.test(t))
            return true
        if (/^(localhost|(\d{1,3}\.){3}\d{1,3})(:\d+)?$/i.test(t))
            return true
        return false
    }

    function isBrowser(app: string): bool {
        return /\b(chrome|chromium|firefox|brave|edg|vivaldi|opera|webkit)\b/i.test(app || "")
    }

    function bodyLines(s: string): var {
        return String(s || "").replace(/<[^>]+>/g, " ").replace(/\r/g, "").split(/\n+/).map(function (l) {
            return l.replace(/\s+/g, " ").trim()
        }).filter(function (l) {
            return l.length > 0
        })
    }

    function peel(lines: var, app: string): var {
        if (!lines || lines.length < 2)
            return lines
        const head = lines[0]
        if (toast.isOrigin(head))
            return lines.slice(1)
        if (toast.isBrowser(app) && head.length <= 36 && !/[.!?]$/.test(head))
            return lines.slice(1)
        return lines
    }

    function packTitle(): string {
        return toast.packTitleOf(toast.notif)
    }

    function packBody(): string {
        return toast.packBodyOf(toast.notif)
    }

    function packTitleOf(n: var): string {
        if (!n)
            return toast.frozen ? toast.heldSum : ""
        const app = String(n.appName || n.desktopEntry || "")
        let title = toast.plain(String(n.summary || ""))
        const lines = toast.peel(toast.bodyLines(String(n.body || "")), app)
        const rest = toast.plain(lines.join(" "))
        if (toast.isOrigin(title) && rest.length)
            title = rest
        if (!title.length)
            title = rest
        return title.length ? toast.clip(title, 52) : ""
    }

    function packBodyOf(n: var): string {
        if (!n)
            return ""
        const app = String(n.appName || n.desktopEntry || "")
        let title = toast.plain(String(n.summary || ""))
        const lines = toast.peel(toast.bodyLines(String(n.body || "")), app)
        let rest = toast.plain(lines.join(" "))
        if (toast.isOrigin(title) && rest.length)
            return ""
        if (!title.length)
            return ""
        if (rest === title)
            return ""
        if (rest.indexOf(title) === 0)
            rest = rest.slice(title.length).replace(/^[\s\-–—:]+/, "")
        rest = rest.replace(/^(https?:\/\/)?[a-z0-9][a-z0-9.-]*\.[a-z]{2,}(:\d+)?\s+/i, "")
        return rest.length ? (toast.higanbana ? rest : toast.clip(rest, 120)) : ""
    }

    function clip(s: string, n: int): string {
        const t = String(s || "")
        if (t.length <= n)
            return t
        let cut = t.slice(0, n)
        const sp = cut.lastIndexOf(" ")
        if (sp >= Math.floor(n * 0.55))
            cut = cut.slice(0, sp)
        return cut.replace(/[\s.,;:!?]+$/, "") + "..."
    }

    function iconOf(n: var): string {
        if (!n)
            return ""
        if (n.image && String(n.image).length)
            return n.image
        const icn = String(n.appIcon || "")
        if (!icn.length)
            return ""
        if (icn.indexOf("/") !== -1 || icn.indexOf(":") !== -1)
            return icn
        return Quickshell.iconPath(icn, true)
    }

    function appKey(n: var): string {
        if (!n)
            return ""
        const desk = String(n.desktopEntry || "").toLowerCase()
        const app = String(n.appName || "").toLowerCase()
        if (desk.length)
            return desk
        if (/teams/.test(app))
            return "teams"
        if (/discord/.test(app))
            return "discord"
        if (/chrome|chromium|brave|firefox/.test(app))
            return "chrome"
        return app
    }

    function titleKey(n: var): string {
        if (!n)
            return ""
        let sum = String(n.summary || "").replace(/<[^>]+>/g, " ").replace(/\s+/g, " ").trim()
        const lines = String(n.body || "").replace(/<[^>]+>/g, " ").replace(/\r/g, "").split(/\n+/).map(function (l) {
            return l.replace(/\s+/g, " ").trim()
        }).filter(function (l) {
            return l.length > 0
        })
        let rest = lines.slice()
        if (rest.length >= 2 && toast.isOrigin(rest[0]))
            rest = rest.slice(1)
        if (toast.isOrigin(sum) && rest.length)
            sum = rest[0]
        sum = sum.replace(/\s*\(\d+\)\s*$/, "").trim().toLowerCase()
        const cut = sum.search(/\s*[:—–]\s+\S/)
        if (cut > 0 && cut <= 42)
            sum = sum.slice(0, cut).trim()
        return sum
    }

    function isCli(n: var): bool {
        const a = toast.appKey(n)
        return a === "" || a === "notify-send" || a === "notify_send" || a === "libnotify" || a === "gdbus"
    }

    function isChat(n: var): bool {
        if (!n)
            return false
        const blob = String(n.appName || "") + " " + String(n.desktopEntry || "") + " " + toast.appKey(n)
        if (/discord|teams|slack|telegram|signal|whatsapp/i.test(blob))
            return true
        return /^chrome-/.test(String(n.desktopEntry || "").toLowerCase())
    }

    function rememberKeys(n: var): void {
        const src = n || toast.pending || toast.notif
        const a = toast.appKey(src)
        const t = toast.titleKey(src)
        if (a.length)
            toast.matchApp = a
        if (t.length)
            toast.matchTitle = t
    }

    function matches(n: var): bool {
        if (!n || toast.isCli(n))
            return false
        const a = toast.appKey(n)
        if (!a.length)
            return false
        const slot = toast.matchApp.length ? toast.matchApp : toast.appKey(toast.pending || toast.notif)
        if (!slot.length || a !== slot)
            return false
        if (toast.isChat(n) || toast.isChat(toast.pending || toast.notif))
            return true
        const title = toast.titleKey(n)
        const have = toast.matchTitle.length ? toast.matchTitle : toast.titleKey(toast.pending || toast.notif)
        if (!title.length || !have.length)
            return false
        return title === have
    }

    function bumpHold(): void {
        if (toast.leaving)
            return
        hold.interval = toast.holdMs()
        hold.restart()
    }

    function replaceWith(n: var): void {
        if (!n)
            return
        n.tracked = true
        toast.pending = n
        toast.rememberKeys(n)
        toast.frozen = false
        if (toast.leaving) {
            toast.leaving = false
            outAnim.stop()
            if (toast.boot < 1) {
                inAnim.duration = Math.max(1, Math.round(toast.inMs() * (1 - toast.boot)))
                inAnim.restart()
            }
        }
        toast.bumpHold()
        if (toast.packBodyOf(n) === toast.bodyText && toast.packTitleOf(n) === toast.sumText) {
            toast.commitPending()
            toast.bumpHold()
            return
        }
        swapAnim.restart()
    }

    function commitPending(): void {
        const next = toast.pending
        const prev = toast.notif
        if (!next)
            return
        toast.pending = null
        toast.swapCommitted(next)
        if (prev && prev !== next)
            prev.tracked = false
    }

    function dismiss(): void {
        toast.activate()
        toast.leave()
    }

    function activate(): void {
        const n = toast.notif
        if (!n || !n.actions)
            return
        const acts = n.actions
        for (let i = 0; i < acts.length; i++) {
            if (String(acts[i].identifier || "") === "default") {
                acts[i].invoke()
                return
            }
        }
    }

    function leave(): void {
        if (toast.leaving)
            return
        toast.heldSum = toast.sumText
        toast.heldBody = toast.bodyText
        toast.heldIcon = toast.iconSrc
        toast.heldHiganbana = toast.higanbana
        toast.frozen = true
        toast.leaving = true
        toast.pending = null
        swapAnim.stop()
        toast.swap = 1
        hold.stop()
        inAnim.stop()
        outAnim.duration = Math.max(1, Math.round(toast.outMs() * toast.boot))
        outAnim.restart()
    }

    function holdMs(): int {
        const t = toast.notif ? toast.notif.expireTimeout : 0
        if (t > 0 && t < 180)
            return Math.round(Math.max(1.6, Math.min(12, t)) * 1000)
        if (t >= 180)
            return Math.round(Math.min(12000, t))
        return 5200
    }

    Component.onCompleted: {
        toast.rememberKeys(null)
        inAnim.duration = Math.max(1, Math.round(toast.inMs() * (1 - toast.boot)))
        inAnim.restart()
    }

    onSumRawChanged: toast.rememberKeys(null)
    onBodyRawChanged: toast.rememberKeys(null)

    Connections {
        target: toast.notif
        ignoreUnknownSignals: true
        function onClosed(): void {
            toast.rememberKeys(null)
            if (toast.leaving || toast.pending)
                return
            toast.heldSum = toast.sumText
            toast.heldBody = toast.bodyText
            toast.heldIcon = toast.iconSrc
            toast.heldHiganbana = toast.higanbana
            toast.frozen = true
        }
    }

    NumberAnimation {
        id: inAnim
        target: toast
        property: "boot"
        to: 1
        duration: 1100
        easing.type: toast.higanbana ? Easing.InOutCubic : Easing.Linear
        onStopped: {
            if (toast.boot >= 1 && !toast.leaving) {
                hold.interval = toast.holdMs()
                hold.restart()
            }
        }
    }

    NumberAnimation {
        id: outAnim
        target: toast
        property: "boot"
        to: 0
        duration: 1100
        easing.type: toast.higanbana ? Easing.InCubic : Easing.Linear
        onStopped: {
            if (toast.boot <= 0.001)
                toast.done()
        }
    }

    Timer {
        id: hold
        onTriggered: toast.hide()
    }

    SequentialAnimation {
        id: swapAnim
        NumberAnimation {
            target: toast
            property: "swap"
            to: 0
            duration: 120
            easing.type: Easing.InCubic
        }
        ScriptAction {
            script: toast.commitPending()
        }
        NumberAnimation {
            target: toast
            property: "swap"
            to: 1
            duration: 180
            easing.type: Easing.OutCubic
        }
        ScriptAction {
            script: toast.bumpHold()
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: toast.dismiss()
    }

    Item {
        id: stage
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        width: toast.cardW
        height: toast.stripH
        clip: true

        Item {
            id: revealed
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            width: toast.higanbana ? Math.max(0, toast.cardW * toast.lead) : toast.cardW
            height: toast.tileS
            clip: true

            Item {
                width: toast.cardW
                height: toast.tileS
                anchors.right: parent.right
                anchors.bottom: parent.bottom

            Rectangle {
                id: tile
                x: toast.tileX
                y: toast.tileY
                width: toast.tileW
                height: toast.tileH
                color: toast.higanbana ? Theme.higanInk : "#ffffff"
                clip: true

                Image {
                    id: glyph
                    visible: glyph.status === Image.Ready
                    source: toast.iconSrc
                    width: 36
                    height: 36
                    sourceSize.width: 36
                    sourceSize.height: 36
                    fillMode: Image.PreserveAspectFit
                    anchors.centerIn: parent
                    opacity: toast.iconOn
                    asynchronous: true
                }

                Text {
                    visible: glyph.status !== Image.Ready
                    text: "\uf0e0"
                    color: toast.higanbana ? Theme.higanIvory : "#070707"
                    font.family: Theme.fontMono
                    font.pixelSize: 26
                    anchors.centerIn: parent
                    opacity: toast.iconOn
                }
            }

            Item {
                id: box
                x: toast.tileX + toast.tileW
                y: 0
                width: toast.boxW * toast.slide
                height: toast.tileS
                clip: true

                Rectangle {
                    width: toast.boxW
                    height: toast.tileS
                    color: toast.higanbana ? Theme.higanInk : "#070707"

                    HiganbanaPage {
                        anchors.fill: parent
                        visible: toast.higanbana
                        shown: toast.copyOn
                        bloom: toast.bloom
                    }

                    Rectangle {
                        visible: toast.higanbana
                        anchors.fill: parent
                        color: Theme.higanInk
                        opacity: 0.34
                    }

                    Column {
                        id: copy
                        width: parent.width - 28
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 14
                        spacing: 2
                        opacity: toast.copyOn

                        Text {
                            width: parent.width
                            text: toast.sumText
                            color: toast.higanbana ? Theme.higanIvory : "#f3f3f3"
                            font.family: toast.higanbana ? Theme.fontHigan : Theme.fontHud
                            font.pixelSize: 16
                            font.letterSpacing: 0.2
                            font.bold: !toast.higanbana
                            style: toast.higanbana ? Text.Outline : Text.Normal
                            styleColor: "#000000"
                            elide: Text.ElideRight
                            wrapMode: Text.NoWrap
                            textFormat: Text.PlainText
                            layer.enabled: toast.higanbana
                            layer.smooth: true
                            layer.effect: MultiEffect {
                                autoPaddingEnabled: true
                                shadowEnabled: true
                                shadowBlur: 1.0
                                shadowScale: 1.28
                                shadowColor: "#000000"
                                shadowOpacity: 1.0
                                shadowHorizontalOffset: 0
                                shadowVerticalOffset: 0
                            }
                        }

                        Rectangle {
                            visible: toast.higanbana
                            width: 42
                            height: 1
                            color: Theme.higanRed
                            opacity: 0.7
                        }

                        Text {
                            visible: toast.bodyText.length > 0 || toast.swap < 0.999
                            width: parent.width
                            height: 34
                            text: toast.bodyText
                            color: toast.higanbana ? Theme.higanMute : "#b4b4b4"
                            font.family: toast.higanbana ? Theme.fontHigan : Theme.fontHud
                            font.pixelSize: 13
                            style: toast.higanbana ? Text.Outline : Text.Normal
                            styleColor: "#000000"
                            elide: Text.ElideRight
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            clip: !toast.higanbana
                            textFormat: Text.PlainText
                            opacity: toast.copyOn * toast.swap
                            transform: Translate {
                                y: (1 - toast.swap) * 8
                            }
                            layer.enabled: toast.higanbana
                            layer.smooth: true
                            layer.effect: MultiEffect {
                                autoPaddingEnabled: true
                                shadowEnabled: true
                                shadowBlur: 1.0
                                shadowScale: 1.24
                                shadowColor: "#000000"
                                shadowOpacity: 1.0
                                shadowHorizontalOffset: 0
                                shadowVerticalOffset: 0
                            }
                        }
                    }
                }
            }
            }
        }

        Rectangle {
            visible: toast.higanbana
            color: "transparent"
            x: toast.lead < 0.008 ? toast.cardW - 5 : toast.cardW * (1 - toast.lead)
            width: toast.lead < 0.008 ? 5 : toast.cardW * Math.max(0, toast.lead - toast.trail)
            height: parent.height
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop {
                    position: 0.0
                    color: Theme.higanRed
                }
                GradientStop {
                    position: 0.12
                    color: Theme.higanRed
                }
                GradientStop {
                    position: 0.48
                    color: Qt.rgba(Theme.higanRed.r, Theme.higanRed.g, Theme.higanRed.b, 0.42)
                }
                GradientStop {
                    position: 1.0
                    color: Qt.rgba(Theme.higanRed.r, Theme.higanRed.g, Theme.higanRed.b, 0)
                }
            }
        }
    }
}
