pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.containers
import qs.services
import qs.modules.nexus

VerticalFadeFlickable {
    id: root

    required property NexusState nState

    topMargin: Tokens.padding.large
    bottomMargin: Tokens.padding.large
    contentHeight: content.implicitHeight

    TapHandler {
        onTapped: root.focus = true
    }

    ColumnLayout {
        id: content

        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Tokens.spacing.extraSmall

        Repeater {
            id: list

            model: PageRegistry.pages

            ColumnLayout {
                id: item

                required property var modelData
                required property int index

                readonly property bool isCurrentPage: index === root.nState.currentPageIdx
                readonly property bool isCategoryStart: index === 0 || PageRegistry.pages[index - 1].category !== modelData.category
                readonly property string header: ({ appearance: qsTr("Look"), connectivity: qsTr("Connect"), shell: qsTr("Shell") })[modelData.category] ?? ""

                Layout.fillWidth: true
                Layout.topMargin: index !== 0 && isCategoryStart ? Tokens.spacing.large : 0
                spacing: Tokens.spacing.extraSmall

                // Group header: quiet, small, only at the start of a group.
                StyledText {
                    visible: item.isCategoryStart && item.header !== ""
                    Layout.leftMargin: Tokens.padding.large
                    Layout.bottomMargin: Tokens.spacing.extraSmall
                    text: item.header
                    color: Colours.palette.m3outline
                    font: Tokens.font.label.medium
                }

                // Monochrome pill: only the current page takes the accent.
                StyledRect {
                    Layout.fillWidth: true
                    implicitHeight: 44
                    radius: Tokens.rounding.full
                    color: item.isCurrentPage ? Colours.palette.m3primary : "transparent"

                    Behavior on color {
                        CAnim {}
                    }

                    StateLayer {
                        anchors.fill: parent
                        radius: parent.radius
                        color: item.isCurrentPage ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        onClicked: root.nState.currentPageIdx = item.index
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Tokens.padding.large
                        anchors.rightMargin: Tokens.padding.large
                        spacing: Tokens.spacing.medium

                        MaterialIcon {
                            text: item.modelData.icon
                            color: item.isCurrentPage ? Colours.palette.m3onPrimary : Colours.palette.m3onSurfaceVariant
                            fontStyle: Tokens.font.icon.medium
                            fill: item.isCurrentPage && !item.modelData.noFill ? 1 : 0
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: item.modelData.label
                            color: item.isCurrentPage ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                            font: Tokens.font.body.medium
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }
    }

    component RadiusBehavior: Behavior {
        Anim {
            type: Anim.DefaultEffects
        }
    }
}
