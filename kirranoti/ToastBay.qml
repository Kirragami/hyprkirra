pragma ComponentBehavior: Bound

import Quickshell.Services.Notifications
import QtQuick

Item {
    id: bay

    readonly property int cardW: 476
    readonly property int cardH: 76
    readonly property int gap: 10
    readonly property int padY: 16
    readonly property int cap: 4
    readonly property int count: live.count
    readonly property int packH: stack.height + bay.padY
    readonly property int bayH: bay.cap * bay.cardH + Math.max(0, bay.cap - 1) * bay.gap + bay.padY

    property var store: ({})
    property int nextSid: 1
    property var waiters: []

    implicitWidth: bay.cardW
    implicitHeight: bay.bayH

    function rewire(sid: string, n: var): void {
        const map = Object.assign({}, bay.store)
        map[String(sid)] = n
        bay.store = map
    }

    function dropSid(sid: string): void {
        const key = String(sid)
        for (let i = 0; i < live.count; i++) {
            if (String(live.get(i).sid) === key) {
                live.remove(i)
                break
            }
        }
        const map = Object.assign({}, bay.store)
        delete map[key]
        bay.store = map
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
        const app = String(n.appName || n.desktopEntry || "")
        const lines = String(n.body || "").replace(/<[^>]+>/g, " ").replace(/\r/g, "").split(/\n+/).map(function (l) {
            return l.replace(/\s+/g, " ").trim()
        }).filter(function (l) {
            return l.length > 0
        })
        let rest = lines.slice()
        if (rest.length >= 2 && bay.isOrigin(rest[0]))
            rest = rest.slice(1)
        if (bay.isOrigin(sum) && rest.length)
            sum = rest[0]
        sum = sum.replace(/\s*\(\d+\)\s*$/, "").trim().toLowerCase()
        const cut = sum.search(/\s*[:—–]\s+\S/)
        if (cut > 0 && cut <= 42)
            sum = sum.slice(0, cut).trim()
        return sum
    }

    function isOrigin(s: string): bool {
        const t = String(s || "").trim()
        if (!t.length)
            return false
        if (/^https?:\/\//i.test(t))
            return true
        if (/^[a-z0-9][a-z0-9-]*(\.[a-z0-9-]+)+(:\d+)?$/i.test(t))
            return true
        return false
    }

    function isCli(n: var): bool {
        const a = bay.appKey(n)
        return a === "" || a === "notify-send" || a === "notify_send" || a === "libnotify" || a === "gdbus"
    }

    function isChat(n: var): bool {
        if (!n)
            return false
        const blob = String(n.appName || "") + " " + String(n.desktopEntry || "") + " " + bay.appKey(n)
        if (/discord|teams|slack|telegram|signal|whatsapp/i.test(blob))
            return true
        return /^chrome-/.test(String(n.desktopEntry || "").toLowerCase())
    }

    function sameAppSummary(a: var, b: var): bool {
        if (!a || !b)
            return false
        if (bay.isCli(a) || bay.isCli(b))
            return false
        if (bay.appKey(a) !== bay.appKey(b))
            return false
        if (bay.isChat(a) || bay.isChat(b))
            return true
        const title = bay.titleKey(b)
        if (!title.length || bay.titleKey(a) !== title)
            return false
        return true
    }

    function cardOf(sid: string): var {
        const key = String(sid)
        for (let i = 0; i < stack.children.length; i++) {
            const card = stack.children[i]
            if (card && String(card.sid || "") === key)
                return card
        }
        return null
    }

    function ingest(n: var): void {
        if (!n)
            return
        for (let i = 0; i < live.count; i++) {
            const sid = String(live.get(i).sid)
            const card = bay.cardOf(sid)
            if (card && card.matches && card.matches(n)) {
                card.replaceWith(n)
                return
            }
            const cur = (card && card.pending) ? card.pending : bay.store[sid]
            if (!bay.sameAppSummary(cur, n))
                continue
            if (card && card.replaceWith) {
                card.replaceWith(n)
                return
            }
            if (cur && cur !== n)
                cur.tracked = false
            n.tracked = true
            bay.rewire(sid, n)
            return
        }
        const sid = String(bay.nextSid++)
        bay.rewire(sid, n)
        live.insert(0, {
            sid: sid
        })
        bay.trim()
    }

    function coalesce(): void {
        for (let i = 0; i < live.count; i++) {
            const keepSid = String(live.get(i).sid)
            const keep = bay.store[keepSid]
            const card = bay.cardOf(keepSid)
            let j = i + 1
            while (j < live.count) {
                const extraSid = String(live.get(j).sid)
                const extra = bay.store[extraSid]
                if (!bay.sameAppSummary(keep, extra) && !(card && card.pending && bay.sameAppSummary(card.pending, extra))) {
                    j++
                    continue
                }
                if (card && card.replaceWith)
                    card.replaceWith(extra)
                bay.dropSid(extraSid)
            }
        }
    }

    function armIngest(n: var): void {
        const next = bay.waiters.slice()
        next.push({
            n: n,
            tries: 0
        })
        bay.waiters = next
        arm.restart()
    }

    function pumpWaiters(): void {
        const keep = []
        const ready = []
        for (let i = 0; i < bay.waiters.length; i++) {
            const w = bay.waiters[i]
            const n = w.n
            const tries = w.tries + 1
            if (bay.titleKey(n).length || tries >= 12)
                ready.push(n)
            else
                keep.push({
                    n: n,
                    tries: tries
                })
        }
        bay.waiters = keep
        for (let i = 0; i < ready.length; i++)
            bay.ingest(ready[i])
        bay.coalesce()
        if (bay.waiters.length)
            arm.restart()
    }

    function trim(): void {
        while (live.count > bay.cap) {
            const sid = String(live.get(live.count - 1).sid)
            bay.dropSid(sid)
        }
    }

    ListModel {
        id: live
    }

    NotificationServer {
        id: server
        keepOnReload: true
        actionsSupported: true
        bodySupported: true
        bodyMarkupSupported: false
        imageSupported: true
        persistenceSupported: true

        onNotification: n => {
            if (n.lastGeneration)
                return
            n.tracked = true
            bay.armIngest(n)
        }
    }

    Timer {
        id: arm
        interval: 40
        onTriggered: bay.pumpWaiters()
    }

    Column {
        id: stack
        x: 0
        y: 8
        width: bay.cardW
        spacing: bay.gap

        Repeater {
            model: live

            Toast {
                id: card
                required property string sid

                notif: bay.store[sid]

                onHide: card.leave()
                onDone: bay.dropSid(card.sid)
                onSwapCommitted: n => bay.rewire(card.sid, n)
                onSumRawChanged: bay.coalesce()
                onBodyRawChanged: bay.coalesce()
            }
        }
    }
}
