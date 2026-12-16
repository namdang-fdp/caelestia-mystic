import QtQuick
import qs.services

StyledRect {
    id: root

    property bool glass: ShellGlass.enabled
    property bool lightGlass: Colours.light
    property int material: ShellGlass.Regular
    property real glassDensity: ShellGlass.density(material)
    property color solidColor: Colours.tPalette.m3surface
    property color solidBorder: Qt.alpha(Colours.palette.m3outlineVariant, 0.48)

    color: glass ? "transparent" : solidColor
    border.width: glass ? 0 : 1
    border.color: solidBorder

    Loader {
        anchors.fill: parent
        z: -1
        active: root.glass
        sourceComponent: GlassSurface {
            radius: root.radius
            density: root.glassDensity
            material: root.material
            light: root.lightGlass
        }
    }
}
