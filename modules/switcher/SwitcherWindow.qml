pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.components.containers
import qs.services

// The Alt+Tab app switcher: a frosted bar of app icons with a live preview of the selected window above it.
// The backdrop blur comes from a Hyprland layer rule for the caelestia-switcher namespace; keep the fills
// above its ignore_alpha (0.3) and avoid shadows, which the compositor would blur into a halo.
StyledWindow {
    id: root

    readonly property bool shown: Switcher.open && Hypr.focusedMonitor?.name === screen.name
    // A spring, so it opens with a little life and closes without lingering.
    property real progress: shown ? 1 : 0
    property real fade: shown ? 1 : 0
    readonly property real tile: 56
    readonly property real gap: 6
    readonly property real barPad: 10
    readonly property real maxBarWidth: Math.max(tile, screen.width - 120)
    readonly property real barWidth: Math.min(maxBarWidth, Switcher.apps.length * tile + Math.max(0, Switcher.apps.length - 1) * gap + barPad * 2)
    readonly property real previewHeight: 186
    readonly property color material: "#7316181e"
    readonly property color edge: "#2effffff"

    name: "switcher"
    visible: shown || (IslandTools.reduceMotion ? fade : progress) > 0.01
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    implicitWidth: Math.max(barWidth, 300) + 40
    implicitHeight: previewHeight + 10 + tile + barPad * 2 + 40

    Behavior on progress {
        enabled: !IslandTools.reduceMotion
        SpringAnimation {
            spring: 4
            damping: root.shown ? 0.5 : 0.8
            epsilon: 0.004
        }
    }
    Behavior on fade { enabled: IslandTools.reduceMotion; NumberAnimation { duration: 100 } }

    onShownChanged: if (shown) keys.forceActiveFocus()

    FocusScope {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Left) Switcher.move(-1);
            else if (event.key === Qt.Key_Right) Switcher.move(1);
            else if (event.key === Qt.Key_Escape) Switcher.cancel();
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) Switcher.release();
            else return;
            event.accepted = true;
        }
        // The shell holds the keyboard while the switcher is up, so it also sees Alt go up.
        Keys.onReleased: event => {
            if (event.key === Qt.Key_Alt) {
                Switcher.release();
                event.accepted = true;
            }
        }

        Item {
            id: content
            anchors.centerIn: parent
            width: Math.max(root.barWidth, 300)
            height: root.previewHeight + 10 + bar.height
            opacity: IslandTools.reduceMotion ? root.fade : Math.min(1, root.progress * 1.4)
            scale: IslandTools.reduceMotion ? 1 : 0.95 + 0.05 * Math.min(1.15, root.progress)
            transformOrigin: Item.Center

            // Live preview of the selected window, centred above the bar.
            Item {
                id: preview
                readonly property var win: Switcher.selectedWindow
                readonly property var toplevel: win ? IslandWorkspaces.windowFor(win.address) : null
                readonly property var size: toplevel?.lastIpcObject.size ?? [16, 10]
                readonly property real aspect: Math.max(0.5, Math.min(2.4, size[0] / Math.max(1, size[1])))
                readonly property real shotHeight: Math.min(root.previewHeight - 42, 250 / aspect)
                readonly property real shotWidth: shotHeight * aspect
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                width: Math.max(200, shotWidth + 20)
                height: root.previewHeight
                visible: !!win

                GlassPanel {
                    id: card
                    anchors.fill: parent
                    radius: 20
                    lightGlass: false
                    glassDensity: 0.08
                    solidColor: root.material
                    solidBorder: root.edge

                    Row {
                        id: header
                        x: 12; y: 9
                        width: parent.width - 24
                        height: 20
                        spacing: 7
                        AppIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 16; height: 16
                            name: Switcher.selectedApp?.icon ?? ""
                            compact: true
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: Switcher.selectedApp?.name ?? ""
                            color: "#ffffff"
                            font.family: IslandTheme.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.max(0, header.width - 150)
                            text: preview.win?.title ?? ""
                            color: "#b3ffffff"
                            font.family: IslandTheme.fontFamily
                            font.pixelSize: 11
                            elide: Text.ElideRight
                        }
                    }
                    Text {
                        anchors { right: parent.right; rightMargin: 12; top: parent.top; topMargin: 12 }
                        readonly property int count: Switcher.selectedApp?.windows.length ?? 0
                        text: count > 1 ? `${Math.min(Switcher.windowIndex, count - 1) + 1} / ${count}  ·  Alt+\`` : ""
                        color: "#80ffffff"
                        font.family: IslandTheme.fontFamily
                        font.pixelSize: 10
                    }
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 34
                        width: preview.shotWidth
                        height: preview.shotHeight
                        radius: 8
                        color: "#33000000"
                        clip: true
                        Loader {
                            anchors.fill: parent
                            active: root.shown && !!preview.toplevel?.wayland
                            sourceComponent: ScreencopyView {
                                captureSource: preview.toplevel?.wayland ?? null
                                live: true
                            }
                        }
                    }
                }
            }

            // The bar of apps.
            Item {
                id: bar
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                width: root.barWidth
                height: root.tile + root.barPad * 2

                GlassPanel {
                    anchors.fill: parent
                    radius: 24
                    lightGlass: false
                    solidColor: root.material
                    solidBorder: root.edge
                }
                Row {
                    anchors.centerIn: parent
                    spacing: root.gap
                    Repeater {
                        model: Switcher.apps
                        Item {
                            id: slot
                            required property var modelData
                            required property int index
                            readonly property bool selected: Switcher.index === index
                            width: root.tile
                            height: root.tile

                            Rectangle {
                                anchors.fill: parent
                                radius: 16
                                color: slot.selected ? "#33ffffff" : "transparent"
                                border.width: slot.selected ? 1 : 0
                                border.color: "#40ffffff"
                                Behavior on color { ColorAnimation { duration: 90 } }
                            }
                            AppIcon {
                                anchors.centerIn: parent
                                width: 40; height: 40
                                name: slot.modelData.icon
                                scale: slot.selected && !IslandTools.reduceMotion ? 1.06 : 1
                                Behavior on scale { SpringAnimation { spring: 5; damping: 0.5; epsilon: 0.002 } }
                            }
                            Rectangle {
                                visible: slot.modelData.windows.length > 1
                                anchors { right: parent.right; bottom: parent.bottom; rightMargin: 4; bottomMargin: 4 }
                                width: 15; height: 15; radius: 8
                                color: IslandTheme.palette.accent
                                Text {
                                    anchors.centerIn: parent
                                    text: slot.modelData.windows.length
                                    color: "#ffffff"
                                    font.family: IslandTheme.fontFamily
                                    font.pixelSize: 9
                                    font.weight: Font.Bold
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: Switcher.select(slot.index)
                                onClicked: {
                                    Switcher.select(slot.index);
                                    Switcher.release();
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
