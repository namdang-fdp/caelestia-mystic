import QtQuick
import QtQuick.Controls
import QtQuick.Templates as T
import Caelestia.Config
import qs.components
import qs.services

T.Button {
    id: root
    property string iconName
    property bool accent
    property color accentColour: IslandTheme.palette.accent
    property color accentText: "#ffffff"
    implicitWidth: contentItem.implicitWidth + leftPadding + rightPadding
    implicitHeight: 36
    leftPadding: 12
    rightPadding: 12
    focusPolicy: Qt.StrongFocus
    Accessible.name: text || iconName
    ToolTip.visible: hovered && !text && !!Accessible.name
    ToolTip.text: Accessible.name
    ToolTip.delay: 600
    HoverHandler { cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor }
    background: Rectangle {
        radius: height / 2
        color: root.accent ? root.accentColour : root.checked || root.hovered || root.down ? IslandTheme.palette.m3surfaceContainerHighest : "transparent"
        opacity: root.enabled ? 1 : 0.4
        border.width: root.activeFocus ? 2 : 0
        border.color: IslandTheme.palette.m3secondary
        Behavior on color { ColorAnimation { duration: 140 * Tokens.anim.durations.scale } }
    }
    contentItem: Item {
        implicitWidth: content.implicitWidth
        implicitHeight: content.implicitHeight

        Row {
            id: content
            x: root.text ? 0 : (parent.width - width) / 2
            anchors.verticalCenter: parent.verticalCenter
            spacing: root.iconName && root.text ? 6 : 0

            SystemIcon {
                anchors.verticalCenter: parent.verticalCenter
                visible: !!root.iconName
                symbol: root.iconName
                fill: root.checked || root.accent ? 1 : 0
                color: root.accent ? root.accentText : root.checked ? IslandTheme.palette.m3onSurface : IslandTheme.palette.m3onSurfaceVariant
                fontStyle: Tokens.font.icon.small
                opacity: root.enabled ? 1 : 0.4
            }
            IslandText {
                anchors.verticalCenter: parent.verticalCenter
                visible: !!root.text
                text: root.text
                color: root.accent ? root.accentText : root.checked ? IslandTheme.palette.m3onSurface : IslandTheme.palette.m3onSurfaceVariant
                islandFont: Tokens.font.label.medium
                opacity: root.enabled ? 1 : 0.4
            }
        }
    }
}
