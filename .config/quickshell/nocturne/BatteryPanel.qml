import QtQuick
import "palette"

Rectangle {
    id: root
    required property var context
    readonly property var modes: context.powerModes
    readonly property bool plugged: context.batteryLevel === "plugged"
    readonly property color ink: {
        switch (context.batteryLevel) {
            case "low": return Nocturne.warning;
            case "critical": return Nocturne.error;
        }
        return Nocturne.gold;
    }
    implicitWidth: 370
    implicitHeight: 244
    color: Nocturne.bg
    radius: 22
    border.color: Nocturne.goldDim
    focus: true

    function step(direction) {
        for (var i = 0; i < modes.length; ++i)
            if (modes[i].id === context.powerMode) {
                var next = Math.max(0, Math.min(modes.length - 1, i + direction));
                if (next !== i) context.setPowerMode(modes[next].id);
                return;
            }
    }

    Keys.onPressed: function(event) {
        if (event.key === Qt.Key_Left || event.key === Qt.Key_H) step(-1);
        else if (event.key === Qt.Key_Right || event.key === Qt.Key_L) step(1);
        else return;
        event.accepted = true;
    }
    Component.onCompleted: forceActiveFocus()

    DeckText { x: 22; y: 22; text: "BATTERY"; color: Nocturne.gold; font.letterSpacing: 1.5 }
    Text {
        id: charge
        x: 22
        y: 44
        text: root.context.batteryPercent + "%"
        color: Nocturne.fg
        font.family: "Noto Serif"
        font.pixelSize: 34
    }
    Column {
        anchors.right: parent.right
        anchors.rightMargin: 22
        anchors.verticalCenter: charge.verticalCenter
        spacing: 6
        DeckText { anchors.right: parent.right; visible: root.context.batteryWatts > 0; text: (root.plugged ? "Charging at " : "Using ") + root.context.batteryWatts.toFixed(1) + " W" }
        DeckText { anchors.right: parent.right; visible: root.context.batteryHealth > 0; text: "Health " + root.context.batteryHealth + "%"; color: Nocturne.muted }
    }
    Rectangle {
        x: 22
        y: 103
        width: parent.width - 44
        height: 3
        radius: 2
        color: Nocturne.surface3
        Rectangle { width: parent.width * root.context.batteryPercent / 100; height: 3; radius: 2; color: root.ink }
    }
    DeckText { x: 22; y: 119; width: parent.width - 44; text: root.context.batteryHint; font.pixelSize: 10 }
    DeckText { x: 22; y: 160; text: "POWER MODE"; font.pixelSize: 9; font.letterSpacing: 1 }
    Row {
        id: modeRow
        x: 22
        y: 183
        width: parent.width - 44
        spacing: 6
        Repeater {
            model: root.modes
            DeckButton {
                required property var modelData
                width: (modeRow.width - modeRow.spacing * (root.modes.length - 1)) / root.modes.length
                height: 39
                text: modelData.name
                chosen: modelData.id === root.context.powerMode
                Accessible.name: modelData.name + " power mode"
                onClicked: root.context.setPowerMode(modelData.id)
            }
        }
    }
}
