import QtQuick
import QtQuick.Controls
import "Scroll.js" as Scroll
import "palette"

Rectangle {
    id: root
    required property var context
    property string picked: ""
    property bool secured: false
    implicitWidth: 370
    implicitHeight: 137 + Math.min(5, context.networks.length) * 43 + (picked ? secured ? 88 : 46 : 0)
    color: Nocturne.bg
    radius: 22
    border.color: Nocturne.goldDim
    focus: true

    function scrollKey(event) {
        var key = event.key;
        if (key === Qt.Key_Down || key === Qt.Key_J) Scroll.down(networks);
        else if (key === Qt.Key_Up || key === Qt.Key_K) Scroll.up(networks);
        else if (key === Qt.Key_PageDown) Scroll.pageDown(networks);
        else if (key === Qt.Key_PageUp) Scroll.pageUp(networks);
        else if (key === Qt.Key_Home) Scroll.top(networks);
        else if (key === Qt.Key_End) Scroll.bottom(networks);
        else return false;
        event.accepted = true;
        return true;
    }

    Keys.onPressed: function(event) { root.scrollKey(event); }
    Component.onCompleted: forceActiveFocus()

    DeckText { x: 22; y: 23; text: "NETWORK"; color: Nocturne.gold; font.letterSpacing: 1.5 }
    DeckButton { x: parent.width - 153; y: 14; width: 55; text: root.context.wifiEnabled ? "On" : "Off"; chosen: root.context.wifiEnabled; enabled: !root.context.networkBusy; onClicked: root.context.toggleWifi() }
    DeckButton { x: parent.width - 91; y: 14; width: 51; text: "Scan"; enabled: root.context.wifiEnabled && !root.context.networkBusy; onClicked: root.context.refreshWifi(true) }
    DeckText { x: 22; y: 67; width: parent.width - 44; text: root.context.networkBusy ? "Working…" : root.context.networkMessage || root.context.connectionLabel || "Disconnected"; font.pixelSize: 10; wrapMode: Text.Wrap; maximumLineCount: 2 }
    DeckText { x: 22; y: 94; text: "WI-FI NETWORKS"; font.pixelSize: 9; font.letterSpacing: 1 }
    ListView {
        id: networks
        x: 22
        y: 112
        width: parent.width - 44
        height: Math.max(0, Math.min(5, root.context.networks.length) * 43 - 6)
        spacing: 6
        snapMode: ListView.SnapToItem
        model: root.context.networks
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
        delegate: DeckButton {
            required property var modelData
            width: ListView.view.width
            height: 37
            text: (modelData.active ? "●  " : "") + modelData.ssid + "  ·  " + modelData.signal + "%" + (modelData.secured ? "  ⌑" : "")
            chosen: modelData.active || root.picked === modelData.ssid
            enabled: !root.context.networkBusy
            onClicked: {
                root.picked = modelData.ssid;
                root.secured = modelData.secured;
                password.clear();
            }
        }
    }
    ScrollEdges { view: networks; rightInset: 0 }
    Column {
        x: 22
        y: networks.y + networks.height + 12
        width: parent.width - 44
        spacing: 8
        visible: root.picked !== ""
        TextField {
            id: password
            width: parent.width
            height: 34
            visible: root.secured
            placeholderText: "Password · leave empty for saved network"
            echoMode: TextInput.Password
            color: Nocturne.fg
            placeholderTextColor: Nocturne.muted
            font.family: "Liberation Mono"
            font.pixelSize: 10
            background: Rectangle { radius: 9; color: Nocturne.surface1; border.color: password.activeFocus ? Nocturne.goldDeep : Nocturne.plum }
            onAccepted: connectButton.clicked()
        }
        DeckButton {
            id: connectButton
            width: parent.width
            text: "Connect to " + root.picked
            chosen: true
            enabled: !root.context.networkBusy
            onClicked: { root.context.connectWifi(root.picked, password.text); password.clear(); }
        }
    }
    DeckText { x: 22; y: 116; width: parent.width - 44; visible: !root.context.networks.length; text: root.context.wifiEnabled ? "No networks found · try Scan" : "Turn Wi-Fi on to discover networks" }
}
