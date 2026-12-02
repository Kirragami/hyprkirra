import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import Quickshell.Wayland
import QtQuick
import "svc"

ShellRoot {
    id: root

    property bool held: false
    property bool ending: false
    property bool opening: false
    property bool parked: false

    function parkUnder(): void {
        if (root.parked || !session.locked || !Gate.shown)
            return
        root.parked = true
        root.tellController("park")
    }

    function shutdown(): void {
        if (root.ending)
            return
        root.ending = true
        root.tellController("park")
        Qt.quit()
        forceEnd.start()
    }

    function beginOpen(): void {
        if (root.opening || root.ending)
            return
        root.opening = true
        const home = String(Quickshell.env("HOME") || "")
        recallPull.command = [
            "qs", "-p", home + "/Projects/hyprkirra/kirracontroller",
            "ipc", "call", "kirracontroller", "recall", Gate.pose
        ]
        leaveWatch.start()
        recallPull.running = true
    }

    function finishOpen(): void {
        if (root.ending)
            return
        root.ending = true
        leaveWatch.stop()
        Gate.done = true
        departWait.start()
    }

    function tellController(verb: string): void {
        const home = String(Quickshell.env("HOME") || "")
        Quickshell.execDetached([
            "qs", "-p", home + "/Projects/hyprkirra/kirracontroller",
            "ipc", "call", "kirracontroller", verb
        ])
    }

    PamContext {
        id: pam
        config: "hyprlock"

        onResponseRequiredChanged: {
            if (!pam.responseRequired)
                return
            const reply = pam.responseVisible ? pam.user : Gate.secret
            Qt.callLater(function () {
                if (pam.responseRequired)
                    pam.respond(reply)
            })
        }

        onCompleted: function (result) {
            Gate.busy = false
            if (result === PamResult.Success) {
                Gate.note = "OPEN"
                Gate.verdict(true)
            } else {
                Gate.note = "DENIED"
                Gate.verdict(false)
                Gate.secret = ""
            }
        }

        onError: function (error) {
            Gate.busy = false
            Gate.note = "DENIED"
            Gate.verdict(false)
            Gate.secret = ""
        }
    }

    function submit(): void {
        if (Gate.busy || Gate.done || root.opening || !Gate.secure)
            return
        if (!Gate.secret.length) {
            Gate.note = "NO KEY"
            return
        }
        Gate.busy = true
        Gate.note = ""
        if (!pam.start()) {
            Gate.busy = false
            Gate.note = "DENIED"
            Gate.secret = ""
        }
    }

    Component.onCompleted: {
        pam.user = String(Quickshell.env("USER") || "")
        Gate.user = pam.user
        if (Gate.skip)
            posePull.running = true
    }

    Process {
        id: posePull
        command: ["qs", "-p", Quickshell.env("HOME") + "/Projects/hyprkirra/kirracontroller", "ipc", "call", "kirracontroller", "pose"]
        running: false
        stdout: StdioCollector {
            id: poseOut
            waitForEnd: true
            onStreamFinished: root.takePose(poseOut.text)
        }
        stderr: StdioCollector {}
    }

    function takePose(raw: string): void {
        if (Gate.seal)
            return
        let text = String(raw || "").trim()
        if (text.charAt(0) === "\"") {
            try {
                const unwrapped = JSON.parse(text)
                if (typeof unwrapped === "string")
                    text = unwrapped
            } catch (e) {
            }
        }
        if (text.charAt(0) === "{")
            Gate.pose = text
        Gate.seal = true
    }

    Timer {
        interval: 700
        running: Gate.skip && !Gate.seal
        onTriggered: root.takePose("")
    }

    Connections {
        target: Gate
        function onDialReadyChanged() {
            if (Gate.dialReady)
                morphWait.start()
        }
    }

    Timer {
        id: morphWait
        interval: 160
        onTriggered: morphIn.start()
    }

    NumberAnimation {
        id: morphIn
        target: Gate
        property: "morph"
        from: 0
        to: 1
        duration: 480
        easing.type: Easing.OutCubic
        onFinished: glitchIn.start()
    }

    NumberAnimation {
        id: glitchIn
        target: Gate
        property: "glitch"
        from: 0
        to: 1
        duration: 1100
        easing.type: Easing.InCubic
        onFinished: Gate.seal = true
    }

    Timer {
        interval: 7000
        running: !Gate.seal
        onTriggered: Gate.seal = true
    }

    Shroud {}

    Connections {
        target: Gate
        function onSubmitRequested() {
            root.submit()
        }
        function onDoneChanged() {
            if (Gate.done && !root.opening)
                root.shutdown()
        }
        function onShownChanged() {
            root.parkUnder()
        }
        function onLeave() {
            root.beginOpen()
        }
    }

    Process {
        id: recallPull
        running: false
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: root.finishOpen()
        }
        stderr: StdioCollector {}
    }

    Timer {
        id: leaveWatch
        interval: 1500
        onTriggered: {
            if (root.ending)
                return
            root.ending = true
            root.tellController("park")
            Gate.done = true
            Qt.quit()
            forceEnd.start()
        }
    }

    Timer {
        id: departWait
        interval: 40
        onTriggered: {
            root.tellController("depart")
            Qt.quit()
            forceEnd.start()
        }
    }

    Timer {
        id: forceEnd
        interval: 200
        onTriggered: Quickshell.execDetached(["kill", String(Quickshell.processId)])
    }

    WlSessionLock {
        id: session
        locked: Gate.seal && !Gate.done

        surface: Component {
            LockSurface {}
        }

        onLockStateChanged: {
            Gate.secure = session.secure
            if (session.locked) {
                root.held = true
                Gate.covered = true
                root.parkUnder()
                return
            }
            if (root.held && !root.opening)
                root.shutdown()
        }

        onSecureStateChanged: Gate.secure = session.secure
    }

    Timer {
        interval: 3000
        running: Gate.seal && !root.held
        onTriggered: {
            if (!root.held)
                root.shutdown()
        }
    }
}
