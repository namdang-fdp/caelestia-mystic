pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Resolves an app's real icon (hicolor/pixmaps) before the active icon theme, so
// apps the theme redraws keep their own icon and the dock does not mix styles.
// Anything the app did not ship falls back to the theme.
Singleton {
    id: root

    property var originals: ({})
    property bool ready

    function path(name: string): string {
        if (!name) return Quickshell.iconPath("", "image-missing");
        const own = name.startsWith("/") ? "" : originals[name];
        return own ? `file://${own}` : Quickshell.iconPath(name, "image-missing");
    }

    Process {
        running: true
        command: ["python3", `${Quickshell.shellDir}/assets/original_icons.py`]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.originals = JSON.parse(text);
                } catch (e) {
                    console.warn("AppIcons: could not read original icons:", e);
                }
                root.ready = true;
            }
        }
    }
}
