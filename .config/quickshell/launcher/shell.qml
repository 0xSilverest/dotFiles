import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import "palette"

ShellRoot {
    id: root
    property var targetScreen: null
    property real reveal: model.opened ? 1 : 0
    function pickScreen() {
        var monitor = Hyprland.focusedMonitor;
        return Quickshell.screens.find(screen => monitor && screen.name === monitor.name) || Quickshell.screens[0] || null;
    }
    Behavior on reveal { NumberAnimation { duration: model.opened ? 140 : 90; easing.type: Easing.OutCubic } }
    LauncherModel {
        id: model
        onFocusRequested: {
            root.targetScreen = root.pickScreen();
            Quickshell.execDetached(["quickshell", "ipc", "--path", Quickshell.env("HOME") + "/.config/quickshell/shell.qml", "call", "nocturne", "close"]);
        }
    }
    Component.onCompleted: {
        var mode = Quickshell.env("QS_LAUNCHER_MODE");
        if (mode) model.show(mode);
    }
    IpcHandler {
        target: "launcher"
        function toggle(): void { model.toggleMode("apps"); }
        function apps(): void { model.toggleMode("apps"); }
        function windows(): void { model.toggleMode("windows"); }
        function session(): void { model.toggleMode("session"); }
        function run(): void { model.toggleMode("run"); }
        function web(): void { model.toggleMode("web"); }
        function routines(): void { model.toggleMode("routines"); }
        function close(): void { model.close(); }
        function state(): string {
            return JSON.stringify({opened:model.opened, mode:model.mode, query:model.query,
                topIds:model.results.slice(0,8).map(entry => entry.id), pins:model.pinnedIds,
                usagePath:model.usagePath, usageHistory:model.usageHistory, usingLua:Hyprland.usingLua,
                focusStatus:model.focusStatus, pendingFocus:model.pendingFocus,
                results:model.results.length, selected:launcherView.selectedIndex,
                screen:overlay.screen ? overlay.screen.name : "", primary:Nocturne.gold});
        }
    }
    Connections {
        target: Hyprland
        function onFocusedMonitorChanged() { if (model.opened) root.targetScreen = root.pickScreen(); }
    }
    PanelWindow {
        id: overlay
        visible: model.opened || root.reveal > 0
        screen: root.targetScreen || root.pickScreen()
        anchors { top: true; bottom: true; left: true; right: true }
        exclusiveZone: 0
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "twilight-launcher"
        WlrLayershell.keyboardFocus: model.opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        onVisibleChanged: { if (visible) Qt.callLater(function() { launcherView.reset(); }); }
        MouseArea { anchors.fill: parent; onClicked: model.close() }
        LauncherPanel {
            id: launcherView
            context: model
            showSessionButtons: false
            showModeControls: false
            maximumHeight: overlay.height - 40
            width: Math.min(440, parent.width - 32)
            height: Math.min(implicitHeight, maximumHeight)
            anchors.centerIn: parent
            opacity: root.reveal
            scale: 0.98 + 0.02 * root.reveal
            MouseArea { anchors.fill: parent; z: -1 }
        }
    }
}
