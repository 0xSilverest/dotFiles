import QtQuick
import QtTest
import ".."

TestCase {
    id: test
    name: "Scroll"
    when: windowShown
    width: 1600
    height: 900

    QtObject {
        id: center
        property var entries: [
            {id:1, app:"MAIL", summary:"One", body:"First letter", time:"14:02", urgency:1, live:null, image:"", icon:"", art:"", read:true, transient:false},
            {id:2, app:"MAIL", summary:"Two", body:"Second letter", time:"13:48", urgency:1, live:null, image:"", icon:"", art:"", read:true, transient:false},
            {id:3, app:"MAIL", summary:"Three", body:"Third letter", time:"13:31", urgency:2, live:null, image:"", icon:"", art:"", read:true, transient:false},
            {id:4, app:"MAIL", summary:"Four", body:"Fourth letter", time:"12:54", urgency:1, live:null, image:"", icon:"", art:"", read:true, transient:false},
            {id:5, app:"MAIL", summary:"Five", body:"Fifth letter", time:"12:40", urgency:1, live:null, image:"", icon:"", art:"", read:true, transient:false},
            {id:6, app:"MAIL", summary:"Six", body:"Sixth letter", time:"11:16", urgency:1, live:null, image:"", icon:"", art:"", read:true, transient:false},
            {id:7, app:"MAIL", summary:"Seven", body:"Seventh letter", time:"10:42", urgency:1, live:null, image:"", icon:"", art:"", read:true, transient:false},
            {id:8, app:"MAIL", summary:"Eight", body:"Eighth letter", time:"09:58", urgency:1, live:null, image:"", icon:"", art:"", read:true, transient:false}
        ]
        property bool quiet: false
        property int hoveredId: -1
        function clear() { entries = [] }
        function dismiss(id) { }
    }

    QtObject {
        id: audioCtx
        property var outputs: [
            {name:"one", description:"Built-in Audio"},
            {name:"two", description:"Focusrite Scarlett"},
            {name:"three", description:"WH-1000XM5"},
            {name:"four", description:"HDMI"},
            {name:"five", description:"Blue Yeti"},
            {name:"six", description:"USB DAC"},
            {name:"seven", description:"Legacy Analog"},
            {name:"eight", description:"Virtual Sink"}
        ]
        property var inputs: []
        property string selectedOutput: "two"
        property string selectedInput: ""
        property bool muted: false
        property bool micMuted: false
        property int volume: 64
        property int micVolume: 50
        property string audioError: ""
        function toggleMute() { }
        function toggleMic() { }
        function setVolume(value) { volume = value }
        function setMicVolume(value) { micVolume = value }
        function chooseDevice(name, input) { }
        function refreshAudio() { }
    }

    QtObject {
        id: wifiCtx
        property var networks: [
            {ssid:"One", active:true, signal:92, secured:true},
            {ssid:"Two", active:false, signal:84, secured:true},
            {ssid:"Three", active:false, signal:71, secured:false},
            {ssid:"Four", active:false, signal:64, secured:true},
            {ssid:"Five", active:false, signal:55, secured:true},
            {ssid:"Six", active:false, signal:48, secured:true},
            {ssid:"Seven", active:false, signal:36, secured:false},
            {ssid:"Eight", active:false, signal:28, secured:true},
            {ssid:"Nine", active:false, signal:19, secured:true},
            {ssid:"Ten", active:false, signal:8, secured:false}
        ]
        property bool wifiEnabled: true
        property bool networkBusy: false
        property string networkMessage: ""
        property string connectionLabel: "Wi-Fi · One"
        function toggleWifi() { }
        function refreshWifi(scan) { }
        function connectWifi(ssid, password) { }
    }

    QtObject {
        id: pickerCtx
        property var players: [
            {identity:"Strawberry", trackTitle:"Spain", trackArtist:"Chick Corea", isPlaying:true},
            {identity:"Spotify", trackTitle:"Nightcall", trackArtist:"Kavinsky", isPlaying:false},
            {identity:"mpv", trackTitle:"Blade Runner", trackArtist:"Hans Zimmer", isPlaying:false},
            {identity:"Firefox", trackTitle:"Ambient Mix", trackArtist:"YouTube", isPlaying:false},
            {identity:"VLC", trackTitle:"Kind of Blue", trackArtist:"Miles Davis", isPlaying:false},
            {identity:"Rhythmbox", trackTitle:"Blue in Green", trackArtist:"Miles Davis", isPlaying:false}
        ]
        property var preferredPlayer: null
        property string pendingMediaAction: "play-pause"
        function finishMediaChoice(player) { }
        function cancelMediaChoice() { }
    }

    QtObject {
        id: mediaCtx
        property int cycles: 0
        property var players: []
        property var preferredPlayer: null
        property var player: ({trackTitle:"Spain", trackArtist:"Chick Corea", isPlaying:true, canTogglePlaying:true, canGoNext:true, canGoPrevious:true, identity:"Strawberry"})
        property string pendingMediaAction: ""
        property int volume: 64
        property bool muted: false
        function mediaAction(action) { return true }
        function cyclePlayer(step) { cycles += step }
        function selectPlayer(index) { }
        function toggleMute() { }
        function setVolume(value) { volume = value }
    }


    QtObject {
        id: trayCtx
        property var trayItems: [
            {id:"network", title:"Network", tooltipTitle:"Nightjar · 92%", icon:"", hasMenu:true, onlyMenu:true, menu:null}
        ]
        property var menuStack: []
        property var menuEntries: [
            {text:"Disconnect", enabled:true, isSeparator:false, hasChildren:false, buttonType:0},
            {text:"Available networks", enabled:true, isSeparator:false, hasChildren:true},
            {text:"Connection information", enabled:true, isSeparator:false, hasChildren:false, buttonType:0},
            {text:"Edit connections…", enabled:true, isSeparator:false, hasChildren:false, buttonType:0},
            {text:"", enabled:false, isSeparator:true},
            {text:"Enable Wi-Fi", enabled:true, isSeparator:false, hasChildren:false, buttonType:1, checkState:2},
            {text:"Advanced settings", enabled:true, isSeparator:false, hasChildren:false, buttonType:0},
            {text:"Forget this network", enabled:false, isSeparator:false, hasChildren:false, buttonType:0},
            {text:"Restart networking", enabled:true, isSeparator:false, hasChildren:false, buttonType:0},
            {text:"Show connection log", enabled:true, isSeparator:false, hasChildren:false, buttonType:0}
        ]
        function openTray(item) { menuStack = [item] }
        function chooseTrayEntry(entry) { }
        function activateTray(item, button) { }
    }

    QtObject {
        id: launcherCtx
        property var results: []
        property string mode: "apps"
        property string query: ""
        property var pinnedIds: []
        property string modeError: ""
        property bool opened: true
        property bool terminalRun: false
        function show(mode) { }
        function close() { }
        function launch(index) { }
        function launchTerminal(index) { }
        function sessionAction(action) { }
        function isPinned(id) { return false }
        function togglePin(id) { }
        Component.onCompleted: {
            var list = [];
            for (var i = 0; i < 40; ++i)
                list.push({id:"app" + i, name:"Application " + (i + 1), icon:"", genericName:"", keywords:[], noDisplay:false});
            results = list;
        }
    }

    NotificationPanel { id: letters; x: 0; y: 0; center: center }
    AudioPanel { id: audio; x: 400; y: 0; context: audioCtx }
    WifiPanel { id: wifi; x: 800; y: 0; context: wifiCtx }
    PlayerPicker { id: picker; x: 1200; y: 0; width: 330; height: 380; context: pickerCtx }
    MediaPanel { id: media; x: 400; y: 560; context: mediaCtx }
    TrayPanel { id: tray; x: 1200; y: 560; context: trayCtx }
    Item {
        id: escapeHost
        width: 100
        height: 100
        property int escapes: 0
        Keys.onEscapePressed: escapes++
        TrayPanel { id: escapeTray; anchors.fill: parent; context: trayCtx }
    }
    LauncherPanel { id: launcher; x: 800; y: 560; width: 440; height: 600; maximumHeight: 600; context: launcherCtx }

    function findView(item) {
        for (var i = 0; i < item.children.length; ++i) {
            var child = item.children[i];
            if (child.contentY !== undefined && child.contentHeight !== undefined && child.model !== undefined)
                return child;
            var found = findView(child);
            if (found) return found;
        }
        return null;
    }


    function test_audio_keys() {
        var view = findView(audio);
        verify(view !== null);
        audio.forceActiveFocus();
        wait(20);
        view.contentY = 0;
        keyClick(Qt.Key_J);
        compare(Math.round(view.contentY), 80);
        keyClick(Qt.Key_K);
        compare(Math.round(view.contentY), 0);
    }

    function test_wifi_keys() {
        var view = findView(wifi);
        verify(view !== null);
        wifi.forceActiveFocus();
        wait(20);
        view.contentY = 0;
        keyClick(Qt.Key_J);
        compare(Math.round(view.contentY), 80);
        keyClick(Qt.Key_K);
        compare(Math.round(view.contentY), 0);
    }

    function test_picker_keys() {
        var view = findView(picker);
        verify(view !== null);
        picker.forceActiveFocus();
        wait(20);
        keyClick(Qt.Key_J);
        compare(view.currentIndex, 1);
        keyClick(Qt.Key_K);
        compare(view.currentIndex, 0);
    }

    function test_letters_keys() {
        var view = findView(letters);
        verify(view !== null);
        letters.forceActiveFocus();
        wait(20);
        view.contentY = 0;
        keyClick(Qt.Key_J);
        compare(Math.round(view.contentY), 80);
        keyClick(Qt.Key_Down);
        compare(Math.round(view.contentY), 160);
        keyClick(Qt.Key_K);
        compare(Math.round(view.contentY), 80);
        keyClick(Qt.Key_Up);
        compare(Math.round(view.contentY), 0);
        keyClick(Qt.Key_End);
        compare(Math.round(view.contentY), Math.round(view.contentHeight - view.height));
        keyClick(Qt.Key_Home);
        compare(Math.round(view.contentY), 0);
    }





    function test_tray_menu_keys() {
        tray.openMenu(trayCtx.trayItems[0]);
        wait(50);
        var view = findView(tray);
        verify(view !== null);
        compare(view.currentIndex, -1);
        keyClick(Qt.Key_J);
        compare(view.currentIndex, 0);
        keyClick(Qt.Key_J);
        compare(view.currentIndex, 1);
        keyClick(Qt.Key_K);
        compare(view.currentIndex, 0);
        keyClick(Qt.Key_End);
        compare(view.currentIndex, 9);
        keyClick(Qt.Key_Home);
        compare(view.currentIndex, 0);
        keyClick(Qt.Key_PageDown);
        compare(view.currentIndex > 0, true);
        tray.closeMenu();
    }

    function test_tray_escape_dismisses() {
        escapeHost.escapes = 0;
        escapeTray.closeMenu();
        escapeTray.forceActiveFocus();
        wait(20);
        keyClick(Qt.Key_Escape);
        compare(escapeHost.escapes, 1);
    }

    function test_tray_escape_closes_menu_first() {
        escapeHost.escapes = 0;
        escapeTray.openMenu(trayCtx.trayItems[0]);
        wait(50);
        var view = findView(escapeTray);
        verify(view !== null);
        verify(view.activeFocus);
        keyClick(Qt.Key_Escape);
        compare(escapeHost.escapes, 0);
        compare(escapeTray.expandedId, "");
        keyClick(Qt.Key_Escape);
        compare(escapeHost.escapes, 1);
    }

    function test_launcher_keys() {
        launcherCtx.mode = "apps";
        launcher.reset();
        wait(50);
        keyClick(Qt.Key_Down);
        compare(launcher.selectedIndex, 1);
        keyClick(Qt.Key_Up);
        compare(launcher.selectedIndex, 0);
        keyClick(Qt.Key_PageDown);
        compare(launcher.selectedIndex > 1, true);
        keyClick(Qt.Key_PageUp);
        compare(launcher.selectedIndex, 0);
        keyClick(Qt.Key_J, Qt.ControlModifier);
        compare(launcher.selectedIndex, 1);
        keyClick(Qt.Key_J);
        compare(launcherCtx.query, "j");
    }

    function test_launcher_session_keys() {
        launcherCtx.mode = "session";
        launcher.reset();
        wait(50);
        launcher.forceActiveFocus();
        wait(20);
        compare(launcher.sessionIndex, 0);
        keyClick(Qt.Key_Right);
        compare(launcher.sessionIndex, 1);
        keyClick(Qt.Key_Left);
        compare(launcher.sessionIndex, 0);
        keyClick(Qt.Key_Tab);
        compare(launcher.sessionIndex, 1);
    }

    function test_media_jk_cycles_player() {
        media.forceActiveFocus();
        wait(20);
        mediaCtx.cycles = 0;
        keyClick(Qt.Key_J);
        compare(mediaCtx.cycles, 1);
        keyClick(Qt.Key_K);
        compare(mediaCtx.cycles, 0);
        keyClick(Qt.Key_Down);
        compare(mediaCtx.cycles, 1);
        keyClick(Qt.Key_Up);
        compare(mediaCtx.cycles, 0);
    }
}
