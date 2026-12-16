pragma Singleton

import QtQuick
import Quickshell
import qs.services

Singleton {
    enum Material { Clear, Regular, Frosted }

    readonly property bool enabled: IslandTools.glass
    readonly property real alphaCutoff: 0.38

    readonly property color top: "#70141c26"
    readonly property color bottom: "#80101820"
    readonly property color highlight: "#9416212e"
    readonly property color lightTop: "#9edce8f2"
    readonly property color lightBottom: "#afc9daea"
    readonly property color lightHighlight: "#c5eaf2fa"
    readonly property color rim: "#44f0f7ff"
    readonly property color rimLight: "#a8ffffff"
    readonly property color rimShade: "#3d9fcaff"

    function density(material: int): real {
        if (material === ShellGlass.Frosted) return 0.24;
        if (material === ShellGlass.Regular) return 0.13;
        return 0;
    }

    function face(tint: color, light: bool, density: real): color {
        const luminance = Colours.wallLuminance;
        const shade = light ? (0.42 - luminance) * 0.32 : (luminance - 0.55) * 0.38;
        return Qt.alpha(tint, Math.min(0.94, tint.a + density + Math.max(0, Math.min(0.16, shade))));
    }
}
