pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import qs.services

Item {
    id: root
    property real radius: height / 2
    property bool critical
    readonly property real ear: Math.max(0, Math.min(radius * .7, height - radius, 22))
    readonly property real corner: Math.min(radius, width / 2, height)
    property int material: height > 115 ? ShellGlass.Regular : ShellGlass.Clear
    readonly property real density: ShellGlass.density(material)
    readonly property color bodyColour: ShellGlass.enabled ? ShellGlass.face(ShellGlass.bottom, false, density) : IslandTheme.palette.m3surfaceContainer
    readonly property color topColour: ShellGlass.enabled ? ShellGlass.face(ShellGlass.top, false, density) : "#1b1b1e"

    RectangularShadow {
        anchors.fill: parent
        radius: root.radius
        blur: 34
        spread: -12
        offset.y: 14
        color: Qt.alpha("black", ShellGlass.enabled ? .22 : .9)
    }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            // Light from above: the body is a touch lighter at the top and settles to the surface colour.
            // The gradient lives in the shape itself so it follows the ears and corners exactly.
            fillGradient: LinearGradient {
                x1: 0; y1: 0
                x2: 0; y2: Math.min(root.height, 110)
                GradientStop { position: 0; color: root.topColour }
                GradientStop { position: 1; color: root.bodyColour }
            }
            strokeColor: root.critical ? Qt.alpha(IslandTheme.palette.m3error, .55) : "transparent"
            strokeWidth: root.critical ? 1 : 0
            startX: -root.ear; startY: 0
            PathLine { x: root.width + root.ear; y: 0 }
            PathArc { x: root.width; y: root.ear; radiusX: root.ear; radiusY: root.ear; direction: PathArc.Counterclockwise }
            PathLine { x: root.width; y: root.height - root.corner }
            PathArc { x: root.width - root.corner; y: root.height; radiusX: root.corner; radiusY: root.corner }
            PathLine { x: root.corner; y: root.height }
            PathArc { x: 0; y: root.height - root.corner; radiusX: root.corner; radiusY: root.corner }
            PathLine { x: 0; y: root.ear }
            PathArc { x: -root.ear; y: 0; radiusX: root.ear; radiusY: root.ear; direction: PathArc.Counterclockwise }
        }
        // A hairline along the sides and bottom only: the top edge sits on the screen edge and the ears
        // blend into it, so stroking them would draw a bright line across the top.
        ShapePath {
            fillColor: "transparent"
            strokeColor: root.critical ? "transparent" : ShellGlass.enabled ? ShellGlass.rim : "#1cffffff"
            strokeWidth: 1
            startX: root.width; startY: root.ear
            PathLine { x: root.width; y: root.height - root.corner }
            PathArc { x: root.width - root.corner; y: root.height; radiusX: root.corner; radiusY: root.corner }
            PathLine { x: root.corner; y: root.height }
            PathArc { x: 0; y: root.height - root.corner; radiusX: root.corner; radiusY: root.corner }
            PathLine { x: 0; y: root.ear }
        }
    }
}
