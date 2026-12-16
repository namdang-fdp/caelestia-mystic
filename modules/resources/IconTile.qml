import QtQuick
import qs.components
import qs.services

// A tinted glyph on a quiet rounded square.
Rectangle {
    id: root

    property string icon
    property color tint: ResourcesTheme.blue

    implicitWidth: 22
    implicitHeight: 22
    radius: ResourcesTheme.radiusControl
    color: Qt.alpha(tint, 0.16)

    MaterialIcon {
        anchors.centerIn: parent
        text: root.icon
        color: root.tint
        fill: 0
        fontStyle.pointSize: 11
    }
}
