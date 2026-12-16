pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import Quickshell.Widgets
import Caelestia.Config
import qs.components
import qs.services
import "helpers/ActivityLogic.js" as Logic
import "helpers/LiveLogic.js" as LiveLogic
import "helpers/DevLogic.js" as DevLogic
import "helpers/IslandMotion.js" as Motion

Item {
    id: root
    required property ScreenState screenState
    required property ShellScreen screen
    property bool fullscreen
    // A pinned island stays open until closed explicitly (Esc, the pin, or IPC).
    property bool pinned
    property bool previewOpen
    property bool audioInput
    property string infoParent: "controls"
    property bool notificationExpanded
    property string transientIcon
    property string transientText
    property string transientDetail
    property string transientTintKey
    property string transientArt
    property bool transientCommand
    property int transientWorkspaceId
    // 0..1 draws an OSD level bar; negative values are text-only feedback.
    property real transientValue: -1
    property bool feedbackReady
    property real wheelRest
    property real slideFrom
    property string detailTilePage
    property rect detailTileRect
    readonly property var monitor: Hypr.monitorFor(screen)
    readonly property var brightnessMonitor: Brightness.getMonitorForScreen(screen) ?? null
    readonly property real motionScale: IslandTools.reduceMotion ? 0 : Tokens.anim.durations.scale
    readonly property bool expanded: screenState.dashboard && Config.dashboard.enabled
    // A file dragged onto the resting island opens the shelf as a peek; it
    // stays on the shelf until that peek closes.
    property bool fileDragOver
    property bool shelfPeek
    readonly property bool exporting: pane.item?.exporting ?? false
    // Also instantiates the shelf at startup, for its IPC and stale-file check.
    readonly property int shelfCount: IslandShelf.count
    // Clicking opens these pages as a carousel with page dots. Hovering only
    // peeks at what is happening now: music, a timer, the shelf, or a glance.
    readonly property var carousel: ["home", ...(Config.dashboard.showMedia ? ["media"] : []), "timer", "agent", "controls", "workspaces", "more", "tools", "shelf", "clipboard"]
    readonly property int carouselIndex: expanded ? carousel.indexOf(page) : -1
    readonly property bool inCarousel: carouselIndex >= 0
    readonly property string nowPage: Logic.activityPage(compact.activity, { shelfPeek, showMedia: Config.dashboard.showMedia, timerActive: IslandTimer.active, shelfCount: IslandShelf.count })
    readonly property string previewPage: nowPage
    readonly property string page: previewOpen ? previewPage : screenState.islandPage === "media" && !Config.dashboard.showMedia ? "controls" : screenState.islandPage
    readonly property var pending: Notifs.popups.filter(n => !n.closed && (n.popupScreenName === screen.name || !Quickshell.screens.some(s => s.name === n.popupScreenName) && ShellState.forActive() === screenState))
    readonly property var foreground: pending.length ? pending[pending.length - 1] : null
    readonly property bool showingToast: !!foreground && !expanded
    readonly property bool showingFeedback: feedbackTimer.running && !expanded && !showingToast && !previewOpen
    readonly property color transientTint: IslandTheme.palette[transientTintKey || LiveLogic.iconTint(transientIcon)]
    readonly property bool feedbackLevel: transientValue >= 0
    readonly property bool feedbackTrack: !!transientArt || transientIcon === "music_note" && !!transientDetail
    readonly property string mode: expanded ? page : showingToast ? "notification" : previewOpen ? "peek" : showingFeedback ? "feedback" : "compact"
    readonly property bool previewAllowed: Config.dashboard.enabled && Config.dashboard.showOnHover && !fullscreen
    readonly property bool interactionHovered: hover.hovered || fileDragOver
    readonly property bool popupHovered: showingToast && interactionHovered
    readonly property alias hovered: hover.hovered
    readonly property bool shouldBeActive: expanded
    readonly property real offsetScale: visible ? 0 : 1
    readonly property real nonAnimHeight: implicitHeight
    readonly property real surfaceRadius: surface.radius
    readonly property real surfaceEar: surface.ear
    readonly property bool nativeMenuOpen: pane.item?.menuOpen ?? false
    readonly property bool dragging: pane.item?.dragging ?? false
    readonly property string brightnessTarget: pane.item?.monitor?.modelData?.name ?? ""
    readonly property var trayItems: IslandTray.items
    readonly property bool keepsAwake: IdleInhibitor.enabled
    readonly property string activity: compact.activity
    // A second running activity gets its own glass bubble beside the notch instead of a badge inside it.
    readonly property string secondaryActivity: Logic.secondaryActivity({ timerActive: IslandTimer.active, hasAudio: compact.hasActivity, recording: Recorder.running }, compact.activity)
    readonly property string restingMode: compact.restingMode
    readonly property bool basicPage: page === "controls" || page === "media"
    readonly property bool floatingControls: ShellGlass.enabled && expanded && page === "controls"
    readonly property bool floatingDetail: ShellGlass.enabled && expanded && detailTilePage !== "" && page === detailTilePage
    property real detailProgress: floatingDetail ? 1 : 0
    onDetailProgressChanged: if (detailProgress === 0 && !floatingDetail) detailTilePage = ""
    // Pages that draw their own back/title row.
    readonly property bool ownHeader: basicPage || ["home", "wifi", "bluetooth", "timer", "tools", "agent", "more", "glance", "shelf"].includes(page)
    readonly property real dotsHeight: inCarousel ? 44 : 0
    readonly property real contentY: ownHeader ? 14 : 46
    readonly property real padding: basicPage ? 16 : 20
    readonly property real paneHeight: pane.item?.implicitHeight ?? (page === "controls" ? 286 : page === "media" ? 150 : 304)
    readonly property real pageWidth: ({ home: 560, controls: 424, media: 360, more: 448, info: 540, clipboard: 560, notifications: 480, workspaces: 744, power: 400, wifi: 404, bluetooth: 404, audio: 424, recording: 360, timer: 404, agent: 600, tools: 460, weather: 440, shelf: 420, glance: 340 })[page] ?? 424
    readonly property real feedbackWidth: transientCommand ? Math.min(460, 115 + feedbackClock.implicitWidth + feedbackTitle.implicitWidth + feedbackDetail.implicitWidth)
        : transientWorkspaceId ? 110 + feedbackClock.implicitWidth + feedbackTitle.implicitWidth + feedbackWorkspaceApps.implicitWidth
        : feedbackTrack ? 380 : feedbackLevel ? 300 : transientDetail ? 460 : 280
    readonly property real targetWidth: expanded || previewOpen ? pageWidth : showingToast ? notificationExpanded ? 480 : 360 : showingFeedback ? feedbackWidth : compact.implicitWidth
    readonly property real targetHeight: expanded || previewOpen ? paneHeight + contentY + 16 + dotsHeight : showingToast ? notification.itemAt(0)?.implicitHeight ?? 76 : showingFeedback ? feedbackTrack ? 60 : 40 : 36
    implicitWidth: Math.min(screen.width - 32, targetWidth)
    implicitHeight: Math.min(screen.height - 32, targetHeight)
    visible: Config.dashboard.enabled && (!fullscreen || expanded || WindowUx.resizing) || !!foreground
    anchors.topMargin: 0

    // Detail pages and the carousel page they belong to.
    function parentPage(name: string): string {
        return ({ wifi: "controls", bluetooth: "controls", audio: "controls", recording: "controls", info: infoParent, power: "more", notifications: "more", weather: "more" })[name] ?? "";
    }
    function depth(name: string): int { return parentPage(name) ? 1 : 0; }
    function stepPage(direction: int): void {
        if (!inCarousel) return;
        const next = carouselIndex + direction;
        if (next >= 0 && next < carousel.length) openPage(carousel[next]);
    }
    function openPage(name: string): void {
        if (!Config.dashboard.enabled) return;
        if (name === "connections") name = "wifi";
        if (name === "info") infoParent = expanded && page === "home" ? "home" : "controls";
        previewOpen = false;
        screenState.launcher = false;
        screenState.islandPage = name === "media" && !Config.dashboard.showMedia ? "controls" : name;
        screenState.dashboard = true;
    }
    function toggleDetail(section: string): void {
        if (expanded && page === section) {
            openPage("controls");
            return;
        }
        const tile = page === "controls" && expanded ? pane.item?.tileFor(section) : null;
        if (tile) {
            const position = tile.mapToItem(root, 0, 0);
            detailTileRect = Qt.rect(position.x - width / 2, position.y, tile.width, tile.height);
            detailTilePage = section;
        }
        openPage(section);
    }
    function close(): void {
        pinned = false;
        screenState.dashboard = false;
        previewOpen = false;
        enterDelay.stop();
    }
    function closeTop(): void {
        if (expanded && parentPage(page)) openPage(parentPage(page));
        else close();
    }
    function feedback(iconName: string, text: string, value = -1, detail = "", art = "", duration = 1400, tintKey = "", command = false, workspaceId = 0): void {
        if (!feedbackReady || fullscreen || !Config.dashboard.enabled || Hypr.focusedMonitor !== monitor || expanded || showingToast) return;
        transientIcon = iconName; transientText = text; transientValue = value; transientDetail = detail; transientArt = art; transientTintKey = tintKey;
        transientCommand = command;
        transientWorkspaceId = workspaceId;
        feedbackTimer.interval = duration;
        feedbackTimer.restart();
    }
    function showWorkspaceFeedback(): void {
        const id = monitor?.activeWorkspace?.id ?? 0;
        if (id > 0)
            feedback("grid_view", String(id).padStart(2, "0"), -1, "", "", 1400, "", false, id);
    }
    function stepVolume(steps: int): void {
        if (!Audio.sink?.audio || !steps) return;
        Audio.setVolume(Logic.clampUnit(Audio.volume + steps * .05));
    }
    onPopupHoveredChanged: {
        if (foreground) {
            if (popupHovered) foreground.timer.stop();
            else foreground.timer.start();
        }
    }
    onForegroundChanged: { notificationExpanded = false; if (foreground && popupHovered) foreground.timer.stop(); }
    onPreviewOpenChanged: {
        if (!previewOpen) shelfPeek = false;
        if (previewOpen) releaseDelay.stop();
        else if (!expanded && pane.active) releaseDelay.restart();
    }
    onExpandedChanged: {
        previewOpen = false;
        if (expanded) { releaseDelay.stop(); forceActiveFocus(); }
        else if (pane.active) releaseDelay.restart();
    }
    onPreviewAllowedChanged: if (!previewAllowed) previewOpen = false
    onShowingToastChanged: { previewOpen = false; enterDelay.stop(); }
    onVisibleChanged: if (!visible) previewOpen = false
    property string lastPage: page
    onPageChanged: {
        // Drilling in or moving right through the carousel slides content in
        // from the right; going back or left slides it in from the left.
        const from = carousel.indexOf(lastPage), to = carousel.indexOf(page);
        const delta = from >= 0 && to >= 0 ? to - from : depth(page) - depth(lastPage);
        const travel = Math.min(width * 0.36, Math.max(28, Math.abs(swipe?.offset ?? 0)));
        slideFrom = motionScale > 0 && expanded && delta ? Math.sign(delta) * travel : 0;
        swipe?.reset();
        lastPage = page;
        contentExit.stop(); contentFade.restart();
        if (expanded) forceActiveFocus();
    }
    onModeChanged: {
        if (mode === "compact" || mode === "feedback") { contentFade.stop(); contentExit.restart(); }
        else { contentExit.stop(); contentFade.restart(); }
    }
    onInteractionHoveredChanged: {
        if (interactionHovered) leaveDelay.stop();
        else { enterDelay.stop(); leaveDelay.restart(); }
    }
    onDraggingChanged: if (!dragging && !interactionHovered) leaveDelay.restart()
    onExportingChanged: if (!exporting && !interactionHovered) leaveDelay.restart()
    Keys.onEscapePressed: event => { closeTop(); event.accepted = true; }
    // A/D turn pages like ←/→; text fields get the letters first.
    Keys.onPressed: event => {
        if (!inCarousel || event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) return;
        if (event.key === Qt.Key_A) { stepPage(-1); event.accepted = true; }
        else if (event.key === Qt.Key_D) { stepPage(1); event.accepted = true; }
    }
    Keys.onLeftPressed: event => { event.accepted = inCarousel; stepPage(-1); }
    Keys.onRightPressed: event => { event.accepted = inCarousel; stepPage(1); }
    Component.onCompleted: feedbackWarmup.start()

    // Springs keep their velocity when retargeted mid-morph and overshoot a
    // little while growing; shrinking is damped harder so the pill never dips.
    component IslandSpring: SpringAnimation {
        property real motionScale: 1
        property bool growing: true
        spring: 3.6 / (motionScale * motionScale)
        damping: (growing ? .42 : .6) / motionScale
        epsilon: .08
    }
    property bool widthGrowing: true
    property bool heightGrowing: true
    onTargetWidthChanged: widthGrowing = targetWidth > implicitWidth
    onTargetHeightChanged: heightGrowing = targetHeight > implicitHeight
    Behavior on implicitWidth { enabled: root.motionScale > 0; IslandSpring { motionScale: root.motionScale; growing: root.widthGrowing } }
    Behavior on implicitHeight { enabled: root.motionScale > 0; IslandSpring { motionScale: root.motionScale; growing: root.heightGrowing } }
    IslandNotch {
        id: surface
        material: root.expanded && ["notifications", "clipboard", "tools", "agent", "wifi", "bluetooth", "audio"].includes(root.page)
            ? ShellGlass.Frosted : root.expanded || root.previewOpen ? ShellGlass.Regular : ShellGlass.Clear
        opacity: root.floatingControls || root.floatingDetail ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 160 * root.motionScale } }
        critical: root.showingToast && (notification.itemAt(0)?.critical ?? false)
        radius: root.expanded || root.previewOpen ? 30 : root.notificationExpanded ? 26 : root.targetHeight / 2
        anchors.fill: parent
        anchors.bottomMargin: root.dotsHeight
        Behavior on radius { enabled: root.motionScale > 0; IslandSpring { motionScale: root.motionScale; growing: false } }
    }
    Behavior on detailProgress {
        enabled: !IslandTools.reduceMotion
        NumberAnimation { duration: 280 * root.motionScale; easing.type: Easing.OutCubic }
    }
    Loader {
        active: root.floatingDetail || root.detailProgress > 0
        x: (root.detailTileRect.x + root.width / 2) * (1 - root.detailProgress)
        y: 8 + (root.detailTileRect.y - 8) * (1 - root.detailProgress)
        width: root.detailTileRect.width + (root.width - root.detailTileRect.width) * root.detailProgress
        height: root.detailTileRect.height + (Math.max(0, root.height - 16) - root.detailTileRect.height) * root.detailProgress
        opacity: root.floatingDetail ? 1 : Math.min(1, root.detailProgress * 4)
        sourceComponent: GlassSurface {
            radius: 30 - 6 * root.detailProgress
            material: ShellGlass.Frosted
        }
    }
    HoverHandler {
        id: hover
        cursorShape: root.expanded || root.previewOpen ? Qt.ArrowCursor : Qt.PointingHandCursor
        onHoveredChanged: {
            if (hovered && root.previewAllowed && !root.expanded && !root.showingToast) enterDelay.restart();
            if (hovered && root.mode === "compact") compact.greet();
        }
    }
    // Over the resting pill: scroll changes volume, sideways scroll (or
    // Shift+scroll) switches between the companion, lyrics and system stats.
    WheelHandler {
        enabled: !root.expanded && !root.previewOpen && !root.showingToast
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            const sideways = Math.abs(event.angleDelta.x) > Math.abs(event.angleDelta.y) || event.modifiers & Qt.ShiftModifier;
            if (sideways) {
                const delta = Math.abs(event.angleDelta.x) > Math.abs(event.angleDelta.y) ? -event.angleDelta.x : event.angleDelta.y;
                const result = Logic.wheelSteps(root.wheelRest, delta);
                root.wheelRest = result.rest;
                if (result.steps && !modeCooldown.running) {
                    compact.cycleMode(result.steps > 0 ? -1 : 1);
                    modeCooldown.restart();
                    root.wheelRest = 0;
                    const faces = { lyrics: ["lyrics", qsTr("Lyrics")], stats: ["monitoring", qsTr("System stats")], auto: ["schedule", qsTr("Clock")] };
                    const face = faces[compact.restingMode] ?? faces.auto;
                    root.feedback(face[0], face[1], -1, "", "", 900);
                }
                return;
            }
            const result = Logic.wheelSteps(root.wheelRest, event.angleDelta.y);
            root.wheelRest = result.rest;
            root.stepVolume(result.steps);
        }
    }
    Timer { id: modeCooldown; interval: 350 }
    Timer { id: enterDelay; interval: 260; onTriggered: if (hover.hovered && root.previewAllowed && !root.expanded && !root.showingToast) root.previewOpen = true }
    Timer { id: leaveDelay; interval: 300; onTriggered: if (!root.interactionHovered && !root.dragging && !root.exporting && !root.nativeMenuOpen) root.previewOpen = false }
    Timer { id: releaseDelay; interval: Math.max(1, 420 * root.motionScale) }
    Timer { id: feedbackTimer; interval: 1400 }
    Timer { id: feedbackWarmup; interval: 800; onTriggered: root.feedbackReady = true }
    Connections {
        target: Audio
        function onVolumeChanged(): void { root.feedback(Audio.muted ? "volume_off" : Audio.volume < .34 ? "volume_mute" : Audio.volume < .67 ? "volume_down" : "volume_up", qsTr("Volume"), Audio.muted ? 0 : Audio.volume); }
        function onMutedChanged(): void { root.feedback(Audio.muted ? "volume_off" : "volume_up", Audio.muted ? qsTr("Muted") : qsTr("Sound on"), Audio.muted ? 0 : Audio.volume); }
        function onSourceMutedChanged(): void { root.feedback(Audio.sourceMuted ? "mic_off" : "mic", Audio.sourceMuted ? qsTr("Microphone off") : qsTr("Microphone on")); }
    }
    Connections {
        target: root.monitor
        function onActiveWorkspaceChanged(): void { Qt.callLater(root.showWorkspaceFeedback); }
    }
    // Apps open out of the notch and close back into it: the window slides from or to the top edge
    // (see animations.lua) while the notch shows who it was.
    function showWindowFeedback(opened: bool, appClass: string, title: string): void {
        const entry = DesktopEntries.heuristicLookup(appClass);
        const name = entry?.name || appClass;
        const art = Quickshell.iconPath(entry?.icon || appClass.toLowerCase(), "");
        feedback(opened ? "open_in_new" : "close", name, -1, opened ? qsTr("Opened") : qsTr("Closed"), art, 1500);
    }
    Connections {
        target: Hypr
        function onWindowOpened(appClass: string, title: string): void { root.showWindowFeedback(true, appClass, title); }
        function onWindowClosed(appClass: string, title: string): void { root.showWindowFeedback(false, appClass, title); }
    }
    Connections {
        target: root.brightnessMonitor
        function onBrightnessChanged(): void { root.feedback("brightness_6", qsTr("Brightness"), root.brightnessMonitor.brightness); }
    }
    Connections {
        target: UPower
        function onOnBatteryChanged(): void {
            const level = Math.round(UPower.displayDevice.percentage * 100);
            if (!UPower.displayDevice.isLaptopBattery) return;
            root.feedback(UPower.onBattery ? "power_off" : "bolt", UPower.onBattery ? qsTr("On battery") : qsTr("Charging"), UPower.displayDevice.percentage, `${level}%`, "", 2200);
        }
    }
    Connections {
        target: IslandAudio.player
        function onTrackTitleChanged(): void {
            const player = IslandAudio.player;
            if (!player?.isPlaying || !player.trackTitle || compact.restingMode === "lyrics") return;
            root.feedback("music_note", player.trackTitle, -1, player.trackArtist || Players.getIdentity(player), Players.getArtUrl(player), 2600);
        }
    }
    Connections {
        target: IslandLive
        function onDownloaded(name: string): void { root.feedback("download_done", qsTr("Downloaded"), -1, name, "", 3200); }
        function onCopied(): void {
            if (root.monitor === Hypr.focusedMonitor) IslandClipboard.noteCopy("");
            root.feedback(IslandClipboard.paused ? "pause_circle" : "content_copy", IslandClipboard.paused ? qsTr("Not kept · clipboard paused") : IslandClipboard.stackMode ? qsTr("Added to stack") : qsTr("Copied"), -1, "", "", 1100);
        }
        function onCaps(on: bool): void { root.feedback("keyboard_capslock", LiveLogic.capsText(on) === "Caps Lock on" ? qsTr("Caps Lock on") : qsTr("Caps Lock off"), -1, "", "", 1300); }
        function onNetwork(kind: string): void {
            if (kind === "online") root.feedback("wifi", qsTr("Back online"), -1, "", "", 2400);
            else root.feedback("wifi_off", kind === "limited" ? qsTr("No internet access") : qsTr("Offline"), -1, "", "", 3200);
        }
    }
    Connections {
        target: UPower.displayDevice
        function onStateChanged(): void {
            if (UPower.displayDevice.isLaptopBattery && UPower.displayDevice.state === UPowerDeviceState.FullyCharged)
                root.feedback("battery_full", qsTr("Fully charged"), 1, "100%", "", 2600);
        }
    }
    Connections {
        target: MusicShow
        function onDesktopLyricsChanged(): void {
            root.feedback("lyrics", MusicShow.desktopLyrics ? qsTr("Desktop lyrics on") : qsTr("Desktop lyrics off"), -1, MusicShow.desktopLyrics ? qsTr("Shown at the bottom of the screen while music plays") : "", "", 3200);
        }
    }
    Connections {
        target: DevCommands
        function onFinished(code: int, seconds: int, command: string, pid: int): void {
            const pill = DevLogic.commandPill(code, seconds, command);
            root.feedback(pill.icon, pill.title, -1, pill.detail, "", 5000, pill.tint, true);
        }
    }
    Connections {
        target: DevData
        function onPullEvent(type: string, pr: var): void {
            const pill = DevLogic.pullPill({ type: type, pr: pr });
            root.feedback(pill.icon, pill.title, -1, pill.detail, "", 5000, pill.tint);
        }
        function onStandupReady(text: string): void {
            IslandTools.addToNotes(text);
            root.feedback("edit_note", qsTr("Standup added to Notes"), -1, "", "", 2800, "blue");
        }
        function onFailed(message: string): void { root.feedback("error", message, -1, "", "", 3000, "red"); }
    }
    Connections {
        target: IslandTools
        function onEyeBreak(): void { root.feedback("visibility", qsTr("Eye break"), -1, qsTr("Look at something far away for 20 seconds"), "", 6000); }
    }
    Connections {
        target: IslandTimer
        function onFinished(phase: string, pomodoro: bool): void {
            root.feedback("alarm", !pomodoro ? qsTr("Time's up") : phase === "focus" ? qsTr("Focus done · take a break") : qsTr("Break over · back to focus"), -1, "", "", 3200);
        }
    }
    Instantiator {
        model: Bluetooth.devices
        delegate: Connections {
            required property BluetoothDevice modelData
            target: modelData
            function onConnectedChanged(): void {
                if (!modelData.paired && !modelData.bonded) return;
                root.feedback(Logic.bluetoothIcon(modelData.icon), modelData.name || modelData.deviceName, modelData.connected && modelData.batteryAvailable ? modelData.battery : -1, modelData.connected ? qsTr("Connected") : qsTr("Disconnected"), "", 2000);
            }
        }
    }
    DropArea {
        anchors.fill: parent
        enabled: Config.dashboard.enabled
        onEntered: drag => {
            // Ignore drags without files and the shelf's own rows coming back.
            if (!drag.hasUrls || root.exporting) { drag.accepted = false; return; }
            drag.accept(Qt.CopyAction);
            root.fileDragOver = true;
            if (root.expanded) root.openPage("shelf");
            else { root.shelfPeek = true; root.previewOpen = true; }
        }
        onExited: root.fileDragOver = false
        onDropped: drop => {
            root.fileDragOver = false;
            const paths = Logic.localPaths(drop.urls);
            if (!paths.length) return;
            IslandShelf.add(paths);
            drop.accept(Qt.CopyAction);
        }
    }
    TapHandler {
        enabled: !root.expanded && !root.showingToast
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onTapped: (point, button) => root.openPage(button === Qt.RightButton ? "controls" : button === Qt.MiddleButton ? "workspaces" : root.nowPage === "glance" ? "home" : root.nowPage)
    }
    Item {
        anchors.fill: parent
        clip: true
        IslandCompact {
            id: compact
            anchors.centerIn: parent
            height: 36
            opacity: root.mode === "compact" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 160 * root.motionScale; easing.type: Easing.OutCubic } }
            audioVisible: visible && root.visible
            focusedScreen: Hypr.focusedMonitor === root.monitor
        }
        // Transient feedback: text pill, OSD level bar, or now-playing card.
        Item {
            id: feedbackView
            anchors.fill: parent
            opacity: root.showingFeedback ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 140 * root.motionScale; easing.type: Easing.OutCubic } }
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: root.feedbackTrack ? 10 : 16; anchors.rightMargin: 16
                spacing: 10
                IslandText {
                    id: feedbackClock
                    visible: !root.feedbackLevel && !root.feedbackTrack
                    text: Time.timeStr
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                }
                Rectangle { visible: !root.feedbackLevel && !root.feedbackTrack; implicitWidth: 1; implicitHeight: 14; color: IslandTheme.palette.divider }
                ClippingRectangle {
                    visible: root.feedbackTrack
                    implicitWidth: 40; implicitHeight: 40; radius: 10
                    color: IslandTheme.palette.chip
                    Image { anchors.fill: parent; source: root.transientArt; sourceSize: Qt.size(80, 80); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                    MaterialIcon { anchors.centerIn: parent; visible: !root.transientArt; text: "music_note"; color: IslandTheme.palette.m3primary; fontStyle: Tokens.font.icon.medium }
                }
                Rectangle {
                    visible: !root.feedbackTrack
                    implicitWidth: 26; implicitHeight: 26; radius: 13
                    color: root.transientCommand ? Qt.alpha(root.transientTint, 0.16) : root.transientTint
                    MaterialIcon { anchors.centerIn: parent; text: root.transientIcon; fill: 1; color: root.transientCommand ? root.transientTint : "#ffffff"; fontStyle: Tokens.font.icon.small }
                }
                ColumnLayout {
                    Layout.fillWidth: !root.feedbackLevel
                    spacing: 0
                    IslandText { Layout.fillWidth: true; visible: root.feedbackTrack && root.transientIcon === "music_note"; text: qsTr("Now playing"); font.pixelSize: 10; color: IslandTheme.palette.m3onSurfaceVariant }
                    IslandText {
                        id: feedbackTitle
                        Layout.fillWidth: true
                        Layout.minimumWidth: root.transientWorkspaceId ? implicitWidth : 40
                        Layout.maximumWidth: root.feedbackLevel ? 96 : 300
                        text: root.transientText
                        Accessible.name: root.transientWorkspaceId ? qsTr("Workspace %1").arg(root.transientWorkspaceId) : text
                        font.family: root.transientCommand || root.transientWorkspaceId ? Tokens.font.mono.small.family : IslandTheme.fontFamily
                        font.pixelSize: root.transientWorkspaceId ? 15 : root.feedbackTrack ? 13 : 12
                        font.weight: root.transientWorkspaceId || root.feedbackTrack ? Font.DemiBold : Font.Normal
                        elide: Text.ElideRight
                    }
                    IslandText { Layout.fillWidth: true; visible: root.feedbackTrack && !!root.transientDetail; text: root.transientDetail; font.pixelSize: 11; color: IslandTheme.palette.m3onSurfaceVariant; elide: Text.ElideRight }
                }
                IslandWorkspaceApps {
                    id: feedbackWorkspaceApps
                    visible: root.transientWorkspaceId > 0 && apps.length > 0
                    apps: IslandWorkspaces.appsFor(root.transientWorkspaceId)
                    iconSize: 18
                }
                Rectangle {
                    visible: root.feedbackLevel
                    Layout.fillWidth: true
                    implicitHeight: 6; radius: 3
                    color: IslandTheme.palette.track
                    Rectangle {
                        height: parent.height; radius: parent.radius
                        width: parent.width * Logic.clampUnit(root.transientValue)
                        color: root.transientTint
                        Behavior on width { NumberAnimation { duration: 120 * root.motionScale; easing.type: Easing.OutCubic } }
                    }
                }
                IslandText {
                    id: feedbackDetail
                    visible: root.feedbackLevel || !root.feedbackTrack && !!root.transientDetail
                    Layout.minimumWidth: root.transientCommand ? implicitWidth : root.feedbackLevel ? 34 : 0
                    Layout.maximumWidth: root.feedbackLevel ? 80 : 190
                    elide: Text.ElideMiddle
                    horizontalAlignment: Text.AlignRight
                    text: root.feedbackLevel && !root.transientDetail ? `${Math.round(Logic.clampUnit(root.transientValue) * 100)}%` : root.transientDetail
                    font.pixelSize: 12; font.features: { "tnum": 1 }
                    color: IslandTheme.palette.m3onSurfaceVariant
                }
            }
        }
        Item {
            id: animatedContent
            // Content settles in from slightly smaller and out of focus while the
            // surface morphs; the blur layer only exists during the transition.
            property real blur
            anchors.fill: parent
            transformOrigin: Item.Top
            layer.enabled: blur > 0
            layer.effect: MultiEffect { blurEnabled: true; blur: animatedContent.blur; blurMax: 24 }
            SequentialAnimation {
                id: contentFade
                PropertyAction { target: animatedContent; property: "opacity"; value: 0 }
                PropertyAction { target: animatedContent; property: "scale"; value: root.slideFrom || root.motionScale === 0 ? 1 : .94 }
                PropertyAction { target: animatedContent; property: "blur"; value: root.motionScale > 0 ? .5 : 0 }
                PropertyAction { target: slide; property: "x"; value: root.slideFrom }
                PauseAnimation { duration: 40 * root.motionScale }
                ParallelAnimation {
                    NumberAnimation { target: animatedContent; property: "opacity"; to: 1; duration: IslandTools.reduceMotion ? 100 : 260 * root.motionScale; easing.type: Easing.OutCubic }
                    NumberAnimation { target: animatedContent; property: "scale"; to: 1; duration: 380 * root.motionScale; easing.type: Easing.OutBack; easing.overshoot: .7 }
                    NumberAnimation { target: animatedContent; property: "blur"; to: 0; duration: 300 * root.motionScale; easing.type: Easing.OutQuad }
                    NumberAnimation { target: slide; property: "x"; to: 0; duration: 340 * root.motionScale; easing.type: Easing.OutQuart }
                }
            }
            ParallelAnimation {
                id: contentExit
                NumberAnimation { target: animatedContent; property: "opacity"; to: 0; duration: IslandTools.reduceMotion ? 80 : 120 * root.motionScale; easing.type: Easing.InOutQuad }
                NumberAnimation { target: animatedContent; property: "scale"; to: root.motionScale > 0 ? .96 : 1; duration: 140 * root.motionScale; easing.type: Easing.InOutQuad }
                NumberAnimation { target: animatedContent; property: "blur"; to: 0; duration: 100 * root.motionScale }
            }
            transform: [Translate { id: slide }, Translate { x: swipe.offset }]
            // Page title, top left; detail pages get a way back to their parent.
            RowLayout {
                x: root.padding - (backButton.visible ? 8 : 0); y: 12; width: parent.width - root.padding * 2; height: 28
                visible: (root.expanded || root.previewOpen) && !root.ownHeader
                spacing: 2
                IslandButton {
                    id: backButton
                    visible: root.expanded && !!root.parentPage(root.page)
                    iconName: "chevron_left"; implicitHeight: 28; leftPadding: 2; rightPadding: 2
                    Accessible.name: qsTr("Back")
                    onClicked: root.openPage(root.parentPage(root.page))
                }
                IslandText { Layout.fillWidth: true; text: ({ info: qsTr("Info"), clipboard: qsTr("Clipboard"), notifications: qsTr("Notifications"), workspaces: qsTr("Windows"), power: qsTr("Power"), weather: qsTr("Weather"), audio: qsTr("Audio devices"), recording: qsTr("Screen recording") })[root.page] ?? ""; font.pixelSize: 15; font.weight: Font.DemiBold }
            }
            Loader {
                id: pane
                x: (parent.width - width) / 2; y: root.contentY
                width: Math.max(0, Math.min(root.screen.width - 32, root.pageWidth) - root.padding * 2)
                height: root.paneHeight
                active: root.expanded || root.previewOpen || releaseDelay.running
                visible: active
                enabled: root.expanded || root.previewOpen
                sourceComponent: ({ home: homePane, wifi: wifiPane, bluetooth: bluetoothPane, audio: audioPane, recording: recordingPane, timer: timerPane, tools: toolsPane, agent: agentPane, glance: glancePane, weather: weatherPane, clipboard: clipboardPane, shelf: shelfPane, media: mediaPane, info: infoPane, more: morePane, controls: controlsPane, notifications: notificationsPane, power: powerPane })[root.page] ?? workspacePane
            }
            Component {
                id: controlsPane
                IslandControlsView {
                    screen: root.screen
                    glass: root.floatingControls
                    onPageRequested: page => root.openPage(page)
                    onDetailRequested: section => root.toggleDetail(section)
                    onFocusRequested: {
                        IslandTools.openTab("focus");
                        root.openPage("tools");
                    }
                    onAudioRequested: input => { root.audioInput = input; root.openPage("audio"); }
                    onCloseRequested: root.close()
                }
            }
            Component { id: homePane; IslandHomeView { maximumHeight: root.screen.height - 120; onPageRequested: page => { if (page === "info") root.screenState.dashboardDate = new Date(); root.openPage(page); } } }
            Component { id: morePane; IslandMoreView { screen: root.screen; onPageRequested: page => root.openPage(page) } }
            Component { id: workspacePane; IslandWorkspacesView { screen: root.screen; interactiveFocus: root.expanded; layoutTargetWidth: Math.min(root.screen.width - 32, 744) - 40; onCloseRequested: root.close() } }
            Component { id: wifiPane; IslandWifiView { onBackRequested: root.openPage("controls"); onCloseRequested: root.close() } }
            Component { id: bluetoothPane; IslandBluetoothView { onBackRequested: root.openPage("controls"); onCloseRequested: root.close() } }
            Component { id: audioPane; IslandAudioView { input: root.audioInput } }
            Component { id: recordingPane; IslandRecordingView {} }
            Component { id: toolsPane; IslandToolsView {} }
            Component { id: agentPane; IslandAgentView { maximumHeight: root.screen.height - 120 } }
            Component { id: timerPane; IslandTimerView {} }
            Component { id: weatherPane; IslandWeatherView { onPageRequested: page => root.openPage(page) } }
            Component { id: notificationsPane; IslandNotificationsView { screenState: root.screenState } }
            Component { id: powerPane; IslandPowerView { onCloseRequested: root.close() } }
            Component { id: mediaPane; IslandMediaView { onPageRequested: page => root.openPage(page) } }
            Component { id: infoPane; IslandInfoView { screenState: root.screenState; onPageRequested: page => root.openPage(page) } }
            Component { id: clipboardPane; IslandClipboardView { onCloseRequested: root.close() } }
            Component { id: glancePane; IslandGlanceView {} }
            Component { id: shelfPane; IslandShelfView { dropActive: root.fileDragOver; onCloseRequested: root.close() } }
            Repeater {
                id: notification
                model: ScriptModel { values: root.showingToast ? [root.foreground] : [] }
                IslandNotification {
                    required property var modelData
                    notification: modelData
                    waiting: root.pending.length - 1
                    detailed: root.notificationExpanded
                    width: root.width; height: root.height
                    onExpansionRequested: root.notificationExpanded = !root.notificationExpanded
                }
            }
        }
    }
    // The page dots live on a small island of their own under the main one.
    IslandNavigation {
        objectName: "islandNavigation"
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 2
        visible: root.inCarousel && opacity > 0
        opacity: root.inCarousel ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 160 * root.motionScale } }
        pages: root.carousel
        currentPage: root.page
        glass: ShellGlass.enabled
        pinned: root.pinned
        onPageRequested: page => root.openPage(page)
        onStepRequested: direction => root.stepPage(direction)
        onPinToggled: root.pinned = !root.pinned
    }
    // Two-finger motion moves the page directly. Keep vertical scroll for the pane.
    MouseArea {
        id: swipe
        property real travel
        property real velocity
        property double lastAt
        property real offset
        property int pendingDirection
        property bool wheelLocked
        anchors.fill: parent
        enabled: root.inCarousel
        acceptedButtons: Qt.NoButton
        function reset(): void {
            swipeEnd.stop();
            settle.stop();
            commitSwipe.stop();
            travel = 0;
            velocity = 0;
            lastAt = 0;
            offset = 0;
        }
        onWheel: wheel => {
            const pixel = wheel.pixelDelta.x !== 0 || wheel.pixelDelta.y !== 0;
            const dx = pixel ? wheel.pixelDelta.x : wheel.angleDelta.x;
            const dy = pixel ? wheel.pixelDelta.y : wheel.angleDelta.y;
            if (Math.abs(dx) <= Math.abs(dy)) { wheel.accepted = false; return; }
            if (commitSwipe.running) return;
            const direction = wheel.inverted ? -1 : 1;
            if (!pixel && !lastAt && Math.abs(dx) >= 120) {
                if (!wheelLocked) root.stepPage(direction * dx > 0 ? -1 : 1);
                wheelLocked = true;
                wheelEnd.restart();
                return;
            }
            // Wayland can deliver angle-only samples in the middle of a pixel gesture.
            const delta = direction * (pixel ? dx : dx / 8);
            const now = Date.now();
            settle.stop();
            if (lastAt) velocity = velocity * 0.35 + delta / Math.max(6, now - lastAt) * 0.65;
            lastAt = now;
            travel += delta;
            if (root.motionScale > 0)
                offset = Motion.position(travel, root.width, root.carouselIndex === 0, root.carouselIndex === root.carousel.length - 1);
            swipeEnd.restart();
        }
        onEnabledChanged: if (!enabled) reset()
        Timer { id: wheelEnd; interval: 180; onTriggered: swipe.wheelLocked = false }
        Timer {
            id: swipeEnd
            interval: 100
            onTriggered: {
                const direction = Motion.destination(swipe.travel, swipe.velocity, root.width);
                swipe.travel = 0;
                swipe.velocity = 0;
                swipe.lastAt = 0;
                const target = root.carouselIndex + direction;
                if (direction && target >= 0 && target < root.carousel.length) {
                    swipe.pendingDirection = direction;
                    if (root.motionScale > 0 && Math.abs(swipe.offset) > 0) commitSwipe.restart();
                    else root.stepPage(direction);
                }
                else if (Math.abs(swipe.offset) > 0) settle.restart();
            }
        }
        NumberAnimation {
            id: commitSwipe
            target: swipe
            property: "offset"
            to: -swipe.pendingDirection * root.width * 0.36
            duration: 115 * root.motionScale
            easing.type: Easing.OutQuad
            onFinished: root.stepPage(swipe.pendingDirection)
        }
        NumberAnimation { id: settle; target: swipe; property: "offset"; to: 0; duration: 200 * root.motionScale; easing.type: Easing.OutCubic }
    }
}
