pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.components.misc
import qs.services

Scope {
    id: root

    property string screenName
    property string query
    readonly property bool visible: screenName !== ""

    function show(text = ""): void {
        query = text;
        screenName = Hypr.focusedMonitor?.name ?? Quickshell.screens[0]?.name ?? "";
    }

    function close(): void {
        screenName = "";
        query = "";
    }

    function toggle(): void {
        if (visible) close();
        else show();
    }

    Variants {
        model: Screens.screens

        SpotlightWindow {
            required property ShellScreen modelData
            screen: modelData
            displayName: modelData?.name ?? ""
            spotlight: root
        }
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "spotlight"
        description: "Toggle Caelestia Spotlight"
        onPressed: root.toggle()
    }

    // A bare modifier binding is dispatched on release by Hyprland.
    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "spotlightTap"
        description: "Toggle Caelestia Spotlight on key release"
        onReleased: root.toggle()
    }

    IpcHandler {
        target: "spotlight"
        function toggle(): void { root.toggle(); }
        function open(): void { root.show(); }
        function search(query: string): void { root.show(query); }
        function close(): void { root.close(); }
        function status(): string { return JSON.stringify({ open: root.visible }); }
    }
}
