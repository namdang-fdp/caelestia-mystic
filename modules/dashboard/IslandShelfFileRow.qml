pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import Caelestia.Config
import qs.components
import qs.services
import "helpers/ActivityLogic.js" as Logic

FocusScope {
    id: root

    required property var modelData
    required property int index
    readonly property bool dragging: drag.active || file.nativeDragActive
    readonly property string kind: Logic.fileKind(modelData.name, modelData.isDir)
    readonly property bool image: /^(PNG|JPE?G|WEBP|GIF|BMP|AVIF|SVG)$/.test(kind)
    readonly property string subtitle: modelData.isDir ? qsTr("Folder")
        : [kind === "File" ? qsTr("File") : kind, Logic.formatBytes(modelData.size)].filter(Boolean).join(" · ")
    signal opened

    function open(): void {
        IslandShelf.open(modelData.path);
        opened();
    }

    Rectangle {
        anchors.fill: parent
        radius: 10
        color: tap.pressed ? IslandTheme.palette.cardHover
            : rowHover.hovered || root.activeFocus ? IslandTheme.palette.card : "transparent"
        border.width: file.activeFocus ? 2 : 0
        border.color: IslandTheme.palette.teal
    }

    HoverHandler { id: rowHover }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 5
        spacing: 4

        Item {
            id: file
            property url dragImage
            property bool nativeDragActive

            Layout.fillWidth: true
            Layout.fillHeight: true
            activeFocusOnTab: true
            Accessible.role: Accessible.Button
            Accessible.name: root.modelData.name
            Accessible.description: root.subtitle
            Accessible.onPressAction: root.open()
            Keys.onReturnPressed: root.open()
            Keys.onEnterPressed: root.open()
            Keys.onSpacePressed: root.open()

            Drag.dragType: Drag.Automatic
            Drag.supportedActions: Qt.CopyAction
            Drag.mimeData: ({ "text/uri-list": IslandShelf.url(root.modelData.path) + "\r\n" })
            Drag.imageSource: dragImage
            Drag.hotSpot: Qt.point(18, height / 2)
            Drag.active: drag.active
            // Wayland can release the handler's grab before the native drop finishes.
            Drag.onDragStarted: nativeDragActive = true
            Drag.onDragFinished: nativeDragActive = false

            DragHandler { id: drag; target: null }
            HoverHandler {
                cursorShape: Qt.PointingHandCursor
                onHoveredChanged: if (hovered && !file.dragImage.toString()) {
                    file.grabToImage(result => file.dragImage = result.url);
                }
            }
            TapHandler { id: tap; onTapped: root.open() }

            RowLayout {
                anchors.fill: parent
                spacing: 10

                ClippingRectangle {
                    Layout.preferredWidth: 34
                    Layout.preferredHeight: 34
                    radius: 8
                    color: Qt.alpha(IslandTheme.palette.teal, 0.10)

                    SystemIcon {
                        anchors.centerIn: parent
                        visible: thumbnail.status !== Image.Ready
                        symbol: root.modelData.isDir ? "folder" : root.image ? "image" : root.kind === "PDF" ? "picture_as_pdf" : "description"
                        fontStyle: Tokens.font.icon.small
                        color: IslandTheme.palette.teal
                    }
                    Image {
                        id: thumbnail
                        anchors.fill: parent
                        source: root.image ? IslandShelf.url(root.modelData.path) : ""
                        sourceSize: Qt.size(68, 68)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        visible: status === Image.Ready
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    IslandText {
                        Layout.fillWidth: true
                        text: root.modelData.name
                        elide: Text.ElideMiddle
                        font.pixelSize: 13
                        font.weight: Font.Medium
                    }
                    IslandText {
                        Layout.fillWidth: true
                        text: root.subtitle
                        elide: Text.ElideRight
                        color: IslandTheme.palette.m3onSurfaceVariant
                        font.pixelSize: 11
                    }
                }
            }
        }

        IslandButton {
            iconName: "close"
            implicitWidth: 30
            implicitHeight: 30
            leftPadding: 0
            rightPadding: 0
            opacity: rowHover.hovered || activeFocus ? 1 : 0
            Accessible.name: qsTr("Remove %1 from Shelf").arg(root.modelData.name)
            onClicked: IslandShelf.remove(root.modelData.path)
        }
    }
}
