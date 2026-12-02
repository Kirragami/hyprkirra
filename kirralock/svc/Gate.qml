pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import QtQuick

QtObject {
    id: gate

    signal verdict(bool ok)
    signal submitRequested()
    signal leave()

    property string user: ""
    property string secret: ""
    property string note: ""
    property bool busy: false
    property bool caps: false
    property bool done: false
    property bool secure: false
    property bool skip: String(Quickshell.env("KIRRA_LOCK_HELD") || "") === "1"
    property bool seal: false
    property bool covered: false
    property bool shown: false
    property bool dialReady: false
    property real morph: 0
    property real glitch: 0
    property string pose: ""

    function noteDial(): void {
        if (gate.dialReady)
            return
        gate.dialReady = true
    }

    readonly property string shownName: (gate.user.length ? gate.user : "USER").toUpperCase()
    readonly property color warn: "#ff7a18"
}
