import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Wayland
import QtQuick
import "Battery.js" as Battery
import "Media.js" as Media
import "palette"

ShellRoot {
    id: shell
    property var dailySurface: null
    readonly property var barScreen: {
        var names = ["DP-2", "eDP-1"];
        for (var i = 0; i < names.length; ++i)
            for (var j = 0; j < Quickshell.screens.length; ++j)
                if (Quickshell.screens[j].name === names[i]) return Quickshell.screens[j];
        return Quickshell.screens.length ? Quickshell.screens[0] : null;
    }
    Connections {
        target: Hyprland
        function onFocusedMonitorChanged() {
            if (!shell.preview && shell.dailySurface && Hyprland.focusedMonitor && shell.barScreen && Hyprland.focusedMonitor.name !== shell.barScreen.name)
                shell.dailySurface.dismiss();
        }
    }
    readonly property var notifications: notificationCenter
    NotificationCenter { id: notificationCenter }
    NotificationWindows { center: notificationCenter; context: shell }
    readonly property var launcher: launcherModel
    LauncherModel { id: launcherModel }
    readonly property var agenda: agendaService
    AgendaService { id: agendaService; active: !shell.preview }
    IpcHandler {
        target: "nocturne"
        function panel(name: string): void { if (shell.dailySurface) shell.dailySurface.openNamedPanel(name); }
        function clearLetters(): void { notificationCenter.clear(); }
        function dismissLetter(id: int): void { notificationCenter.dismiss(id); }
        function letters(): void { if (shell.dailySurface) shell.dailySurface.openNamedPanel("letters"); }
        function quiet(): bool { notificationCenter.quiet = !notificationCenter.quiet; return notificationCenter.quiet; }
        function notificationState(): string { return JSON.stringify({count:notificationCenter.entries.length, toasts:notificationCenter.toasts.length, timers:notificationCenter.toasts.map(function(e) { return {id:e.id, remaining:e.remaining, timeout:e.live ? e.live.expireTimeout : null}; }), hovered:notificationCenter.hoveredId, unread:notificationCenter.unread, quiet:notificationCenter.quiet, opened:notificationCenter.opened, letters:notificationCenter.entries.map(function(e) { return {id:e.id, summary:e.summary, live:e.live !== null}; })}); }
        function close(): void { if (shell.dailySurface) shell.dailySurface.dismiss(); }
        function media(action: string): bool { return shell.requestMediaAction(action); }
        function launcherState(): string {
            return JSON.stringify({opened:launcherModel.opened, mode:launcherModel.mode, results:launcherModel.results.length, query:launcherModel.query, pins:launcherModel.pinnedIds, pending:shell.dailySurface ? shell.dailySurface.openPanel : ""});
        }
        function agendaState(): string { return JSON.stringify({running:agendaService.helperRunning, dayDate:agendaService.dayDate, day:agendaService.dayMeetings.length, meetings:agendaService.meetings.length, error:agendaService.lastError, state:agendaService.snapshot ? agendaService.snapshot.state : ""}); }
        function show(): void { if (previewLoader.item) previewLoader.item.visible = true; }
        function inspect(): string {
            return JSON.stringify({panel:shell.dailySurface ? shell.dailySurface.openPanel : "", outputs:shell.outputs.length, inputs:shell.inputs.length, wifi:shell.wifiEnabled, networks:shell.networks.length, connection:shell.connectionType, workspace:shell.workspace, desktop:!shell.preview, tray:shell.trayItems.length, menu:shell.menuEntries.length});
        }
    }
    property bool preview: false
    property bool reserveSpace: true
    readonly property real barScale: 0.86
    readonly property int barHeight: Math.ceil(58 * barScale)
    property int previewWorkspace: 1
    readonly property int workspace: preview ? previewWorkspace : Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1
    onWorkspaceChanged: {
        if (!preview && dailySurface) dailySurface.dismiss();
    }
    readonly property string windowTitle: {
        var all = Hyprland.toplevels.values;
        for (var i = 0; i < all.length; i++)
            if (all[i].lastIpcObject && all[i].lastIpcObject.focusHistoryID === 0)
                return all[i].lastIpcObject.title;
        return "A little space to think.";
    }
    readonly property var batteryDevice: UPower.displayDevice
    readonly property bool hasBattery: batteryDevice !== null && batteryDevice.ready && batteryDevice.isLaptopBattery && batteryDevice.isPresent
    readonly property int batteryPercent: hasBattery ? Math.round(batteryDevice.percentage * 100) : 0
    readonly property int batteryState: hasBattery ? batteryDevice.state : 0
    readonly property string batteryGlyph: Battery.glyph(batteryPercent)
    readonly property string batteryLevel: Battery.level(batteryPercent, batteryState)
    readonly property string batteryHint: hasBattery ? Battery.describe(batteryPercent, batteryState, batteryDevice.timeToEmpty, batteryDevice.timeToFull) : ""
    readonly property real batteryWatts: hasBattery ? Math.abs(batteryDevice.changeRate) : 0
    readonly property int batteryHealth: {
        var devices = UPower.devices.values;
        for (var i = 0; i < devices.length; ++i)
            if (devices[i].isLaptopBattery && devices[i].healthSupported) return Math.round(devices[i].healthPercentage);
        return 0;
    }
    readonly property int powerMode: PowerProfiles.profile
    readonly property var powerModes: {
        var modes = [{id:PowerProfile.PowerSaver, name:"Saver"}, {id:PowerProfile.Balanced, name:"Balanced"}];
        if (PowerProfiles.hasPerformanceProfile) modes.push({id:PowerProfile.Performance, name:"Performance"});
        return modes;
    }
    function setPowerMode(mode) { PowerProfiles.profile = mode; }
    property bool batteryWarned: false
    function checkBattery() {
        if (preview || !hasBattery) return;
        var next = Battery.warning(batteryPercent, batteryState, batteryWarned);
        batteryWarned = next.warned;
        if (next.notify)
            Quickshell.execDetached(["notify-send", "-a", "Battery", "-u", "critical", "-i", "battery-caution", "Battery low · " + batteryPercent + "%", batteryHint]);
    }
    onHasBatteryChanged: Qt.callLater(checkBattery)
    onBatteryPercentChanged: Qt.callLater(checkBattery)
    onBatteryStateChanged: Qt.callLater(checkBattery)
    property int cpu: 0
    property int memory: 0
    property real previousTotal: 0
    property real previousIdle: 0
    property var cpuHistory: []
    property var memoryHistory: []
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property string outputGlyph: {
        var node = String(sink && sink.name ? sink.name : "") + " " + String(sink && sink.description ? sink.description : "");
        node = node.toLowerCase();
        if (node.indexOf("hdmi") >= 0) return "\uf028";
        if (node.indexOf("bluez") >= 0) return "\uf293";
        if (node.indexOf("pro-output") >= 0 || node.indexOf("analog-stereo") >= 0 || node.indexOf("headphone") >= 0 || node.indexOf("iem") >= 0) return "\uf025";
        return "\uf028";
    }
    readonly property var source: Pipewire.defaultAudioSource
    readonly property int volume: sink && sink.audio ? Math.round(sink.audio.volume * 100) : 0
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : false
    readonly property bool micMuted: source && source.audio ? source.audio.muted : true
    readonly property var players: Mpris.players.values
    property var preferredPlayer: null
    function selectPlayer(index) { preferredPlayer = index >= 0 && index < players.length ? players[index] : null; }
    readonly property var player: Media.choose(players, preferredPlayer)
    property string pendingMediaAction: ""
    function mediaAction(action) { return Media.act(player, action); }
    function requestMediaAction(action) {
        if (!Media.isAction(action)) return false;
        if (players.length === 0) {
            Quickshell.execDetached(["playerctl", action]);
            return true;
        }
        if (!dailySurface) return mediaAction(action);
        if (players.length === 1) return mediaAction(action);
        pendingMediaAction = action;
        dailySurface.showMediaPicker();
        return true;
    }
    function finishMediaChoice(chosen) {
        var action = pendingMediaAction;
        if (!action) { dailySurface.dismiss(); return false; }
        var target = chosen || Media.choose(players, null);
        preferredPlayer = chosen;
        pendingMediaAction = "";
        var done = Media.act(target, action);
        dailySurface.dismiss();
        return done;
    }
    function cancelMediaChoice() { pendingMediaAction = ""; dailySurface.dismiss(); }
    function cyclePlayer(step) { selectPlayer(Media.cycleIndex(players, preferredPlayer, step)); }
    readonly property string time: Qt.formatDateTime(clock.date, "hh:mm")
    readonly property string date: Qt.formatDateTime(clock.date, "ddd · dd MMM")

    function chooseWorkspace(id) {
        if (preview) previewWorkspace = id;
        else Quickshell.execDetached(["hyprctl", "dispatch", Hyprland.usingLua ? "hl.dsp.focus({workspace = " + id + "})" : "workspace " + id]);
    }
    function occupied(id) {
        var list = Hyprland.workspaces.values;
        for (var i = 0; i < list.length; ++i)
            if (list[i].id === id) return list[i].lastIpcObject && list[i].lastIpcObject.windows > 0;
        return false;
    }
    function setVolume(level) { if (sink && sink.audio) sink.audio.volume = Math.max(0, Math.min(100, level)) / 100; }
    function toggleMute() { if (sink && sink.audio) sink.audio.muted = !sink.audio.muted; }
    function toggleMic() { if (source && source.audio) source.audio.muted = !source.audio.muted; }

    readonly property var trayItems: SystemTray.items.values
    readonly property int micVolume: source && source.audio ? Math.round(source.audio.volume * 100) : 0
    property var outputs: []
    property var inputs: []
    property string selectedOutput: ""
    property string selectedInput: ""
    property string audioError: ""
    property var networkDevices: []
    property var defaultRoutes: []
    readonly property var activeConnection: {
        var connected = networkDevices.filter(function(d) { return d.connected && (d.type === "ethernet" || d.type === "wifi"); });
        var routes = defaultRoutes.slice().sort(function(a,b) { return (a.metric || 0) - (b.metric || 0); });
        for (var i = 0; i < routes.length; ++i)
            for (var j = 0; j < connected.length; ++j)
                if (routes[i].dev === connected[j].device) return connected[j];
        return connected.length ? connected[0] : null;
    }
    readonly property string connectionType: activeConnection ? activeConnection.type : "disconnected"
    readonly property string connectionLabel: activeConnection ? (connectionType === "ethernet" ? "Ethernet · " : "Wi-Fi · ") + activeConnection.name : "Disconnected"
    function refreshConnection() { networkStatus.running = true; routeStatus.running = true; }
    property var networks: []
    property bool wifiEnabled: false
    readonly property bool wifiConnected: networks.some(function(n) { return n.active; })
    property string networkMessage: ""
    property string pendingSecret: ""
    readonly property bool networkBusy: wifiList.running || wifiAction.running
    property var menuStack: []
    readonly property var menuEntries: {
        var model = menuStack.length > 1 ? childMenu.children : topMenu.children;
        return model ? model.values : [];
    }

    function setMicVolume(level) { if (source && source.audio) source.audio.volume = Math.max(0, Math.min(100, level)) / 100; }
    function refreshAudio() { outputsProbe.running = true; inputsProbe.running = true; }
    function readDevices(data, input) {
        try {
            var first = data.indexOf("\n");
            var selected = data.slice(0, first).trim();
            var devices = JSON.parse(data.slice(first + 1)).filter(function(d) { return !input || !d.name.endsWith(".monitor"); });
            if (input) { inputs = devices; selectedInput = selected; }
            else { outputs = devices; selectedOutput = selected; }
        } catch (e) { audioError = "Unable to read audio devices"; }
    }
    function chooseDevice(name, input) {
        if (deviceAction.running) return;
        audioError = "";
        deviceAction.command = ["pactl", input ? "set-default-source" : "set-default-sink", name];
        deviceAction.running = true;
    }
    function splitNmcli(line) {
        var parts = [], word = "", escaped = false;
        for (var i = 0; i < line.length; ++i) {
            var c = line[i];
            if (escaped) { word += c; escaped = false; }
            else if (c === "\\") escaped = true;
            else if (c === ":") { parts.push(word); word = ""; }
            else word += c;
        }
        parts.push(word);
        return parts;
    }
    function refreshWifi(scan) {
        refreshConnection();
        wifiRadio.running = true;
        if (wifiList.running) return;
        wifiList.command = ["nmcli", "-t", "-e", "yes", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "device", "wifi", "list", "--rescan", scan ? "yes" : "no"];
        wifiList.running = true;
    }
    function toggleWifi() {
        if (networkBusy) return;
        wifiAction.command = ["nmcli", "radio", "wifi", wifiEnabled ? "off" : "on"];
        wifiAction.running = true;
    }
    function connectWifi(ssid, password) {
        if (networkBusy) return;
        pendingSecret = password || "";
        wifiAction.stdinEnabled = pendingSecret !== "";
        wifiAction.command = ["nmcli", "--wait", "20"].concat(pendingSecret ? ["--ask"] : []).concat(["device", "wifi", "connect", ssid]);
        networkMessage = "Connecting to " + ssid + "…";
        wifiAction.running = true;
    }
    function openTray(item) {
        menuStack = item.menu ? [item.menu] : [];
    }
    function chooseTrayEntry(entry) {
        if (entry.hasChildren) menuStack = menuStack.concat([entry]);
        else { entry.triggered(); menuStack = []; }
    }
    function activateTray(item, button) {
        if (button === Qt.MiddleButton) item.secondaryActivate();
        else if (item.id && item.id.toLowerCase() === "steam") Quickshell.execDetached(["steam", "steam://open/main"]);
        else item.activate();
    }
    QsMenuOpener { id: topMenu; menu: shell.menuStack.length ? shell.menuStack[0] : null }
    QsMenuOpener { id: childMenu; menu: shell.menuStack.length > 1 ? shell.menuStack[shell.menuStack.length - 1] : null }
    Process {
        id: outputsProbe
        command: ["sh", "-c", "pactl get-default-sink; pactl -f json list sinks"]
        stdout: StdioCollector { onStreamFinished: shell.readDevices(text, false) }
    }
    Process {
        id: inputsProbe
        command: ["sh", "-c", "pactl get-default-source; pactl -f json list sources"]
        stdout: StdioCollector { onStreamFinished: shell.readDevices(text, true) }
    }
    Process {
        id: deviceAction
        onExited: function(code) { shell.audioError = code !== 0 ? "Could not switch device" : ""; shell.refreshAudio(); }
    }
    Process {
        id: networkStatus
        command: ["env", "LC_ALL=C", "nmcli", "-t", "-e", "yes", "-f", "DEVICE,TYPE,STATE,CONNECTION", "device", "status"]
        stdout: StdioCollector {
            onStreamFinished: shell.networkDevices = text.trim().split("\n").map(function(line) {
                var p = shell.splitNmcli(line);
                return {device:p[0], type:p[1], connected:p[2] === "connected", name:p[3] || p[0]};
            })
        }
    }
    Process {
        id: routeStatus
        command: ["ip", "-j", "route", "show", "default"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { shell.defaultRoutes = JSON.parse(text); }
                catch (e) { shell.defaultRoutes = []; }
            }
        }
    }
    Process {
        id: networkMonitor
        command: ["env", "LC_ALL=C", "nmcli", "monitor"]
        running: true
        stdout: SplitParser { onRead: { shell.refreshConnection(); wifiRadio.running = true; } }
        onExited: networkMonitorRestart.restart()
    }
    Timer {
        id: networkMonitorRestart
        interval: 3000
        onTriggered: { networkMonitor.running = true; shell.refreshConnection(); }
    }
    Process {
        id: wifiRadio
        command: ["nmcli", "-t", "-f", "WIFI", "general"]
        stdout: StdioCollector { onStreamFinished: shell.wifiEnabled = text.trim() === "enabled" }
    }
    Process {
        id: wifiList
        stdout: StdioCollector {
            onStreamFinished: {
                var found = {};
                text.trim().split("\n").forEach(function(line) {
                    var p = shell.splitNmcli(line);
                    if (p.length < 4 || !p[1]) return;
                    var next = {ssid:p[1], active:p[0] === "*", signal:Number(p[2]), secured:p[3] !== "" && p[3] !== "--"};
                    if (!found[next.ssid] || next.active || next.signal > found[next.ssid].signal && !found[next.ssid].active) found[next.ssid] = next;
                });
                shell.networks = Object.keys(found).map(function(key) { return found[key]; }).sort(function(a,b) { return Number(b.active) - Number(a.active) || b.signal - a.signal; });
            }
        }
        onExited: function(code) { if (code !== 0) shell.networkMessage = "NetworkManager unavailable or scan failed"; }
    }
    Process {
        id: wifiAction
        onStarted: {
            if (shell.pendingSecret) write(shell.pendingSecret + "\n");
            shell.pendingSecret = "";
            stdinEnabled = false;
        }
        stderr: StdioCollector { onStreamFinished: { if (text.trim()) shell.networkMessage = text.trim().replace(/^Error:\s*/, ""); } }
        onExited: function(code) {
            if (code === 0) shell.networkMessage = "Updated";
            else if (!shell.networkMessage || shell.networkMessage.indexOf("Connecting") === 0) shell.networkMessage = "Connection failed · check password or saved network";
            command = [];
            shell.pendingSecret = "";
            shell.refreshWifi(false);
        }
    }

    Component.onCompleted: { refreshConnection(); wifiRadio.running = true; }
    SystemClock { id: clock; precision: SystemClock.Seconds }
    PwObjectTracker { objects: [shell.sink, shell.source] }

    FileView {
        id: cpuProbe
        path: "/proc/stat"
        onLoaded: {
            var parts = text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
            var total = parts.slice(0, 8).reduce(function(a, b) { return a + b; }, 0);
            var idle = parts[3] + parts[4];
            if (shell.previousTotal && total > shell.previousTotal)
                shell.cpu = Math.round(100 * (1 - (idle - shell.previousIdle) / (total - shell.previousTotal)));
            shell.previousTotal = total;
            shell.previousIdle = idle;
            shell.cpuHistory = shell.cpuHistory.concat([shell.cpu]).slice(-48);
        }
    }
    FileView {
        id: memoryProbe
        path: "/proc/meminfo"
        onLoaded: {
            var content = text();
            var total = content.match(/MemTotal:\s+(\d+)/);
            var available = content.match(/MemAvailable:\s+(\d+)/);
            if (total && available) shell.memory = Math.round(100 * (1 - Number(available[1]) / Number(total[1])));
            shell.memoryHistory = shell.memoryHistory.concat([shell.memory]).slice(-48);
        }
    }
    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: { cpuProbe.reload(); memoryProbe.reload(); }
    }

    LazyLoader {
        active: !shell.preview
        component: DesktopBar { context: shell }
    }
    Instantiator {
        model: Quickshell.screens
        delegate: Component {
            PanelWindow {
                id: catcher
                required property var modelData
                readonly property var surface: shell.dailySurface
                readonly property rect panel: surface ? surface.panelRect : Qt.rect(0, 0, 0, 0)
                readonly property bool onBarScreen: modelData === shell.barScreen
                screen: modelData
                visible: !shell.preview && surface !== null && surface.openPanel !== ""
                anchors { top: true; left: true; right: true; bottom: true }
                implicitWidth: modelData.width
                implicitHeight: modelData.height
                color: "transparent"
                exclusiveZone: -1
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.namespace: "nocturne-catch"
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
                mask: Region {
                    width: modelData.width
                    height: modelData.height
                    regions: Region {
                        intersection: Intersection.Subtract
                        regions: [
                            Region { x: 0; y: 0; width: catcher.onBarScreen ? modelData.width : 0; height: catcher.onBarScreen ? shell.barHeight : 0 },
                            Region { x: catcher.panel.x; y: catcher.panel.y; width: catcher.onBarScreen ? catcher.panel.width : 0; height: catcher.onBarScreen ? catcher.panel.height : 0 }
                        ]
                    }
                }
                MouseArea { anchors.fill: parent; onClicked: shell.dailySurface.dismiss() }
            }
        }
    }
    LazyLoader {
        id: previewLoader
        active: shell.preview
        component: FloatingWindow {
            title: "Twilight Serpent · Nocturne"
            implicitWidth: 1480
            implicitHeight: 620
            color: Nocturne.abyss
            DailySurface { id: daily; anchors.fill: parent; context: shell; Component.onCompleted: shell.dailySurface = this }

        }
    }
}
