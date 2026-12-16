import QtQuick
import Quickshell.Widgets
import qs.services

// An app icon: the app's real icon when it ships one, else the icon theme's.
// Hidden until AppIcons has looked, so it never flashes the theme's redraw.
Item {
    id: root

    property string name
    property string source: AppIcons.path(name)
    property real implicitSize: 32
    property bool compact

    implicitWidth: implicitSize
    implicitHeight: implicitSize

    IconImage {
        anchors.fill: parent
        // A common optical safe area, without cropping the app's original symbol.
        anchors.margins: ShellGlass.enabled && !root.compact ? Math.round(Math.min(root.width, root.height) * 0.06) : 0
        source: root.source
        opacity: AppIcons.ready ? 1 : 0
        asynchronous: true
        mipmap: true
    }
}
