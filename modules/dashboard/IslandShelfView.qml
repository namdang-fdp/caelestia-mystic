pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Caelestia.Config
import qs.components
import qs.services

Item {
    id: root

    property bool dropActive
    property bool showImageTools
    readonly property bool exporting: list.exportingCount > 0
    readonly property bool hasFiles: IslandShelf.count > 0
    // Match the formats accepted by shelf_tools.py.
    readonly property bool hasImageFiles: IslandShelf.items.some(file => !file.isDir
        && /\.(png|jpe?g|webp|bmp|gif|tiff?|heic|avif)$/i.test(file.name))
    readonly property int rowHeight: 50
    readonly property color tint: IslandTheme.palette.teal
    signal closeRequested

    implicitHeight: content.implicitHeight
    onHasImageFilesChanged: if (!hasImageFiles) showImageTools = false

    component ShelfAction: IslandButton {
        id: action

        implicitWidth: label.implicitWidth + (icon.visible ? icon.implicitWidth + 5 : 0) + leftPadding + rightPadding
        implicitHeight: 30
        leftPadding: 9
        rightPadding: 9
        Layout.minimumWidth: 0

        background: Rectangle {
            radius: 8
            color: action.checked ? Qt.alpha(root.tint, 0.16)
                : action.down || action.hovered ? IslandTheme.palette.cardHover
                : action.flat ? "transparent" : IslandTheme.palette.card
            border.width: action.activeFocus ? 2 : action.flat ? 0 : 1
            border.color: action.activeFocus ? root.tint : Qt.alpha(IslandTheme.palette.m3onSurface, 0.08)
        }
        contentItem: RowLayout {
            spacing: 5

            SystemIcon {
                id: icon
                visible: !!action.iconName
                symbol: action.iconName
                fontStyle: Tokens.font.icon.small
                color: action.checked ? root.tint : IslandTheme.palette.m3onSurfaceVariant
                opacity: action.enabled ? 1 : 0.5
            }
            IslandText {
                id: label
                Layout.fillWidth: true
                text: action.text
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignHCenter
                font.pixelSize: 12
                font.weight: Font.Medium
                color: action.checked ? root.tint : IslandTheme.palette.m3onSurfaceVariant
                opacity: action.enabled ? 1 : 0.5
            }
        }
    }

    ColumnLayout {
        id: content
        anchors.fill: parent
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Rectangle {
                Layout.preferredWidth: 34
                Layout.preferredHeight: 34
                radius: 10
                color: Qt.alpha(root.tint, 0.14)

                SystemIcon {
                    anchors.centerIn: parent
                    symbol: "inventory_2"
                    color: root.tint
                    fontStyle: Tokens.font.icon.small
                }
            }
            ColumnLayout {
                spacing: 0

                IslandText {
                    text: qsTr("Shelf")
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                    Accessible.role: Accessible.Heading
                }
                IslandText {
                    visible: root.hasFiles
                    text: IslandShelf.count === 1 ? qsTr("1 item") : qsTr("%1 items").arg(IslandShelf.count)
                    color: IslandTheme.palette.m3onSurfaceVariant
                    font.pixelSize: 11
                }
            }
            Item { Layout.fillWidth: true }
            ShelfAction {
                visible: root.hasFiles
                flat: true
                text: qsTr("Clear all")
                Accessible.name: qsTr("Remove all files from Shelf")
                onClicked: IslandShelf.clear()
            }
        }

        Rectangle {
            id: files
            Layout.fillWidth: true
            implicitHeight: root.hasFiles ? Math.min(4, IslandShelf.count) * root.rowHeight + 8 : 112
            radius: 14
            color: root.dropActive ? Qt.alpha(root.tint, 0.13) : IslandTheme.palette.card
            border.width: root.hasFiles && !root.dropActive ? 1 : 0
            border.color: Qt.alpha(IslandTheme.palette.m3onSurface, 0.08)

            ListView {
                id: list
                property int exportingCount
                readonly property bool scrollable: count > 4

                anchors.fill: parent
                anchors.margins: 4
                visible: root.hasFiles
                opacity: root.dropActive ? 0.12 : 1
                clip: true
                acceptedButtons: Qt.NoButton
                boundsBehavior: Flickable.StopAtBounds
                model: ScriptModel { values: IslandShelf.items; objectProp: "path" }
                ScrollBar.vertical: ScrollBar { policy: list.scrollable ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff }

                delegate: IslandShelfFileRow {
                    width: list.width - (list.scrollable ? 10 : 0)
                    height: root.rowHeight
                    onDraggingChanged: list.exportingCount += dragging ? 1 : -1
                    Component.onDestruction: if (dragging) list.exportingCount--
                    onActiveFocusChanged: if (activeFocus) list.positionViewAtIndex(index, ListView.Contain)
                    onOpened: root.closeRequested()
                }
            }

            Shape {
                anchors.fill: parent
                visible: !root.hasFiles || root.dropActive
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeColor: root.dropActive ? root.tint : IslandTheme.palette.m3outlineVariant
                    strokeWidth: 1
                    strokeStyle: ShapePath.DashLine
                    dashPattern: [4, 4]
                    fillColor: "transparent"
                    PathRectangle { x: 0.5; y: 0.5; width: files.width - 1; height: files.height - 1; radius: files.radius }
                }
            }
            ColumnLayout {
                anchors.centerIn: parent
                width: parent.width - 24
                visible: !root.hasFiles || root.dropActive
                spacing: 3

                SystemIcon {
                    Layout.alignment: Qt.AlignHCenter
                    symbol: root.dropActive ? "add" : "move_to_inbox"
                    fontStyle: Tokens.font.icon.medium
                    color: root.tint
                }
                IslandText {
                    Layout.fillWidth: true
                    text: root.dropActive ? qsTr("Release to add files") : qsTr("Drop files here")
                    horizontalAlignment: Text.AlignHCenter
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                }
                IslandText {
                    Layout.fillWidth: true
                    visible: !root.dropActive
                    text: qsTr("Keep files handy to open or drag into another app.")
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    color: IslandTheme.palette.m3onSurfaceVariant
                    font.pixelSize: 12
                }
            }
        }

        RowLayout {
            id: actions
            Layout.fillWidth: true
            visible: root.hasFiles
            spacing: 6

            ShelfAction {
                id: zipAction
                iconName: "folder_zip"
                text: qsTr("Create ZIP")
                enabled: !IslandShelf.toolBusy
                onClicked: IslandShelf.runTool(qsTr("Create ZIP"), ["zip"])
            }
            ShelfAction {
                id: imageAction
                visible: root.hasImageFiles
                iconName: root.showImageTools ? "expand_less" : "expand_more"
                text: qsTr("Image tools")
                checked: root.showImageTools
                onClicked: root.showImageTools = !root.showImageTools
            }
            Item { Layout.fillWidth: true }
            IslandText {
                visible: actions.width >= zipAction.implicitWidth + (imageAction.visible ? imageAction.implicitWidth : 0) + implicitWidth + 24
                text: qsTr("Drag files out")
                color: IslandTheme.palette.m3onSurfaceVariant
                font.pixelSize: 11
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            visible: root.hasImageFiles && root.showImageTools
            spacing: 6

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Repeater {
                    model: [{ name: "PNG", format: "png" }, { name: "JPEG", format: "jpg" }, { name: "WebP", format: "webp" }]

                    ShelfAction {
                        required property var modelData
                        Layout.fillWidth: true
                        text: qsTr("To %1").arg(modelData.name)
                        enabled: !IslandShelf.toolBusy
                        Accessible.name: qsTr("Convert to %1").arg(modelData.name)
                        onClicked: IslandShelf.runTool(Accessible.name, ["convert", modelData.format])
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                ShelfAction {
                    Layout.fillWidth: true
                    text: qsTr("Resize to 1280 px")
                    enabled: !IslandShelf.toolBusy
                    onClicked: IslandShelf.runTool(text, ["resize", "1280"])
                }
                ShelfAction {
                    Layout.fillWidth: true
                    text: qsTr("Images to PDF")
                    enabled: !IslandShelf.toolBusy
                    onClicked: IslandShelf.runTool(text, ["pdf"])
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            visible: root.hasFiles && !!IslandShelf.toolMessage
            spacing: 6

            IslandSpinner { running: IslandShelf.toolBusy }
            SystemIcon {
                visible: !IslandShelf.toolBusy
                symbol: IslandShelf.toolError ? "error" : "check"
                color: IslandShelf.toolError ? IslandTheme.palette.m3error : IslandTheme.palette.success
                fontStyle: Tokens.font.icon.small
            }
            IslandText {
                Layout.fillWidth: true
                text: IslandShelf.toolMessage
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                font.pixelSize: 12
                color: IslandTheme.palette.m3onSurfaceVariant
            }
        }
    }
}
