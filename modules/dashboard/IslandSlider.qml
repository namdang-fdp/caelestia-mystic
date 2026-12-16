import QtQuick
import Caelestia.Config
import QtQuick.Templates as T
import qs.components
import qs.services

T.Slider {
    id: root
    property string iconName
    property string label
    property bool compact: false
    property bool glassTrack: false
    implicitWidth: 180
    implicitHeight: compact ? 6 : 32
    from: 0
    to: 1
    stepSize: 0.01
    wheelEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.name: label
    background: Rectangle {
        x: root.glassTrack ? root.leftPadding : 0
        y: root.glassTrack ? (root.height - height) / 2 : 0
        width: root.glassTrack ? root.availableWidth : root.width
        height: root.glassTrack ? 5 : root.height
        radius: height / 2
        color: root.glassTrack ? "#45ffffff" : IslandTheme.palette.track
        border.width: root.activeFocus ? 2 : 0
        border.color: IslandTheme.palette.focus
        Rectangle {
            height: parent.height
            width: parent.width * root.visualPosition
            radius: parent.radius
            color: root.enabled ? IslandTheme.palette.trackFill : IslandTheme.palette.trackDisabled
        }
        SystemIcon {
            visible: !root.compact && !!root.iconName
            anchors.left: parent.left
            anchors.leftMargin: root.glassTrack ? -24 : 11
            anchors.verticalCenter: parent.verticalCenter
            anchors.alignWhenCentered: false
            // The rasterized sun sits one pixel low beside the thin track.
            anchors.verticalCenterOffset: root.glassTrack && root.iconName === "brightness_6" ? -1 : 0
            symbol: root.iconName
            color: !root.glassTrack && root.visualPosition > .14 ? IslandTheme.palette.trackFillText : IslandTheme.palette.trackFill
            fontStyle: Tokens.font.icon.small
        }
    }
    leftPadding: glassTrack ? 24 : 0
    handle: Item { implicitWidth: 0; implicitHeight: 0 }
    HoverHandler { cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor }
}
