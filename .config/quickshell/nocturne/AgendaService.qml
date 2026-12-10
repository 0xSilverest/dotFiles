import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick
import "Agenda.js" as Agenda
import "Windows.js" as Windows

Item {
    id: service
    property bool active: true
    property var snapshot: null
    property var dayMeetings: []
    property string dayDate: ""
    property string lastError: ""
    property real now: Date.now()
    readonly property bool helperRunning: helper.running
    readonly property var meetings: snapshot ? snapshot.meetings : []
    readonly property var next: Agenda.nextMeeting(meetings, now)
    signal reminderFired(var meeting)

    function send(line) {
        if (helper.running) helper.write(line + "\n");
    }
    function hide(id) { send("hide " + id); }
    function hideSeries(id) { send("hide-series " + id); }
    function seenGmail() { send("seen gmail"); }
    function requestMonth(ym) { send("month " + ym); }
    function requestDay(date) { dayDate = date; send("day " + date); }
    function addEvent(event) { lastError = ""; send("add " + JSON.stringify(event)); }
    function updateEvent(event) { lastError = ""; send("update " + JSON.stringify(event)); }
    function deleteEvent(ownId) { lastError = ""; send("delete " + ownId); }
    function refresh() { send("refresh"); }
    function join(link) {
        if (link) Quickshell.execDetached(["xdg-open", link]);
    }
    function openThunderbird() {
        var all = Hyprland.toplevels.values;
        for (var i = 0; i < all.length; i++) {
            var ipc = all[i].lastIpcObject;
            if (ipc && String(ipc["class"] || "").toLowerCase().indexOf("thunderbird") >= 0) {
                var command = Windows.focusCommand(String(ipc.address || all[i].address || ""), Hyprland.usingLua);
                if (command.length) { Quickshell.execDetached(command); return; }
            }
        }
        Quickshell.execDetached(["thunderbird"]);
    }
    function receive(line) {
        var message;
        try { message = JSON.parse(line); }
        catch (e) { return; }
        if (message.type === "snapshot") {
            var flips = Agenda.reminderFlips(snapshot ? snapshot.meetings : null, message.meetings);
            snapshot = message;
            if (dayDate) send("day " + dayDate);
            for (var i = 0; i < flips.length; i++) reminderFired(flips[i]);
        } else if (message.type === "day") {
            if (message.date === dayDate) dayMeetings = message.meetings;
        } else if (message.type === "error") {
            lastError = message.message;
        }
    }

    Process {
        id: helper
        command: ["python3", decodeURIComponent(String(Qt.resolvedUrl("agenda/agendad.py")).replace(/^file:\/\//, ""))]
        running: service.active
        stdinEnabled: true
        stdout: SplitParser { onRead: data => service.receive(data) }
        stderr: SplitParser { onRead: data => console.warn("agendad: " + data) }
        onExited: if (service.active) restart.restart()
    }
    Timer {
        id: restart
        interval: 3000
        onTriggered: helper.running = service.active
    }
    Timer {
        interval: 15000
        repeat: true
        running: service.active
        onTriggered: service.now = Date.now()
    }
}
