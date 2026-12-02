import Quickshell
import Quickshell.Wayland
import QtQuick
import "components"
import "svc"

WlSessionLockSurface {
    id: pane

    color: "#070707"

    readonly property color line: "#e6e6e6"
    readonly property color lineDim: "#5a5a5a"
    readonly property color lineFaint: "#2a2a2a"
    readonly property color text: "#f3f3f3"
    readonly property color textDim: "#8a8a8a"
    readonly property color textMute: "#4a4a4a"
    readonly property string fontHud: "Fira Sans"
    readonly property string fontMono: "JetBrainsMono Nerd Font"

    property date now: new Date()
    property bool coverArmed: false
    property int elapsed: 0
    property bool fieldLit: false
    readonly property int blinkStep: 60

    readonly property int marksAt: Math.floor(Math.random() * 561)
    readonly property int clockAt: Math.floor(Math.random() * 561)
    readonly property int nameAt: Math.floor(Math.random() * 561)
    readonly property int passAt: Math.floor(Math.random() * 561)
    readonly property int sleepAt: Math.floor(Math.random() * 561)
    readonly property int rebootAt: Math.floor(Math.random() * 561)
    readonly property int powerAt: Math.floor(Math.random() * 561)

    function blinkIn(start) {
        if (pane.elapsed < start)
            return 0
        const phase = Math.floor((pane.elapsed - start) / pane.blinkStep)
        if (phase === 1 || phase === 3)
            return 0
        return 1
    }

    function armCover(): void {
        if (pane.coverArmed || !pane.visible || pane.width < 8 || pane.height < 8)
            return
        pane.coverArmed = true
        coverHold.start()
    }

    function pushSecret(next) {
        if (Gate.secret === next)
            return
        Gate.secret = next
        if (next.length && (Gate.note === "NO KEY" || Gate.note === "DENIED"))
            Gate.note = ""
        core.syncPins(next.length)
    }

    Component.onCompleted: pane.armCover()

    onElapsedChanged: {
        if (pane.fieldLit || pane.elapsed < pane.passAt + pane.blinkStep * 4)
            return
        pane.fieldLit = true
        if (Gate.secure)
            pass.forceActiveFocus()
    }

    onVisibleChanged: pane.armCover()
    onWidthChanged: pane.armCover()
    onHeightChanged: pane.armCover()

    Timer {
        id: coverHold
        interval: 50
        onTriggered: Gate.shown = true
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: pane.now = new Date()
    }

    Connections {
        target: Gate
        function onVerdict(ok) {
            core.verdict(ok)
        }
        function onSecretChanged() {
            if (pass.text !== Gate.secret)
                pass.text = Gate.secret
            core.syncPins(Gate.secret.length)
        }
        function onSecureChanged() {
            if (Gate.secure)
                pass.forceActiveFocus()
        }
        function onNoteChanged() {
            if (Gate.note !== "DENIED")
                return
            Qt.callLater(function () {
                if (Gate.secure)
                    pass.forceActiveFocus()
            })
        }
    }

    Timer {
        interval: 30
        repeat: true
        running: pane.elapsed < 840
        onTriggered: pane.elapsed += 30
    }

    Machine {
        id: core
        anchors.centerIn: parent
        width: Math.min(pane.width, pane.height) * 0.64
        height: width
        paused: false
        boot: 1
        revealTick: 51
        waitPose: Gate.skip
        liveSig: "101000"
        line: pane.line
        lineDim: pane.lineDim
        lineFaint: pane.lineFaint
        warn: Gate.warn
        Component.onCompleted: applyPose(Gate.pose)
        Connections {
            target: Gate
            function onPoseChanged() {
                applyPose(Gate.pose)
            }
        }
        onPinsSettled: {
            if (Gate.note === "OPEN")
                markHome.start()
            else
                Gate.busy = false
        }

        NumberAnimation {
            id: markHome
            target: core
            property: "markBlend"
            to: 0
            duration: 480
            easing.type: Easing.OutCubic
            onFinished: {
                Gate.pose = core.poseJson()
                Gate.leave()
            }
        }
    }

    Item {
        anchors.fill: parent

    HudMarks {
        anchors.fill: parent
        stroke: pane.lineDim
        opacity: pane.blinkIn(pane.marksAt)
        visible: opacity > 0
    }

    Column {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 36
        anchors.rightMargin: 58
        spacing: 1
        opacity: pane.blinkIn(pane.clockAt)
        visible: opacity > 0

        GlitchText {
            anchors.horizontalCenter: parent.horizontalCenter
            value: "SYS TIME"
            settled: true
            color: pane.textMute
            font.family: pane.fontHud
            font.pixelSize: 11
            font.letterSpacing: 2.2
            font.bold: true
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(pane.now, "HH:mm:ss")
            color: pane.text
            font.family: pane.fontMono
            font.pixelSize: 26
            font.bold: true
            font.letterSpacing: 1.5
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(pane.now, "dd · MMM · yyyy").toUpperCase()
            color: pane.textDim
            font.family: pane.fontMono
            font.pixelSize: 13
            font.letterSpacing: 1.1
        }
    }

    Column {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: 48
        anchors.bottomMargin: 42
        width: 360
        spacing: 18

        GlitchText {
            anchors.right: parent.right
            anchors.rightMargin: 22
            value: Gate.shownName
            settled: true
            opacity: pane.blinkIn(pane.nameAt)
            visible: opacity > 0
            color: pane.text
            font.family: pane.fontHud
            font.pixelSize: 28
            font.letterSpacing: 2
            font.bold: true
        }

        Item {
            anchors.right: parent.right
            width: 360
            height: 76
            opacity: pane.blinkIn(pane.passAt)
            visible: pane.elapsed >= pane.passAt

            FieldPlate {
                id: field
                anchors.fill: parent
                line: pane.line
                lineDim: pane.lineDim
                lineFaint: pane.lineFaint
                hot: Gate.warn
                lit: pass.activeFocus
                warn: Gate.note === "DENIED" || Gate.caps
            }

            TextInput {
                id: pass
                x: field.fieldLeft
                y: field.capY
                width: parent.width - field.fieldLeft - field.fieldRight
                height: Math.max(font.pixelSize, field.lineY - field.capY)
                color: pane.text
                font.family: pane.fontMono
                font.pixelSize: 18
                font.letterSpacing: 3
                horizontalAlignment: TextInput.AlignHCenter
                verticalAlignment: TextInput.AlignTop
                topPadding: Math.max(0, (height - contentHeight) / 2)
                leftPadding: 8
                rightPadding: 8
                echoMode: TextInput.Password
                passwordCharacter: "▪"
                enabled: !Gate.busy && Gate.secure
                selectByMouse: true
                selectionColor: Gate.warn
                selectedTextColor: "#070707"
                clip: true

                onTextChanged: pane.pushSecret(text)

                Keys.onPressed: function (event) {
                    if (event.key === Qt.Key_CapsLock) {
                        Gate.caps = !Gate.caps
                        event.accepted = true
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        Gate.submitRequested()
                        event.accepted = true
                    } else if (event.key === Qt.Key_Escape) {
                        Gate.secret = ""
                        Gate.note = ""
                        event.accepted = true
                    }
                }
            }
        }
    }

    Row {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.leftMargin: 40
        anchors.bottomMargin: 36
        spacing: 28

        HudKey {
            text: "SLEEP"
            opacity: pane.blinkIn(pane.sleepAt)
            visible: opacity > 0
            onAct: Quickshell.execDetached(["systemctl", "suspend"])
        }
        HudKey {
            text: "REBOOT"
            opacity: pane.blinkIn(pane.rebootAt)
            visible: opacity > 0
            onAct: Quickshell.execDetached(["systemctl", "reboot"])
        }
        HudKey {
            text: "POWER"
            opacity: pane.blinkIn(pane.powerAt)
            visible: opacity > 0
            onAct: Quickshell.execDetached(["systemctl", "poweroff"])
        }
    }
}
}
