import QtQuick
import QtQuick.Controls
import "Scroll.js" as Scroll
import "palette"

Rectangle {
    id: root
    required property var context
    property bool microphone: false
    readonly property var devices: microphone ? context.inputs : context.outputs
    readonly property string selected: microphone ? context.selectedInput : context.selectedOutput
    readonly property bool muted: microphone ? context.micMuted : context.muted
    readonly property int volume: microphone ? context.micVolume : context.volume
    implicitWidth: 370
    implicitHeight: 172 + Math.min(4, devices.length) * 45
    color: Nocturne.bg
    radius: 22
    border.color: Nocturne.goldDim
    focus: true

    function scrollKey(event) {
        var key = event.key;
        if (key === Qt.Key_Down || key === Qt.Key_J) Scroll.down(deviceList);
        else if (key === Qt.Key_Up || key === Qt.Key_K) Scroll.up(deviceList);
        else if (key === Qt.Key_PageDown) Scroll.pageDown(deviceList);
        else if (key === Qt.Key_PageUp) Scroll.pageUp(deviceList);
        else if (key === Qt.Key_Home) Scroll.top(deviceList);
        else if (key === Qt.Key_End) Scroll.bottom(deviceList);
        else return false;
        event.accepted = true;
        return true;
    }

    Keys.onPressed: function(event) { root.scrollKey(event); }
    Component.onCompleted: forceActiveFocus()

    DeckText { x: 22; y: 22; text: root.microphone ? "MICROPHONE" : "SOUND OUTPUT"; color: Nocturne.gold; font.letterSpacing: 1.5 }
    DeckButton {
        x: 22
        y: 57
        width: 42
        text: root.microphone ? root.muted ? "\uf131" : "\uf130" : root.muted ? "\ueee8" : "\uf028"
        contentItem: Text { text: parent.text; color: root.muted ? Nocturne.gold : Nocturne.lavender; font.family: "Symbols Nerd Font Mono"; font.pixelSize: 16; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
        chosen: root.muted
        Accessible.name: root.muted ? "Unmute" : "Mute"
        onClicked: root.microphone ? root.context.toggleMic() : root.context.toggleMute()
    }
    Slider {
        id: level
        x: 76
        y: 57
        width: parent.width - 143
        height: 34
        from: 0
        to: 100
        value: root.volume
        Accessible.name: root.microphone ? "Microphone volume" : "Output volume"
        onMoved: root.microphone ? root.context.setMicVolume(Math.round(value)) : root.context.setVolume(Math.round(value))
        background: Rectangle {
            x: level.leftPadding
            y: level.topPadding + level.availableHeight / 2 - 2
            width: level.availableWidth
            height: 3
            radius: 2
            color: Nocturne.surface3
            Rectangle { width: level.visualPosition * parent.width; height: 3; radius: 2; color: Nocturne.gold }
        }
        handle: Rectangle {
            x: level.leftPadding + level.visualPosition * (level.availableWidth - width)
            y: level.topPadding + level.availableHeight / 2 - height / 2
            width: 9
            height: 9
            radius: 5
            color: Nocturne.gold
        }
    }
    DeckText { x: parent.width - 57; y: 68; width: 40; text: root.volume + "%"; color: Nocturne.gold }
    DeckText { x: 22; y: 110; text: root.muted ? "MUTED · CHOOSE A DEVICE" : "CHOOSE A DEVICE"; font.pixelSize: 9; font.letterSpacing: 1 }
    ListView {
        id: deviceList
        x: 22
        y: 133
        width: parent.width - 44
        height: Math.max(0, Math.min(4, root.devices.length) * 45 - 6)
        spacing: 6
        snapMode: ListView.SnapToItem
        model: root.devices
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
        delegate: DeckButton {
            required property var modelData
            width: ListView.view.width
            height: 39
            text: modelData.description || modelData.name
            chosen: modelData.name === root.selected
            onClicked: root.context.chooseDevice(modelData.name, root.microphone)
        }
    }
    ScrollEdges { view: deviceList; rightInset: 0 }
    DeckText { x: 22; y: parent.height - 24; width: parent.width - 44; visible: root.devices.length === 0 || root.context.audioError !== ""; text: root.context.audioError || "No devices available" }
}
