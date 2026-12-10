import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import "Search.js" as Search
import "Usage.js" as Usage
import "Windows.js" as Windows
import "Actions.js" as Actions

Item {
    id: root
    visible: false
    property bool opened: false
    property string mode: "apps"
    property string query: ""
    property var usageHistory: ({})
    property var pinnedIds: []
    property var commandHistory: []
    property var urlHistory: []
    property var executableNames: []
    property var routines: []
    property bool terminalRun: false
    property string modeError: ""
    property var windowSnapshot: []
    property string pendingFocus: ""
    property string focusStatus: ""
    property string storagePath: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/quickshell/nocturne-launcher.json"
    readonly property string usagePath: storage.path
    readonly property var windowEntries: Windows.entries(windowSnapshot, appClass => DesktopEntries.heuristicLookup(appClass))
    readonly property var results: {
        if (mode === "session") return [];
        if (mode === "run") return Actions.runResults(executableNames, commandHistory, query, Search.search);
        if (mode === "web") return Actions.webResults(urlHistory, query, Search.search);
        if (mode === "routines") return Search.search(routines, query);
        var found = Search.search(mode === "windows" ? windowEntries : DesktopEntries.applications.values, query, mode === "apps" ? usageHistory : null);
        if (mode !== "apps" || query.trim()) return found;
        return found.filter(function(app) { return root.pinnedIds.indexOf(app.id) !== -1; }).concat(found.filter(function(app) { return root.pinnedIds.indexOf(app.id) === -1; }));
    }
    signal focusRequested()
    signal dismissed()

    function readState(text) {
        try {
            var data = JSON.parse(text);
            if (data.version !== 2) return;
            usageHistory = Usage.decode(JSON.stringify(data.history));
            pinnedIds = Array.isArray(data.pins) ? data.pins.filter(function(id) { return typeof id === "string"; }) : [];
            commandHistory = Array.isArray(data.commands) ? data.commands.filter(function(command) { return typeof command === "string"; }) : [];
            urlHistory = Array.isArray(data.urls) ? data.urls.filter(function(url) { return typeof url === "string"; }) : legacyUrls.text().split(/\r?\n/).filter(Boolean);
        } catch (e) {}
    }
    function saveState() { storage.setText(JSON.stringify({version:2, history:JSON.parse(Usage.encode(usageHistory)), pins:pinnedIds, commands:commandHistory, urls:urlHistory})); }
    function isPinned(id) { return pinnedIds.indexOf(id) !== -1; }
    function togglePin(id) {
        pinnedIds = isPinned(id) ? pinnedIds.filter(function(value) { return value !== id; }) : pinnedIds.concat([id]);
        saveState();
    }
    function show(requestedMode) {
        focusDelay.stop();
        pendingFocus = "";
        mode = ["apps", "windows", "session", "run", "web", "routines"].indexOf(requestedMode) !== -1 ? requestedMode : "apps";
        modeError = "";
        query = "";
        opened = true;
        if (mode === "windows") refreshWindows.restart();
        if (mode === "run" && !executableNames.length) commandQuery.running = true;
        if (mode === "routines") routineQuery.running = true;
        focusRequested();
    }
    function toggleMode(requestedMode) {
        if (opened && mode === requestedMode) close();
        else show(requestedMode);
    }
    function close() { opened = false; dismissed(); }
    function launchTerminal(index) { launch(index, true); }
    function launch(index, forceTerminal) {
        var app = results[index];
        if (!app) return;
        if (mode === "run") {
            var command = app.command;
            if (!command) return;
            Quickshell.execDetached({command:Actions.runCommand(command, forceTerminal === true || terminalRun), workingDirectory:Quickshell.env("HOME")});
            commandHistory = [command].concat(commandHistory.filter(function(value) { return value !== command; })).slice(0,100);
            saveState();
            close();
            return;
        }
        if (mode === "web") {
            Quickshell.execDetached(["xdg-open", app.url]);
            urlHistory = [app.url].concat(urlHistory.filter(function(value) { return value !== app.url; })).slice(0,100);
            saveState();
            close();
            return;
        }
        if (mode === "routines") {
            Quickshell.execDetached(["chrono-overlay", app.routine]);
            close();
            return;
        }
        if (mode === "windows") {
            if (!windowSnapshot.some(function(window) { return window.address === app.id; })) { refreshWindows.restart(); return; }
            pendingFocus = app.id;
            close();
            focusDelay.restart();
            return;
        }
        if (app.runInTerminal) Quickshell.execDetached({command:["kitty", "--"].concat(Array.from(app.command)), workingDirectory:app.workingDirectory || Quickshell.env("HOME")});
        else app.execute();
        usageHistory = Usage.record(usageHistory, app.id, Date.now());
        saveState();
        close();
    }
    function sessionAction(action) {
        var commands = {
            lock:["bash", Quickshell.env("HOME") + "/.config/hypr/scripts/lock-session"],
            logout:["hyprctl", "dispatch", Hyprland.usingLua ? "hl.dsp.exit()" : "exit"],
            restart:["systemctl", "reboot"],
            shutdown:["systemctl", "poweroff"]
        };
        if (!commands[action]) return;
        close();
        Quickshell.execDetached(commands[action]);
    }
    FileView {
        id: storage
        path: root.storagePath
        blockLoading: true
        atomicWrites: true
        watchChanges: true
        printErrors: false
        onLoaded: root.readState(text())
        onFileChanged: reload()
    }
    FileView {
        id: legacy
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/quickshell/by-shell/b7713c060f47491e86c4dde651a98a49/launcher-usage.json"
        blockLoading: true
        printErrors: false
    }
    FileView {
        id: legacyUrls
        path: Quickshell.env("HOME") + "/.local/share/rofi-firefox/url_history.txt"
        blockLoading: true
        printErrors: false
    }
    Process {
        id: commandQuery
        command: ["bash", "-c", "comm -23 <(compgen -c | LC_ALL=C sort -u) <(compgen -k | LC_ALL=C sort -u)"]
        stdout: StdioCollector { onStreamFinished: root.executableNames = text.split(/\r?\n/).filter(Boolean) }
        onExited: function(code) { if (code !== 0) root.modeError = "Could not list commands · you can still type one"; }
    }
    Process {
        id: routineQuery
        command: ["chrono-overlay", "--list"]
        stdout: StdioCollector { onStreamFinished: root.routines = Actions.routineEntries(text) }
        onExited: function(code) { if (code !== 0) root.modeError = "Could not load routines"; }
    }
    Component.onCompleted: {
        if (storage.text().trim()) readState(storage.text());
        else { usageHistory = Usage.decode(legacy.text()); urlHistory = legacyUrls.text().split(/\r?\n/).filter(Boolean); }
    }
    Process {
        id: windowQuery
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { var data = JSON.parse(text); if (Array.isArray(data)) root.windowSnapshot = data; }
                catch (e) { root.focusStatus = "Could not read open windows"; }
            }
        }
    }
    Process {
        id: windowFocus
        stdout: StdioCollector { onStreamFinished: root.focusStatus = text.trim() }
        stderr: StdioCollector { onStreamFinished: { if (text.trim()) root.focusStatus = text.trim(); } }
    }
    Timer {
        id: focusDelay
        interval: 110
        onTriggered: {
            var address = root.pendingFocus;
            root.pendingFocus = "";
            if (!root.opened && root.windowSnapshot.some(function(window) { return window.address === address; })) {
                var command = Windows.focusCommand(address, Hyprland.usingLua);
                if (command.length) { windowFocus.command = command; windowFocus.running = true; }
            }
        }
    }
    Timer {
        id: refreshWindows
        interval: 60
        onTriggered: {
            if (windowQuery.running) restart();
            else if (root.opened && root.mode === "windows") windowQuery.running = true;
        }
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (root.opened && root.mode === "windows" && ["activewindowv2", "windowtitlev2", "openwindow", "closewindow", "movewindow", "movewindowv2"].indexOf(event.name) >= 0) refreshWindows.restart();
        }
    }
}
