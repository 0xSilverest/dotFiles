import QtQuick
import QtQuick.Controls
import "palette"

Item {
    id: root
    required property var context
    property string openPanel: ""
    onOpenPanelChanged: context.notifications.opened = openPanel === "letters"
    property var trigger: null
    property bool exhibit: false
    property bool desktop: false
    readonly property bool pickingPlayer: openPanel === "media" && context.pendingMediaAction !== ""
    readonly property real panelWidth: pickingPlayer ? 560 : openPanel === "media" ? 440 : openPanel === "vitals" ? 350 : openPanel === "home" ? 440 : openPanel === "tray" ? 304 : openPanel === "calendar" ? 400 : 370
    readonly property real pickerHeight: 393
    readonly property real panelLeft: {
        if (pickingPlayer) return Math.round((width - panelWidth) / 2);
        if (!trigger) return 16;
        var p = trigger.mapToItem(root, trigger.width / 2, 0);
        return Math.max(12, Math.min(width - panelWidth - 12, p.x - panelWidth / 2));
    }
    readonly property real panelTop: {
        if (pickingPlayer) return Math.max(24, Math.round((height - pickerHeight) / 2));
        return exhibit ? 136 : desktop ? context.barHeight + 8 : 82;
    }
    readonly property real panelHeight: Math.min(height - panelTop - 45, deck.item ? deck.item.implicitHeight : 0)
    readonly property rect panelRect: Qt.rect(panelLeft, panelTop, panelWidth, panelHeight)
    focus: true
    function focusPanel() {
        if (!deck.item) { forceActiveFocus(); return; }
        if (openPanel === "media") deck.item.focusControls();
        else if (openPanel !== "home") deck.item.forceActiveFocus();
    }
    function showMediaPicker() {
        if (openPanel !== "media") showPanel("media", surface.panelTrigger("media"));
        Qt.callLater(function() { root.focusPanel(); });
    }
    function openNamedPanel(name) {
        var item = surface.panelTrigger(name);
        if (item) showPanel(name, item);
        else if (!name) dismiss();
    }
    function dismiss() {
        openPanel = "";
        context.pendingMediaAction = "";
        context.menuStack = [];
        if (context.launcher.opened) context.launcher.close();
    }
    function showPanel(name, item) {
        if (openPanel === name) { dismiss(); return; }
        if (context.launcher.opened) context.launcher.close();
        context.menuStack = [];
        trigger = item;
        if (name !== "media") context.pendingMediaAction = "";
        openPanel = name;
        if (name === "home") context.launcher.show("apps");
        if (name === "output" || name === "input") context.refreshAudio();
        if (name === "wifi") context.refreshWifi(false);
        forceActiveFocus();
        Qt.callLater(function() { root.focusPanel(); });
    }
    Keys.onEscapePressed: dismiss()
    Connections {
        enabled: !root.desktop
        target: root.Window.window
        function onActiveChanged() {
            var window = root.Window.window;
            if (window && !window.active) root.dismiss();
        }
    }

    Rectangle { anchors.fill: parent; color: Nocturne.abyss; visible: !root.desktop }
    MouseArea {
        z: root.exhibit ? 2.5 : 0
        anchors.fill: parent
        visible: root.openPanel !== ""
        onClicked: root.dismiss()
    }
    SerpentSurface {
        id: surface
        z: 2
        width: parent.width / (root.desktop ? root.context.barScale : 1)
        scale: root.desktop ? root.context.barScale : 1
        transformOrigin: Item.TopLeft
        height: root.exhibit ? parent.height : 74
        context: root.context
        showcase: root.exhibit
        selectedDrawer: root.openPanel
        onPanelRequested: function(name, item) {
            if (root.exhibit && name === "home") surface.focusLauncher();
            else if (!root.exhibit) root.showPanel(name, item);
        }
    }
    Rectangle {
        id: scrim
        anchors.fill: parent
        z: 2.4
        color: Nocturne.abyss
        opacity: root.pickingPlayer ? 0.55 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        MouseArea { anchors.fill: parent; onClicked: root.dismiss() }
    }
    Item {
        z: 3
        x: root.panelLeft
        y: root.panelTop
        width: root.panelWidth
        height: root.panelHeight
        visible: root.openPanel !== ""
        MouseArea { anchors.fill: parent }
        Loader {
            id: deck
            anchors.fill: parent
            onLoaded: { panelArrival.restart(); panelPop.restart(); root.focusPanel(); }
            active: root.openPanel !== ""
            sourceComponent: {
                switch (root.openPanel) {
                    case "letters": return notificationPanel;
                    case "home": return homePanel;
                    case "media": return mediaPanel;
                    case "vitals": return vitalPanel;
                    case "output": case "input": return audioPanel;
                    case "wifi": return wifiPanel;
                    case "tray": return trayPanel;
                    case "battery": return batteryPanel;
                    case "calendar": return calendarPanel;
                }
                return null;
            }
        }
        NumberAnimation {
            id: panelArrival
            target: deck.item
            property: "opacity"
            from: 0
            to: 1
            duration: 150
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            id: panelPop
            target: deck.item
            property: "scale"
            from: root.pickingPlayer ? 0.96 : 1
            to: 1
            duration: 160
            easing.type: Easing.OutCubic
        }
        DeckButton {
            x: parent.width - 40
            y: -13
            width: 27
            height: 27
            text: "×"
            visible: !root.pickingPlayer && root.openPanel !== "home"
            Accessible.name: "Close panel"
            onClicked: root.dismiss()
        }
    }
    Component { id: notificationPanel; NotificationPanel { center: root.context.notifications } }
    Component { id: mediaPanel; MediaPanel { context: root.context } }
    Component { id: vitalPanel; VitalPanel { context: root.context } }
    Component { id: homePanel; LauncherPanel { context: root.context.launcher; showSessionButtons: true; showModeControls: true; maximumHeight: root.height - (root.exhibit ? 181 : root.desktop ? root.context.barHeight + 53 : 127) } }
    Component { id: audioPanel; AudioPanel { context: root.context; microphone: root.openPanel === "input" } }
    Component { id: wifiPanel; WifiPanel { context: root.context } }
    Component { id: batteryPanel; BatteryPanel { context: root.context } }
    Component { id: calendarPanel; CalendarPanel { context: root.context } }
    Component {
        id: trayPanel
        TrayPanel {
            context: root.context
            onActivated: root.dismiss()
        }
    }
    Connections {
        target: root.context.launcher
        function onDismissed() { if (root.openPanel === "home") root.dismiss(); }
    }
    Timer {
        interval: 1800
        repeat: true
        running: root.openPanel === "output" || root.openPanel === "input"
        onTriggered: root.context.refreshAudio()
    }
    Timer {
        interval: 6000
        repeat: true
        running: root.openPanel === "wifi"
        onTriggered: root.context.refreshWifi(false)
    }
    DeckText {
        x: 28
        y: 100
        visible: !root.desktop && !root.exhibit && root.openPanel === ""
        text: "NOCTURNE  /  Click a bar control to unfold its panel."
        color: Nocturne.muted
    }
    DeckButton {
        visible: !root.desktop
        z: 5
        anchors.left: parent.left
        anchors.leftMargin: 20
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 10
        height: 27
        text: root.exhibit ? "← Compact shell" : "Original showcase →"
        onClicked: { root.dismiss(); root.exhibit = !root.exhibit; if (root.exhibit) surface.focusLauncher(); }
    }
}
