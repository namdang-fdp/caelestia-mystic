pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.services

Item {
    id: root

    property real radius: height / 2
    property bool highlighted
    property bool focused
    property bool light
    property bool paintFace: true
    property int material: ShellGlass.Clear
    property real density: ShellGlass.density(material)
    readonly property color faceTop: light ? highlighted ? ShellGlass.lightHighlight : ShellGlass.lightTop : highlighted ? ShellGlass.highlight : ShellGlass.top
    readonly property color faceBottom: light ? ShellGlass.lightBottom : ShellGlass.bottom

    function roundedOutline(inset: real): string {
        const left = inset;
        const top = inset;
        const right = width - inset;
        const bottom = height - inset;
        const curve = Math.max(0, Math.min(radius, width / 2, height / 2) - inset);
        return `M ${left + curve} ${top}
            H ${right - curve} A ${curve} ${curve} 0 0 1 ${right} ${top + curve}
            V ${bottom - curve} A ${curve} ${curve} 0 0 1 ${right - curve} ${bottom}
            H ${left + curve} A ${curve} ${curve} 0 0 1 ${left} ${bottom - curve}
            V ${top + curve} A ${curve} ${curve} 0 0 1 ${left + curve} ${top} Z`;
    }

    Rectangle {
        anchors.fill: parent
        visible: root.paintFace
        radius: root.radius
        gradient: Gradient {
            GradientStop { position: 0; color: ShellGlass.face(root.faceTop, root.light, root.density) }
            GradientStop { position: 1; color: ShellGlass.face(root.faceBottom, root.light, root.density) }
        }
    }

    Shape {
        anchors.fill: parent
        visible: width > 2 && height > 2
        opacity: root.material === ShellGlass.Clear ? 1 : root.material === ShellGlass.Regular ? 0.7 : 0.46
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: -1
            fillRule: ShapePath.OddEvenFill
            fillGradient: LinearGradient {
                x1: 0
                y1: 0
                x2: root.width * 0.77
                y2: root.height
                GradientStop { position: 0; color: ShellGlass.rimLight }
                GradientStop { position: 0.28; color: ShellGlass.rim }
                GradientStop { position: 0.56; color: "#29ffffff" }
                GradientStop { position: 0.83; color: ShellGlass.rimShade }
                GradientStop { position: 1; color: ShellGlass.rimLight }
            }

            PathSvg { path: `${root.roundedOutline(0)} ${root.roundedOutline(1)}` }
        }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        visible: root.focused
        radius: Math.max(0, root.radius - 2)
        color: "transparent"
        border.width: 2
        border.color: IslandTheme.palette.focus
    }
}
