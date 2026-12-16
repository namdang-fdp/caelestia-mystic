pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Widgets
import Caelestia.Config
import qs.components
import qs.services

ColumnLayout {
    id: root
    required property ShellScreen screen
    property bool glass
    property string displayName: ""
    readonly property var monitor: Brightness.getMonitor(displayName) ?? Brightness.monitors.find(m => m.isInternal) ?? Brightness.getMonitorForScreen(screen)
    function nextDisplay(): void {
        const available = Brightness.monitors.filter(m => m.supported);
        const index = available.indexOf(monitor);
        if (available.length) displayName = available[(index + 1) % available.length].modelData.name;
    }
    function displayLabel(): string {
        return monitor?.isInternal ? qsTr("Built-in") : monitor?.modelData.model || monitor?.modelData.name || qsTr("Display");
    }
    onMonitorChanged: monitor?.initBrightness()
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var player: IslandAudio.player ?? Players.active
    readonly property bool dragging: displaySlider.pressed || soundSlider.pressed
    signal pageRequested(string page)
    signal detailRequested(string section)
    signal focusRequested
    signal audioRequested(bool input)
    signal closeRequested
    spacing: glass ? 11 : 16
    Component.onCompleted: { Nmcli.getWirelessInterfaces(() => {}); monitor?.initBrightness(); }
    function tileFor(section: string): Item {
        return section === "wifi" ? wifiTile : section === "bluetooth" ? bluetoothTile : null;
    }
    Item {
        id: status
        Layout.fillWidth: true
        Layout.preferredHeight: stacked ? dateButton.implicitHeight + batteryButton.implicitHeight + 8 : root.glass ? 32 : 22
        readonly property bool stacked: width < dateButton.implicitWidth + 2 * (batteryButton.implicitWidth + 8)
        StatusButton {
            id: dateButton
            objectName: "islandDateButton"
            x: (status.width - width) / 2
            y: status.stacked ? 0 : (status.height - height) / 2
            width: Math.min(implicitWidth, status.width)
            height: implicitHeight
            Accessible.name: qsTr("Open calendar and system information")
            onClicked: root.pageRequested("info")
            contentItem: Row {
                spacing: 7
                IslandText { id: clock; text: Time.timeStr; font.pixelSize: 13; font.weight: Font.DemiBold }
                IslandText { text: Time.format("ddd, MMM d"); font.pixelSize: 11; color: root.secondaryColor; anchors.baseline: clock.baseline }
            }
        }
        StatusButton {
            id: batteryButton
            x: status.stacked ? (status.width - width) / 2 : status.width - width
            y: status.stacked ? dateButton.height + 8 : (status.height - height) / 2
            width: implicitWidth
            height: implicitHeight
            Accessible.name: qsTr("Battery and power information")
            onClicked: root.pageRequested("info")
            contentItem: IslandBattery { color: "transparent"; implicitHeight: 22 }
        }
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        ConnectionCard {
            id: wifiTile
            title: "Wi-Fi"; iconName: Nmcli.wifiEnabled ? "wifi" : "wifi_off"
            detail: !Nmcli.wifiEnabled ? qsTr("Off") : Nmcli.active?.ssid || Nmcli.wirelessInterfaces.find(i => Nmcli.isConnectedState(i.state))?.connection || qsTr("Not connected")
            checked: Nmcli.wifiEnabled
            onClicked: root.detailRequested("wifi")
            onToggleRequested: Nmcli.toggleWifi(() => {})
        }
        ConnectionCard {
            id: bluetoothTile
            title: "Bluetooth"; iconName: "bluetooth"
            detail: !root.adapter ? qsTr("No adapter") : !root.adapter.enabled ? qsTr("Off") : root.adapter.devices.values.find(d => d.connected)?.name || qsTr("On")
            checked: root.adapter?.enabled ?? false
            toggleEnabled: !!root.adapter
            onClicked: root.detailRequested("bluetooth")
            onToggleRequested: if (root.adapter) root.adapter.enabled = !root.adapter.enabled
        }
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        ConnectionCard {
            title: qsTr("Focus")
            detail: IslandTools.presenting ? qsTr("Presenting") : Notifs.dnd ? qsTr("Quiet") : qsTr("Off")
            iconName: "do_not_disturb_on"
            checked: Notifs.dnd
            onClicked: root.focusRequested()
            onToggleRequested: Notifs.dnd = !Notifs.dnd
        }
        ConnectionCard {
            visible: Config.dashboard.showMedia
            title: root.player?.trackTitle || qsTr("Now Playing")
            detail: root.player?.trackArtist || (root.player ? Players.getIdentity(root.player) : qsTr("Nothing playing"))
            toggleName: root.player?.isPlaying ? qsTr("Pause playback") : qsTr("Start playback")
            artwork: Players.getArtUrl(root.player)
            iconName: root.player?.isPlaying ? "pause" : "play_arrow"
            checked: root.player?.isPlaying ?? false
            toggleEnabled: root.player?.canTogglePlaying ?? false
            onClicked: root.pageRequested("media")
            onToggleRequested: root.player?.togglePlaying()
        }
    }
    SliderGroup {
        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            IslandText { text: qsTr("Display"); font.pixelSize: 11; color: root.secondaryColor }
            IslandButton {
                implicitHeight: 18; leftPadding: 4; rightPadding: 4
                Accessible.name: qsTr("Change display, currently %1").arg(root.displayLabel())
                onClicked: root.nextDisplay()
                contentItem: IslandText { text: root.displayLabel() + " ›"; font.pixelSize: 11; color: root.secondaryColor }
            }
            Item { Layout.fillWidth: true }
            IslandText { text: root.monitor?.supported ? `${Math.round((root.monitor?.brightness ?? 0) * 100)}%` : "—"; font.pixelSize: 11; color: root.secondaryColor }
        }
        IslandSlider {
            id: displaySlider
            Layout.fillWidth: true
            glassTrack: root.glass
            label: qsTr("Brightness"); iconName: "brightness_6"
            value: root.monitor?.brightness ?? 0
            enabled: root.monitor?.supported ?? false
            onMoved: root.monitor?.setBrightness(value)
        }
        IslandText { Layout.fillWidth: true; visible: !!root.monitor?.lastError; text: root.monitor?.lastError ?? ""; font.pixelSize: 10; color: IslandTheme.palette.m3error; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight }
    }
    SliderGroup {
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            IslandText { text: qsTr("Sound"); font.pixelSize: 11; color: root.secondaryColor }
            IslandButton {
                objectName: "islandOutputPicker"
                Layout.fillWidth: true
                implicitHeight: 24; leftPadding: 4; rightPadding: 4
                Accessible.name: qsTr("Choose audio output, currently %1").arg(Audio.sink?.description || qsTr("No device"))
                onClicked: root.audioRequested(false)
                contentItem: RowLayout {
                    spacing: 4
                    IslandText { Layout.fillWidth: true; text: Audio.sink?.nickname || Audio.sink?.description || qsTr("Choose output"); font.pixelSize: 11; color: root.secondaryColor; elide: Text.ElideRight }
                    IslandText { text: "›"; font.pixelSize: 14; color: IslandTheme.palette.m3outline }
                }
            }
            IslandText { text: Audio.muted ? qsTr("Muted") : `${Math.round(Audio.volume * 100)}%`; font.pixelSize: 11; color: root.secondaryColor }
        }
        IslandSlider {
            id: soundSlider
            Layout.fillWidth: true
            glassTrack: root.glass
            label: qsTr("Volume"); iconName: Audio.muted ? "volume_off" : "volume_up"
            value: Audio.volume; to: 1
            enabled: !!Audio.sink?.audio
            onMoved: Audio.setVolume(value)
        }
    }
    StatusButton {
        objectName: "islandInputPicker"
        Layout.fillWidth: true
        implicitHeight: root.glass ? 36 : 28
        leftPadding: root.glass ? 12 : 4
        rightPadding: leftPadding
        Accessible.name: qsTr("Choose microphone, currently %1, %2").arg(Audio.source?.description || qsTr("No device")).arg(Audio.sourceMuted ? qsTr("muted") : qsTr("unmuted"))
        onClicked: root.audioRequested(true)
        contentItem: RowLayout {
            spacing: 8
            SystemIcon { symbol: Audio.sourceMuted ? "mic_off" : "mic"; fontStyle: Tokens.font.icon.small; color: root.secondaryColor }
            IslandText { text: qsTr("Microphone"); font.pixelSize: 11; color: root.secondaryColor }
            IslandText { Layout.fillWidth: true; text: Audio.source?.nickname || Audio.source?.description || qsTr("Choose input"); font.pixelSize: 11; color: root.secondaryColor; elide: Text.ElideRight }
            IslandText { visible: Audio.sourceMuted; text: qsTr("Muted"); font.pixelSize: 11; color: IslandTheme.palette.m3onSurfaceVariant }
            IslandText { text: "›"; font.pixelSize: 14; color: IslandTheme.palette.m3outline }
        }
    }
    StatusButton {
        Layout.fillWidth: true
        visible: Recorder.running
        text: Recorder.paused ? qsTr("Recording paused") : qsTr("Screen recording")
        iconName: "fiber_manual_record"
        implicitHeight: 28
        onClicked: root.pageRequested("recording")
    }

    readonly property color secondaryColor: IslandTheme.palette.m3onSurfaceVariant

    component StatusButton: IslandButton {
        id: button
        implicitHeight: root.glass ? 32 : 24
        leftPadding: root.glass ? 12 : 0
        rightPadding: leftPadding
        background: Item {
            Rectangle {
                anchors.fill: parent
                visible: !root.glass
                radius: height / 2
                color: button.hovered || button.down ? IslandTheme.palette.m3surfaceContainerHighest : "transparent"
                border.width: button.activeFocus ? 2 : 0
                border.color: IslandTheme.palette.m3secondary
            }
            Loader {
                anchors.fill: parent
                active: root.glass
                sourceComponent: GlassSurface { highlighted: button.hovered || button.down; focused: button.activeFocus }
            }
        }
    }

    component SliderGroup: Item {
        id: group
        default property alias content: column.data
        readonly property int inset: root.glass ? 12 : 0
        Layout.fillWidth: true
        implicitHeight: column.implicitHeight + 2 * inset
        implicitWidth: column.implicitWidth + 2 * inset

        data: [
            Loader {
                anchors.fill: group
                active: root.glass
                sourceComponent: GlassSurface { radius: 24 }
            },
            ColumnLayout {
                id: column
                anchors.fill: group
                anchors.margins: group.inset
                spacing: root.glass ? 2 : 6
            }
        ]
    }

    // iOS-style tile: the round button toggles, the rest of the tile opens details.
    component ConnectionCard: IslandButton {
        id: card
        required property string title
        required property string detail
        property bool toggleEnabled: true
        property string toggleName: ""
        property url artwork
        signal toggleRequested
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 60
        leftPadding: 10; rightPadding: 12; topPadding: 10; bottomPadding: 10
        Accessible.name: qsTr("%1 details, %2").arg(title).arg(detail)
        background: Item {
            Rectangle {
                anchors.fill: parent
                visible: !root.glass
                radius: 18
                color: card.down || card.hovered ? IslandTheme.palette.cardHover : IslandTheme.palette.card
                border.width: card.activeFocus ? 2 : 0
                border.color: IslandTheme.palette.focus
                Behavior on color { ColorAnimation { duration: 140 * Tokens.anim.durations.scale } }
            }
            Loader {
                anchors.fill: parent
                active: root.glass
                sourceComponent: GlassSurface { highlighted: card.hovered || card.down; focused: card.activeFocus }
            }
        }
        contentItem: RowLayout {
            spacing: 10
            IslandButton {
                implicitWidth: 40; implicitHeight: 40
                leftPadding: 0; rightPadding: 0
                enabled: card.toggleEnabled
                Accessible.name: card.toggleName || qsTr("%1 %2").arg(card.checked ? qsTr("Turn off") : qsTr("Turn on")).arg(card.title)
                onClicked: card.toggleRequested()
                background: Rectangle {
                    radius: width / 2
                    color: card.checked ? IslandTheme.palette.accent : root.glass ? "#36ffffff" : IslandTheme.palette.chip
                    border.width: parent.activeFocus ? 2 : 0
                    border.color: IslandTheme.palette.m3secondary
                    scale: parent.down ? .92 : 1
                    Behavior on color { ColorAnimation { duration: 180 * Tokens.anim.durations.scale } }
                    Behavior on scale { NumberAnimation { duration: 120 * Tokens.anim.durations.scale } }
                }
                contentItem: Item {
                    ClippingRectangle {
                        anchors.fill: parent
                        visible: !!card.artwork.toString()
                        radius: 12
                        color: "transparent"
                        Image {
                            anchors.fill: parent
                            source: card.artwork
                            sourceSize: Qt.size(96, 96)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }
                        Rectangle { anchors.fill: parent; color: "#59000000" }
                    }
                SystemIcon { anchors.centerIn: parent; symbol: card.iconName; fill: card.checked ? 1 : 0; color: IslandTheme.palette.m3onSurface; fontStyle: Tokens.font.icon.small }
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                IslandText { Layout.fillWidth: true; text: card.title; font.pixelSize: 13; font.weight: Font.DemiBold; elide: Text.ElideRight }
                IslandText { Layout.fillWidth: true; text: card.detail; font.pixelSize: 11; color: root.secondaryColor; elide: Text.ElideRight }
            }
        }
    }
}
