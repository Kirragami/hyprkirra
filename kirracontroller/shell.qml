import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import "svc"

ShellRoot {
    IpcHandler {
        target: "kirracontroller"
        function power(): void {
            Command.callPower()
        }
        function search(): void {
            Command.callSearch()
        }
        function close(): void {
            Command.dismiss()
        }
        function lock(): void {
            Command.callLock()
        }
        function park(): void {
            Command.callPark()
        }
        function recall(pose: string): string {
            return Command.takeRecall(pose)
        }
        function depart(): void {
            Command.callDepart()
        }
        function pose(): string {
            return Command.takePose()
        }
        function isOpen(): bool {
            return Command.armed
        }
    }

    Variants {
        model: Quickshell.screens

        Scope {
            id: session
            required property var modelData

            readonly property bool onFocusedMonitor: {
                const mon = Hyprland.focusedMonitor
                if (!mon)
                    return true
                const hit = Hyprland.monitorFor(session.modelData)
                return !!(hit && hit.id === mon.id)
            }

            CoverWatch {
                id: cover
                screen: session.modelData
            }

            PanelWindow {
                id: pane
                screen: session.modelData
                visible: true
                color: "transparent"
                anchors.left: true
                anchors.right: true
                anchors.top: true
                anchors.bottom: true
                exclusiveZone: -1
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.namespace: "kirractrl"
                WlrLayershell.layer: bay.lifted ? WlrLayer.Overlay : WlrLayer.Bottom
                WlrLayershell.keyboardFocus: bay.lifted && !bay.returning ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

                mask: bay.lifted && !bay.returning ? hitMask : passMask

                Region {
                    id: passMask
                }

                Region {
                    id: hitMask
                    item: pane.contentItem
                }

                Shortcut {
                    sequence: "Escape"
                    enabled: bay.lifted && !bay.seizing
                    onActivated: Command.dismiss()
                }

                Shortcut {
                    sequence: "Up"
                    enabled: bay.lifted && (bay.mode === "power" || bay.mode === "search")
                    onActivated: bay.pick(1)
                }

                Shortcut {
                    sequence: "Down"
                    enabled: bay.lifted && (bay.mode === "power" || bay.mode === "search")
                    onActivated: bay.pick(-1)
                }

                Shortcut {
                    sequence: "Return"
                    enabled: bay.lifted && (bay.mode === "power" || bay.mode === "search")
                    onActivated: bay.confirm()
                }

                Shortcut {
                    sequence: "Enter"
                    enabled: bay.lifted && (bay.mode === "power" || bay.mode === "search")
                    onActivated: bay.confirm()
                }

                Shortcut {
                    sequence: "Space"
                    enabled: bay.lifted && bay.mode === "power"
                    onActivated: bay.confirm()
                }

                Connections {
                    target: Command
                    function onPower() {
                        if (session.onFocusedMonitor)
                            bay.wakePower()
                    }
                    function onSearch() {
                        if (session.onFocusedMonitor)
                            bay.wakeSearch()
                    }
                    function onClose() {
                        bay.sleep()
                    }
                    function onLock() {
                        if (session.onFocusedMonitor)
                            bay.seize()
                    }
                    function onPark() {
                        if (bay.seizing)
                            bay.park()
                    }
                    function onRecall(pose: string) {
                        if (session.onFocusedMonitor)
                            bay.recall(pose)
                    }
                    function onDepart() {
                        if (bay.seizing)
                            bay.depart()
                    }
                    function onPosePull() {
                        if (bay.seizing)
                            bay.capturePose()
                    }
                }

                CtrlBay {
                    id: bay
                    paused: cover.paused
                }
            }
        }
    }
}
