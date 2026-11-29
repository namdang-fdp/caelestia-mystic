pragma Singleton

import QtQuick
import Quickshell
import qs.services
import "../modules/switcher/helpers/SwitcherLogic.js" as Logic

// Alt+Tab. Hyprland forwards Tab, Shift+Tab, Alt+` and the release of Alt as global shortcuts. A quick
// tap keeps the old behaviour (focus the next window in the workspace); holding Alt, or tapping Tab
// again, opens the app switcher over every workspace, and releasing Alt focuses the chosen window.
Singleton {
    id: root

    property var state: Logic.initial()
    // Frozen when the gesture starts so the list does not reshuffle while it is on screen.
    property var apps: []

    readonly property bool open: state.mode === "open"
    readonly property int index: state.index
    readonly property int windowIndex: state.windowIndex
    readonly property var selectedApp: apps[state.index] ?? null
    readonly property var selectedWindow: selectedApp?.windows[Math.min(state.windowIndex, selectedApp.windows.length - 1)] ?? null
    readonly property real holdDelay: 220
    property string pendingFocus

    function snapshot(): var {
        const windows = [];
        for (const t of Hypr.toplevels.values) {
            if (!t || t.lastIpcObject.mapped === false || t.lastIpcObject.hidden) continue;
            const cls = Dock.classOf(t);
            if (!cls) continue;
            windows.push({
                address: t.address,
                appKey: Dock.keyFor(t) || cls,
                appClass: cls,
                title: t.title || "",
                workspace: t.workspace?.name ?? "",
                workspaceId: t.workspace?.id ?? 0,
                history: t.lastIpcObject.focusHistoryID ?? 999
            });
        }
        return Logic.groupApps(windows).map(app => {
            const entry = DesktopEntries.heuristicLookup(app.windows[0].appClass);
            return {
                key: app.key,
                name: entry?.name || app.windows[0].appClass,
                icon: Quickshell.iconPath(entry?.icon || app.windows[0].appClass.toLowerCase(), "image-missing"),
                windows: app.windows
            };
        });
    }

    function tab(direction: int): void {
        if (state.mode === "idle") {
            apps = snapshot();
            holdTimer.restart();
        }
        state = Logic.tab(state, direction, apps.length);
        if (state.mode === "open") holdTimer.stop();
    }

    function nextWindow(direction: int): void {
        if (state.mode === "idle") return;
        if (state.mode === "pending") {
            holdTimer.stop();
            state = Logic.hold(state, apps.length);
        }
        state = Logic.nextWindow(state, selectedApp?.windows.length ?? 1, direction);
    }

    function move(delta: int): void {
        state = Logic.move(state, delta, apps.length);
    }

    function select(index: int): void {
        state = Logic.select(state, index);
    }

    function release(): void {
        const result = Logic.release(state);
        holdTimer.stop();
        const target = selectedWindow;
        state = result.state;
        if (result.effect === "quick") {
            Hypr.dispatch(Hypr.usingLua ? `hl.dsp.window.cycle_next({ next = ${result.dir > 0} })` : `cyclenext${result.dir > 0 ? "" : " prev"}`);
        } else if (result.effect === "commit" && target) {
            // Focusing by address also switches to the window's workspace. The switcher holds exclusive
            // keyboard focus until it is hidden, and Hyprland ignores focus changes while it does.
            pendingFocus = `address:0x${target.address}`;
            focusTimer.restart();
        }
    }

    function cancel(): void {
        holdTimer.stop();
        state = Logic.initial();
    }

    Timer {
        id: focusTimer
        interval: 90
        onTriggered: Hypr.dispatch(Hypr.usingLua ? `hl.dsp.focus({ window = "${root.pendingFocus}" })` : `focuswindow ${root.pendingFocus}`)
    }

    Timer {
        id: holdTimer
        interval: root.holdDelay
        onTriggered: root.state = Logic.hold(root.state, root.apps.length)
    }
}
