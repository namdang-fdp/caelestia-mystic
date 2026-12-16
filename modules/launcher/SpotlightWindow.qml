pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Caelestia.Config
import qs.components
import qs.components.containers
import qs.modules.dashboard
import qs.modules.launcher.services
import qs.services

// Search and open apps. The layer surface and the result delegates are created
// once and never resized/rebuilt while typing: only the panel inside the surface
// changes height and the delegates swap their entry. Resizing the surface or
// rebuilding the list on every keystroke is what made typing stutter.
StyledWindow {
    id: root

    readonly property int rowHeight: 46
    readonly property int padding: 14
    readonly property int fieldHeight: 36
    readonly property int maxRows: Math.max(1, Math.min(7, Math.floor((screen.height - margins.top - 148) / rowHeight)))

    required property Spotlight spotlight
    required property string displayName
    readonly property bool showing: spotlight.screenName === displayName
    readonly property var rows: showing ? Apps.search(spotlight.query.trim()).slice(0, maxRows) : []
    property int selected: 0

    name: "spotlight"
    visible: showing
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: showing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    anchors.top: true
    margins.top: Math.round(screen.height * 0.18)
    implicitWidth: Math.max(180, Math.min(628, screen.width - 28))
    // Fixed at the largest size the panel can reach; the empty part is click-through.
    implicitHeight: padding * 2 + fieldHeight + 8 + maxRows * rowHeight
    mask: Region { item: panel }

    onShowingChanged: if (showing) Qt.callLater(() => field.forceActiveFocus())
    onRowsChanged: selected = 0

    function accept(entry: var): void {
        if (!entry) return;
        spotlight.close();
        Apps.launch(entry);
    }

    HyprlandFocusGrab {
        // Let the layer receive keyboard focus first so Hyprland updates the input method.
        active: root.showing && (field.Window.window?.active ?? false)
        windows: [root]
        onCleared: Qt.callLater(() => { if (root.showing) root.spotlight.close(); })
    }

    Connections {
        target: field.Window.window
        function onActiveChanged(): void {
            if (root.showing && target.active) field.forceActiveFocus();
        }
    }

    GlassPanel {
        id: panel

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: body.implicitHeight + root.padding * 2
        radius: 26
        material: ShellGlass.Frosted
        lightGlass: false
        solidColor: "#ff19202a"
        solidBorder: "#3cffffff"

        ColumnLayout {
            id: body
            anchors.fill: parent
            anchors.margins: root.padding
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: root.fieldHeight
                spacing: 8
                SystemIcon { symbol: "search"; color: "#d9ffffff"; fontStyle: Tokens.font.icon.medium }
                TextField {
                    id: field
                    Layout.fillWidth: true
                    padding: 0
                    focus: true
                    background: null
                    text: root.spotlight.query
                    onTextEdited: root.spotlight.query = text
                    color: "white"
                    placeholderTextColor: "#b8ffffff"
                    placeholderText: qsTr("Search apps")
                    font.family: IslandTheme.fontFamily
                    font.pixelSize: 20
                    selectByMouse: true
                    Accessible.name: placeholderText
                    onAccepted: root.accept(root.rows[root.selected])
                    Keys.onEscapePressed: root.spotlight.close()
                    Keys.onUpPressed: root.selected = Math.max(0, root.selected - 1)
                    Keys.onDownPressed: root.selected = Math.max(0, Math.min(root.rows.length - 1, root.selected + 1))
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Repeater {
                    model: root.maxRows

                    delegate: Item {
                        id: result

                        required property int index
                        readonly property var entry: root.rows[index] ?? null
                        readonly property bool selected: root.selected === index

                        Layout.fillWidth: true
                        Layout.preferredHeight: root.rowHeight
                        visible: !!entry
                        Accessible.role: Accessible.ListItem
                        Accessible.name: entry?.name ?? ""

                        Rectangle {
                            anchors.fill: parent
                            anchors.topMargin: 3
                            anchors.bottomMargin: 3
                            radius: 12
                            color: result.selected ? "#355c8ab7" : hover.containsMouse ? "#22ffffff" : "transparent"
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            spacing: 10

                            AppIcon {
                                implicitSize: 32
                                name: result.entry?.icon ?? ""
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                IslandText {
                                    Layout.fillWidth: true
                                    text: result.entry?.name ?? ""
                                    font.pixelSize: 14
                                    font.weight: Font.Medium
                                    elide: Text.ElideRight
                                }
                                IslandText {
                                    Layout.fillWidth: true
                                    visible: !!text
                                    text: result.entry?.genericName || result.entry?.comment || ""
                                    font.pixelSize: 11
                                    color: "#bfffffff"
                                    elide: Text.ElideRight
                                }
                            }
                            SystemIcon { visible: result.selected; symbol: "keyboard_return"; color: "#bfffffff" }
                        }

                        MouseArea {
                            id: hover
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.accept(result.entry)
                        }
                    }
                }
            }

            IslandText {
                Layout.fillWidth: true
                visible: !root.rows.length
                text: qsTr("No results")
                color: "#c7ffffff"
                font.pixelSize: 13
            }
        }
    }
}
