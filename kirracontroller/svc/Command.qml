pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import QtQuick

Singleton {
    id: cmd

    property bool armed: false
    property bool flying: false
    property string mode: ""

    signal power()
    signal search()
    signal close()
    signal lock()
    signal park()
    signal posePull()
    signal recall(string pose)
    signal depart()

    property string pose: ""

    function callPower(): void {
        if (cmd.armed && cmd.mode === "power") {
            cmd.dismiss()
            return
        }
        cmd.mode = "power"
        cmd.armed = true
        cmd.power()
    }

    function callSearch(): void {
        if (cmd.armed && cmd.mode === "search") {
            cmd.dismiss()
            return
        }
        cmd.mode = "search"
        cmd.armed = true
        cmd.search()
    }

    function dismiss(): void {
        if (!cmd.armed)
            return
        cmd.armed = false
        cmd.mode = ""
        cmd.close()
    }

    function callLock(): void {
        if (cmd.flying)
            return
        cmd.lock()
    }

    function beginFlight(): bool {
        if (cmd.flying)
            return false
        cmd.flying = true
        return true
    }

    function callPark(): void {
        cmd.flying = false
        cmd.park()
    }

    function takeRecall(pose: string): string {
        cmd.flying = true
        cmd.recall(pose)
        return "ok"
    }

    function callDepart(): void {
        cmd.depart()
    }

    function takePose(): string {
        cmd.pose = ""
        cmd.posePull()
        return cmd.pose
    }
}
