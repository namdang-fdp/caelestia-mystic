pragma Singleton

import QtQuick
import Quickshell

// Monochrome, caelestia-style: every surface and label is a tone of the wallpaper palette, and
// the single accent (m3primary) marks only what is on. Warm/hot stay semantic.
Singleton {
    readonly property var p: Colours.palette

    // Surfaces
    readonly property color surface: p.m3surface
    readonly property color card: Qt.alpha(p.m3surfaceContainerHigh, 0.72)
    readonly property color track: p.m3surfaceContainerHighest
    readonly property color hover: Qt.alpha(p.m3onSurface, 0.06)
    readonly property color border: Qt.alpha(p.m3outlineVariant, 0.6)
    readonly property color separator: Qt.alpha(p.m3outlineVariant, 0.5)

    // Glass panel fill (the backdrop blur comes from the caelestia-drawers Hyprland layer rule).
    readonly property real glassAlpha: 0.78
    readonly property color glass: Qt.alpha(p.m3surface, glassAlpha)
    readonly property color glassHighlight: Qt.alpha(p.m3onSurface, 0.04)

    // Labels
    readonly property color text: p.m3onSurface
    readonly property color textDim: p.m3onSurfaceVariant
    readonly property color textTertiary: p.m3outline

    // The one accent and its ink
    readonly property color accent: p.m3primary
    readonly property color onAccent: p.m3onPrimary

    // Legacy tints, folded into the palette so older tabs stay monochrome
    readonly property color blue: p.m3primary
    readonly property color ok: p.m3onSurfaceVariant
    readonly property color warm: "#FF9F0A"
    readonly property color hot: p.m3error
    readonly property color purple: p.m3tertiary
    readonly property color teal: p.m3secondary

    // Colour for a ResourceLogic.severity() level.
    function tone(level: string): color {
        return level === "hot" ? hot : level === "warm" ? warm : ok;
    }

    readonly property int radius: 12
    readonly property int radiusCard: 10
    readonly property int radiusControl: 6
    readonly property string uiFont: "Inter Variable"
    readonly property string numFont: "Inter Variable"
}
