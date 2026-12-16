pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Caelestia
import Caelestia.Config
import Caelestia.Models
import qs.components
import qs.services
import qs.utils
import qs.modules.nexus
import "../dashboard/helpers/ResourceLogic.js" as Logic

// The drawer's home: one verdict, one shared timeline, and the controls used most (keep awake,
// recorder, quick toggles) right under it. Replaces the old overview and the utilities drawer.
ColumnLayout {
    id: root

    signal goto(string tab)

    property string range: "10m"
    // Which control has its options row open: "", "awake" or "rec".
    property string open: ""
    property var armedDelete: null

    readonly property var series: range === "1h" ? ResourcesHistory.hour : ({
            times: ResourcesHistory.times,
            ram: ResourcesHistory.ram,
            cpu: ResourcesHistory.cpu,
            swap: ResourcesHistory.swap,
            temp: ResourcesHistory.temp,
            awake: ResourcesHistory.awake,
            rec: ResourcesHistory.rec
        })
    readonly property real cpuNow: ResourcesHistory.cpu.length ? ResourcesHistory.cpu[ResourcesHistory.cpu.length - 1] : 0
    readonly property real temperature: IslandHealth.temperature
    readonly property var attention: Logic.attention({ ram: ResourcesHistory.ramFrac, swap: ResourcesHistory.swapFrac }, Logic.agentRows(Resources.claude, AgentState.live, Resources.groups))
    readonly property var apps: Logic.sortGroups(Resources.groups, "ram").slice(0, 4)
    readonly property var quickToggles: {
        const seen = new Set();
        return Config.utilities.quickToggles.filter(item => {
            if (!(item.enabled ?? true) || seen.has(item.id) || item.id === "settings")
                return false;
            if (item.id === "vpn" && !GlobalConfig.utilities.vpn.provider.some(p => typeof p === "object" && p.enabled === true))
                return false;
            seen.add(item.id);
            return true;
        });
    }

    function rate(bytes: real): string {
        const r = NetworkUsage.formatBytes(bytes);
        return (r.value >= 100 ? Math.round(r.value) : r.value.toFixed(1)) + " " + r.unit;
    }
    function mmss(sec: real): string {
        const s = Math.max(0, Math.floor(sec));
        return Math.floor(s / 60).toString().padStart(2, "0") + ":" + (s % 60).toString().padStart(2, "0");
    }
    function recLabel(baseName: string): string {
        const m = baseName.match(/^recording_(\d{4})(\d{2})(\d{2})_(\d{2})-(\d{2})/);
        return m ? m[4] + ":" + m[5] + " · " + m[3] + "/" + m[2] : baseName;
    }
    function close(): void {
        const s = ShellState.forActive();
        if (s)
            s.resources = false;
    }

    spacing: 12

    // Matches the 3 s window confirmClick arms for.
    Timer {
        id: disarm
        interval: 3000
    }

    Component.onCompleted: NetworkUsage.refCount++
    Component.onDestruction: NetworkUsage.refCount--

    // Verdict and the numbers behind it.
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 2
        spacing: 8

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            Text {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: Logic.verdict(ResourcesHistory.ramFrac, ResourcesHistory.swapFrac, root.cpuNow)
                color: ResourcesTheme.text
                font.family: ResourcesTheme.uiFont
                font.pixelSize: 22
                font.weight: Font.Medium
                font.letterSpacing: -0.4
            }
            Text {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: ResourcesHistory.ready ? [Logic.formatKb(ResourcesHistory.usedKb).replace(/ GB$/, "") + " / " + Logic.formatKb(ResourcesHistory.totalKb), "CPU " + Math.round(root.cpuNow) + "%", root.temperature > 0 ? Math.round(root.temperature) + "°" : "", "swap " + Math.round(ResourcesHistory.swapFrac * 100) + "%"].filter(x => x).join("  ·  ") : "—"
                color: ResourcesTheme.textDim
                font.family: ResourcesTheme.uiFont
                font.pixelSize: 12
                font.features: ({"tnum": 1})
            }
        }

        Segmented {
            Layout.alignment: Qt.AlignTop
            options: ["10m", "1h"]
            current: root.range
            onPicked: v => root.range = v
        }
        IconPill {
            Layout.alignment: Qt.AlignTop
            icon: ResourcesAlerts.enabled ? "notifications_active" : "notifications_off"
            on: ResourcesAlerts.enabled
            onClicked: ResourcesAlerts.setEnabled(!ResourcesAlerts.enabled)
        }
    }

    TimelineGraph {
        Layout.fillWidth: true
        Layout.leftMargin: 10
        Layout.rightMargin: 10
        Layout.topMargin: 6
        Layout.bottomMargin: 6
        series: root.series
        culprits: ResourcesHistory.culprits
        culpritWindowMs: root.range === "1h" ? 60000 : 30000
    }

    // Legend, doubling as the live readout.
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 4
        Layout.rightMargin: 4
        spacing: 10

        Legend {
            swatch: ResourcesTheme.text
            label: "RAM " + Math.round(ResourcesHistory.ramFrac * 100) + "%"
        }
        Legend {
            swatch: Qt.alpha(ResourcesTheme.textDim, 0.6)
            label: "CPU " + Math.round(root.cpuNow) + "%"
        }
        Legend {
            swatch: Qt.alpha(ResourcesTheme.textDim, 0.7)
            dashed: true
            label: "swap " + Math.round(ResourcesHistory.swapFrac * 100) + "%"
        }
        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignRight
            elide: Text.ElideLeft
            text: "↓ " + root.rate(NetworkUsage.downloadSpeed) + "  ↑ " + root.rate(NetworkUsage.uploadSpeed)
            color: ResourcesTheme.textTertiary
            font.family: ResourcesTheme.uiFont
            font.pixelSize: 11
            font.features: ({"tnum": 1})
        }
    }

    // Something needs attention: one line, one action.
    Rectangle {
        visible: root.attention !== null
        Layout.fillWidth: true
        implicitHeight: 44
        radius: 22
        color: ResourcesTheme.card

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 16
            anchors.rightMargin: 6
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: root.attention ? root.attention.text : ""
                elide: Text.ElideRight
                color: ResourcesTheme.text
                font.family: ResourcesTheme.uiFont
                font.pixelSize: 12
            }
            Pill {
                text: "View"
                on: true
                onClicked: if (root.attention) root.goto(root.attention.tab)
            }
        }
    }

    // Controls used most: keep awake, recorder, then the configured quick toggles.
    Flow {
        Layout.fillWidth: true
        spacing: 6

        Pill {
            icon: "coffee"
            on: IdleInhibitor.enabled
            text: IdleInhibitor.enabled ? (IslandTools.awakeLeft || "∞") : "Awake"
            onClicked: root.open = root.open === "awake" ? "" : "awake"
        }
        Pill {
            icon: Recorder.running ? (Recorder.paused ? "pause" : "fiber_manual_record") : "screen_record"
            on: Recorder.running
            text: Recorder.running ? root.mmss(Recorder.elapsed) : "Record"
            onClicked: root.open = root.open === "rec" ? "" : "rec"
        }

        Repeater {
            model: root.quickToggles

            IconPill {
                id: qt

                required property var modelData
                readonly property string kind: modelData.id

                icon: ({ wifi: "wifi", bluetooth: "bluetooth", mic: "mic", gameMode: "gamepad", dnd: "notifications_off", vpn: "vpn_key" })[kind] ?? "toggle_on"
                on: kind === "wifi" ? Nmcli.wifiEnabled : kind === "bluetooth" ? (Bluetooth.defaultAdapter?.enabled ?? false) : kind === "mic" ? !Audio.sourceMuted : kind === "gameMode" ? GameMode.enabled : kind === "dnd" ? Notifs.dnd : kind === "vpn" ? VPN.connected : false
                onClicked: {
                    if (kind === "wifi")
                        Nmcli.toggleWifi();
                    else if (kind === "bluetooth") {
                        const a = Bluetooth.defaultAdapter;
                        if (a)
                            a.enabled = !a.enabled;
                    } else if (kind === "mic") {
                        const audio = Audio.source?.audio;
                        if (audio)
                            audio.muted = !audio.muted;
                    } else if (kind === "gameMode")
                        GameMode.enabled = !GameMode.enabled;
                    else if (kind === "dnd")
                        Notifs.dnd = !Notifs.dnd;
                    else if (kind === "vpn")
                        VPN.toggle();
                }
            }
        }
        IconPill {
            icon: "settings"
            onClicked: {
                root.close();
                WindowFactory.create();
            }
        }
    }

    // Options for whichever control was tapped.
    RowLayout {
        visible: root.open === "awake"
        Layout.fillWidth: true
        spacing: 6

        Repeater {
            model: [{ m: 30, t: "30m" }, { m: 60, t: "1h" }, { m: 120, t: "2h" }, { m: 0, t: "∞" }]
            Pill {
                required property var modelData
                Layout.fillWidth: true
                text: modelData.t
                onClicked: {
                    IslandTools.keepAwake(modelData.m);
                    root.open = "";
                }
            }
        }
        Pill {
            visible: IdleInhibitor.enabled
            text: "Off"
            onClicked: {
                IslandTools.stopAwake();
                root.open = "";
            }
        }
    }
    RowLayout {
        visible: root.open === "rec"
        Layout.fillWidth: true
        spacing: 6

        Repeater {
            model: Recorder.running ? [] : [{ i: "fullscreen", a: [] }, { i: "screenshot_region", a: ["-r"] }, { i: "select_to_speak", a: ["-s"] }, { i: "volume_up", a: ["-sr"] }]
            IconPill {
                required property var modelData
                Layout.fillWidth: true
                icon: modelData.i
                onClicked: {
                    root.open = "";
                    root.close();
                    Recorder.start(modelData.a);
                }
            }
        }
        IconPill {
            visible: Recorder.running
            Layout.fillWidth: true
            icon: Recorder.paused ? "play_arrow" : "pause"
            onClicked: Recorder.togglePause()
        }
        IconPill {
            visible: Recorder.running
            Layout.fillWidth: true
            icon: "stop"
            on: true
            onClicked: {
                Recorder.stop();
                root.open = "";
            }
        }
    }

    // Latest recordings: play, show in folder, delete (tap twice).
    ColumnLayout {
        visible: recs.count > 0
        Layout.fillWidth: true
        spacing: 0

        Repeater {
            id: recs

            model: FileSystemModel {
                path: Paths.recsdir
                nameFilters: ["recording_*.mp4"]
                sortReverse: true
            }

            RowLayout {
                id: rec

                required property FileSystemEntry modelData
                required property int index
                readonly property bool armed: root.armedDelete !== null && root.armedDelete.key === modelData.path && disarm.running

                visible: index < 3
                Layout.fillWidth: true
                Layout.leftMargin: 6
                spacing: 2

                MaterialIcon {
                    text: "movie"
                    color: ResourcesTheme.textTertiary
                    fill: 0
                    fontStyle.pointSize: 11
                }
                Text {
                    Layout.fillWidth: true
                    Layout.leftMargin: 6
                    text: root.recLabel(rec.modelData.baseName)
                    color: ResourcesTheme.textDim
                    font.family: ResourcesTheme.uiFont
                    font.pixelSize: 12
                    font.features: ({"tnum": 1})
                }
                GhostIcon {
                    icon: "play_arrow"
                    onClicked: {
                        root.close();
                        Quickshell.execDetached([...GlobalConfig.general.apps.playback, rec.modelData.path]);
                    }
                }
                GhostIcon {
                    icon: "folder"
                    onClicked: {
                        root.close();
                        Quickshell.execDetached([...GlobalConfig.general.apps.explorer, rec.modelData.path]);
                    }
                }
                GhostIcon {
                    icon: rec.armed ? "delete_forever" : "delete"
                    tint: rec.armed ? ResourcesTheme.hot : ResourcesTheme.textTertiary
                    onClicked: {
                        const r = Logic.confirmClick(root.armedDelete, rec.modelData.path, Date.now(), 3000);
                        root.armedDelete = r.armed;
                        if (r.armed)
                            disarm.restart();
                        if (r.fire)
                            CUtils.deleteFile(Qt.resolvedUrl(rec.modelData.path));
                    }
                }
            }
        }
    }

    // Biggest apps, each with its own memory trend.
    Rectangle {
        visible: root.apps.length > 0
        Layout.fillWidth: true
        implicitHeight: appsCol.implicitHeight + 12
        radius: 20
        color: ResourcesTheme.card

        ColumnLayout {
            id: appsCol

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 6
            spacing: 0

            Repeater {
                model: root.apps

                Rectangle {
                    id: app

                    required property var modelData
                    required property int index
                    readonly property var trend: Resources.trend[modelData.name] || []
                    readonly property var range: Logic.autoRange(trend, 20000, 1e12)

                    Layout.fillWidth: true
                    implicitHeight: 34
                    radius: 14
                    color: appArea.containsMouse ? ResourcesTheme.hover : "transparent"

                    Rectangle {
                        visible: app.index > 0
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        height: 1
                        color: ResourcesTheme.separator
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10

                        Text {
                            Layout.fillWidth: true
                            text: app.modelData.name + (app.modelData.count > 1 ? "  ×" + app.modelData.count : "")
                            elide: Text.ElideRight
                            color: ResourcesTheme.text
                            font.family: ResourcesTheme.uiFont
                            font.pixelSize: 13
                        }
                        Sparkline {
                            Layout.preferredWidth: 72
                            Layout.preferredHeight: 18
                            values: app.trend
                            tint: app.index === 0 ? ResourcesTheme.text : ResourcesTheme.textDim
                            floor: app.range.floor
                            ceiling: app.range.ceiling
                        }
                        Text {
                            Layout.preferredWidth: 58
                            horizontalAlignment: Text.AlignRight
                            text: Logic.formatKb(app.modelData.ram_kb)
                            color: ResourcesTheme.textDim
                            font.family: ResourcesTheme.uiFont
                            font.pixelSize: 12
                            font.features: ({"tnum": 1})
                        }
                    }
                    MouseArea {
                        id: appArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.goto("processes")
                    }
                }
            }
        }
    }

    component Pill: Rectangle {
        id: pill

        property string icon
        property string text
        property bool on
        signal clicked

        implicitHeight: 36
        implicitWidth: pillRow.implicitWidth + 28
        radius: 18
        color: on ? ResourcesTheme.accent : pillArea.containsMouse ? ResourcesTheme.track : ResourcesTheme.card
        scale: pillArea.pressed ? 0.96 : 1

        Behavior on color {
            ColorAnimation {
                duration: 160
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: 120
                easing.type: Easing.OutCubic
            }
        }

        Row {
            id: pillRow

            anchors.centerIn: parent
            spacing: 6

            MaterialIcon {
                visible: pill.icon !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: pill.icon
                color: pill.on ? ResourcesTheme.onAccent : ResourcesTheme.text
                fill: pill.on ? 1 : 0
                fontStyle.pointSize: 12
            }
            Text {
                visible: pill.text !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: pill.text
                color: pill.on ? ResourcesTheme.onAccent : ResourcesTheme.text
                font.family: ResourcesTheme.uiFont
                font.pixelSize: 13
                font.weight: Font.Medium
                font.features: ({"tnum": 1})
            }
        }
        MouseArea {
            id: pillArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: pill.clicked()
        }
    }

    component IconPill: Pill {
        implicitWidth: 48
    }

    component GhostIcon: Rectangle {
        id: ghost

        property string icon
        property color tint: ResourcesTheme.textDim
        signal clicked

        implicitWidth: 28
        implicitHeight: 28
        radius: 14
        color: ghostArea.containsMouse ? ResourcesTheme.hover : "transparent"

        MaterialIcon {
            anchors.centerIn: parent
            text: ghost.icon
            color: ghost.tint
            fill: 0
            fontStyle.pointSize: 12
        }
        MouseArea {
            id: ghostArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: ghost.clicked()
        }
    }

    component Legend: Row {
        id: lg

        property color swatch
        property string label
        property bool dashed

        spacing: 6

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Repeater {
                model: lg.dashed ? 3 : 1
                Rectangle {
                    width: lg.dashed ? 3 : 12
                    height: 2
                    radius: 1
                    color: lg.swatch
                }
            }
        }
        Text {
            text: lg.label
            color: ResourcesTheme.textDim
            font.family: ResourcesTheme.uiFont
            font.pixelSize: 11
            font.features: ({"tnum": 1})
        }
    }

    component Segmented: Rectangle {
        id: seg

        property var options: []
        property string current
        signal picked(string value)

        implicitHeight: 36
        implicitWidth: segRow.implicitWidth + 6
        radius: 18
        color: ResourcesTheme.card

        Row {
            id: segRow

            anchors.centerIn: parent
            spacing: 0

            Repeater {
                model: seg.options

                Rectangle {
                    id: opt

                    required property string modelData
                    readonly property bool active: seg.current === modelData

                    implicitWidth: 40
                    implicitHeight: 30
                    radius: 15
                    color: active ? ResourcesTheme.track : "transparent"

                    Behavior on color {
                        ColorAnimation {
                            duration: 160
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: opt.modelData
                        color: opt.active ? ResourcesTheme.text : ResourcesTheme.textDim
                        font.family: ResourcesTheme.uiFont
                        font.pixelSize: 12
                        font.weight: Font.Medium
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: seg.picked(opt.modelData)
                    }
                }
            }
        }
    }
}
