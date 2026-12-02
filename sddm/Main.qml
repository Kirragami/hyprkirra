import QtQuick 2.15
import "components"

Item {
    id: root

    readonly property color bg: "#070707"
    readonly property color line: "#e6e6e6"
    readonly property color lineDim: "#5a5a5a"
    readonly property color lineFaint: "#2a2a2a"
    readonly property color text: "#f3f3f3"
    readonly property color textDim: "#8a8a8a"
    readonly property color textMute: "#4a4a4a"
    readonly property color warn: "#" + (config.accent || "ff7a18")
    readonly property string fontHud: "Fira Sans"
    readonly property string fontMono: "JetBrainsMono Nerd Font"

    property int userIndex: 0
    property int sessionIndex: 0
    property string secret: ""
    property string note: ""
    property bool busy: false
    property bool caps: false
    property date now: new Date()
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
        if (root.elapsed < start)
            return 0
        const phase = Math.floor((root.elapsed - start) / root.blinkStep)
        if (phase === 1 || phase === 3)
            return 0
        return 1
    }

    readonly property string userName: root.field(userModel, root.userIndex, 257)
    readonly property string userReal: root.field(userModel, root.userIndex, 258)
    readonly property string userIcon: root.field(userModel, root.userIndex, 260)
    readonly property string sessionName: {
        const named = root.field(sessionModel, root.sessionIndex, 260)
        if (named.length && named.indexOf("/") < 0)
            return named
        const file = root.field(sessionModel, root.sessionIndex, 257)
        const base = file.split("/").pop().replace(/\.desktop$/i, "")
        return base.indexOf("/") < 0 && base.length ? base : "SESSION"
    }
    readonly property string shownName: {
        const n = root.userReal.length ? root.userReal : root.userName
        return (n.length ? n : "USER").toUpperCase()
    }
    readonly property bool needsPassword: {
        if (userModel.rowCount() <= 0)
            return true
        const v = userModel.data(userModel.index(root.userIndex, 0), 261)
        return v === undefined || v === null ? true : Boolean(v)
    }
    readonly property string statusLine: {
        if (root.note.length)
            return root.note
        if (root.busy)
            return "CHECKING"
        if (root.caps)
            return "CAPS"
        return "STANDBY"
    }
    readonly property color statusColor: root.note === "DENIED" || root.caps ? root.warn : root.textDim

    function field(model, i, role) {
        const n = model.rowCount()
        if (n <= 0)
            return ""
        const idx = ((i % n) + n) % n
        const v = model.data(model.index(idx, 0), role)
        return v === undefined || v === null ? "" : String(v)
    }

    function cycleUser(dir) {
        const n = userModel.rowCount()
        if (n < 2)
            return
        root.userIndex = (root.userIndex + dir + n) % n
        root.secret = ""
        root.note = ""
    }

    function cycleSession(dir) {
        const n = sessionModel.rowCount()
        if (n < 2)
            return
        root.sessionIndex = (root.sessionIndex + dir + n) % n
    }

    function login() {
        if (root.busy)
            return
        if (!root.userName.length) {
            root.note = "NO USER"
            return
        }
        if (root.needsPassword && !root.secret.length) {
            root.note = "NO KEY"
            return
        }
        root.busy = true
        root.note = ""
        sddm.login(root.userName, root.secret, root.sessionIndex)
    }

    onSecretChanged: {
        if (root.secret.length && (root.note === "NO KEY" || root.note === "DENIED"))
            root.note = ""
        core.syncPins(root.secret.length)
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.note = "DENIED"
            core.verdict(false)
        }
        function onLoginSucceeded() {
            root.note = "OPEN"
            core.verdict(true)
        }
        function onInformationMessage(message) {
            root.busy = false
            root.note = String(message).toUpperCase()
        }
    }

    Component.onCompleted: {
        if (userModel.lastIndex >= 0)
            root.userIndex = userModel.lastIndex
        if (sessionModel.lastIndex >= 0)
            root.sessionIndex = sessionModel.lastIndex
        if (keyboard)
            root.caps = keyboard.capsLock
    }

    onElapsedChanged: {
        if (root.fieldLit || root.elapsed < root.passAt + root.blinkStep * 4)
            return
        root.fieldLit = true
        pass.forceActiveFocus()
    }

    Rectangle {
        anchors.fill: parent
        color: root.bg
        z: -1
    }

    Item {
        id: face

        property var geometry: screenModel.geometry(screenModel.primary)

        x: geometry.x
        y: geometry.y
        width: geometry.width
        height: geometry.height

        Timer {
            interval: 30
            repeat: true
            running: face.width > 8 && root.elapsed < 840
            onTriggered: root.elapsed += 30
        }

        Keys.onPressed: function (event) {
            if (event.key === Qt.Key_CapsLock) {
                root.caps = !root.caps
                event.accepted = true
            }
        }

        Machine {
            id: core
            anchors.centerIn: parent
            width: Math.min(parent.width, parent.height) * 0.64
            height: width
            paused: false
            boot: 1
            liveSig: "101000"
            line: root.line
            lineDim: root.lineDim
            lineFaint: root.lineFaint
            warn: root.warn
            onPinsSettled: {
                if (root.note !== "OPEN") {
                    root.busy = false
                    root.secret = ""
                }
            }
        }

        HudMarks {
            anchors.fill: parent
            stroke: root.lineDim
            opacity: root.blinkIn(root.marksAt)
            visible: opacity > 0
        }

        Column {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: 36
            anchors.rightMargin: 58
            spacing: 1
            opacity: root.blinkIn(root.clockAt)
            visible: opacity > 0

            GlitchText {
                anchors.horizontalCenter: parent.horizontalCenter
                value: "SYS TIME"
                settled: true
                color: root.textMute
                font.family: root.fontHud
                font.pixelSize: 11
                font.letterSpacing: 2.2
                font.bold: true
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDateTime(root.now, "HH:mm:ss")
                color: root.text
                font.family: root.fontMono
                font.pixelSize: 26
                font.bold: true
                font.letterSpacing: 1.5
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDateTime(root.now, "dd · MMM · yyyy").toUpperCase()
                color: root.textDim
                font.family: root.fontMono
                font.pixelSize: 13
                font.letterSpacing: 1.1
            }
        }

        Column {
            id: dock
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: 48
            anchors.bottomMargin: 42
            width: 360
            spacing: 18

            Row {
                anchors.right: parent.right
                anchors.rightMargin: 22
                spacing: 12
                opacity: root.blinkIn(root.nameAt)
                visible: opacity > 0

                HudKey {
                    text: "⟨"
                    font.pixelSize: 16
                    visible: userModel.rowCount() > 1
                    anchors.verticalCenter: parent.verticalCenter
                    onAct: root.cycleUser(-1)
                }

                GlitchText {
                    value: root.shownName
                    settled: true
                    glitchOnChange: true
                    color: root.text
                    font.family: root.fontHud
                    font.pixelSize: 28
                    font.letterSpacing: 2
                    font.bold: true
                    anchors.verticalCenter: parent.verticalCenter
                }

                HudKey {
                    text: "⟩"
                    font.pixelSize: 16
                    visible: userModel.rowCount() > 1
                    anchors.verticalCenter: parent.verticalCenter
                    onAct: root.cycleUser(1)
                }
            }

            Item {
                anchors.right: parent.right
                width: 360
                height: 76
                opacity: root.blinkIn(root.passAt)
                visible: root.elapsed >= root.passAt

                FieldPlate {
                    id: field
                    anchors.fill: parent
                    line: root.line
                    lineDim: root.lineDim
                    lineFaint: root.lineFaint
                    hot: root.warn
                    lit: pass.activeFocus
                    warn: root.note === "DENIED" || root.caps
                }

                TextInput {
                    id: pass
                    x: field.fieldLeft
                    y: field.capY
                    width: parent.width - field.fieldLeft - field.fieldRight
                    height: Math.max(font.pixelSize, field.lineY - field.capY)
                    color: root.text
                    font.family: root.fontMono
                    font.pixelSize: 18
                    font.letterSpacing: 3
                    horizontalAlignment: TextInput.AlignHCenter
                    verticalAlignment: TextInput.AlignTop
                    topPadding: Math.max(0, (height - contentHeight) / 2)
                    leftPadding: 8
                    rightPadding: 8
                    echoMode: root.needsPassword ? TextInput.Password : TextInput.Normal
                    passwordCharacter: "▪"
                    enabled: !root.busy && root.needsPassword
                    selectByMouse: true
                    selectionColor: root.warn
                    selectedTextColor: root.bg
                    clip: true

                    onTextChanged: {
                        if (root.secret !== text)
                            root.secret = text
                    }

                    Connections {
                        target: root
                        function onSecretChanged() {
                            if (pass.text !== root.secret)
                                pass.text = root.secret
                        }
                    }

                    Keys.onPressed: function (event) {
                        if (event.key === Qt.Key_CapsLock) {
                            root.caps = !root.caps
                            event.accepted = true
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            root.login()
                            event.accepted = true
                        } else if (event.key === Qt.Key_Escape) {
                            root.secret = ""
                            root.note = ""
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

            Item {
                width: sleepKey.implicitWidth
                height: sleepKey.implicitHeight
                opacity: root.blinkIn(root.sleepAt)
                visible: opacity > 0
                HudKey {
                    id: sleepKey
                    text: "SLEEP"
                    allowed: sddm.canSuspend
                    onAct: sddm.suspend()
                }
            }
            Item {
                width: rebootKey.implicitWidth
                height: rebootKey.implicitHeight
                opacity: root.blinkIn(root.rebootAt)
                visible: opacity > 0
                HudKey {
                    id: rebootKey
                    text: "REBOOT"
                    allowed: sddm.canReboot
                    onAct: sddm.reboot()
                }
            }
            Item {
                width: powerKey.implicitWidth
                height: powerKey.implicitHeight
                opacity: root.blinkIn(root.powerAt)
                visible: opacity > 0
                HudKey {
                    id: powerKey
                    text: "POWER"
                    allowed: sddm.canPowerOff
                    onAct: sddm.powerOff()
                }
            }
        }
    }
}
