import QtQuick
import QtQuick.Controls
import "palette"

Rectangle {
    id: root
    required property var context
    property bool breathing: true
    readonly property color gold: Nocturne.gold
    readonly property color violet: Nocturne.lavender
    readonly property color paper: Nocturne.fg
    readonly property color ash: Nocturne.muted
    readonly property var sigils: ["λ", "β", "γ", "δ", "ε"]
    readonly property var names: ["WANDER", "MAKE", "LISTEN", "DISCOVER", "RETURN"]
    color: Nocturne.bg
    radius: 22
    border.color: Nocturne.goldDim
    implicitWidth: 440
    implicitHeight: 393
    component Label: Text {
        color: root.ash
        font.family: "Liberation Mono"
        font.pixelSize: 10
        font.letterSpacing: 1.6
        textFormat: Text.PlainText
    }

    component Glyph: Button {
        id: control
        property bool lit: false
        property string hint: ""
        width: 36
        height: 36
        padding: 0
        hoverEnabled: true
        Accessible.name: hint
        HoverHint {
            visible: control.hovered && control.hint !== ""
            text: control.hint
        }
        contentItem: Text {
            text: control.text
            font.family: "Symbols Nerd Font Mono"
            font.pixelSize: 15
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: control.lit ? root.gold : root.violet
        }
        background: Rectangle {
            radius: 12
            color: control.down ? Nocturne.surface3 : control.hovered ? Nocturne.surface2 : "transparent"
            border.width: 1
            border.color: control.lit ? Nocturne.borderActive : "transparent"
            Behavior on color { ColorAnimation { duration: 160 } }
        }
    }

    component Trace: Canvas {
        id: trace
        property var values: []
        property color ink: root.violet
        onValuesChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            var c = getContext("2d");
            c.reset();
            if (values.length < 2) return;
            var step = width / (values.length - 1);
            var offset = width - (values.length - 1) * step;
            c.beginPath();
            c.moveTo(offset, height - values[0] / 100 * (height - 4) - 2);
            for (var i = 1; i < values.length; ++i)
                c.lineTo(offset + i * step, height - values[i] / 100 * (height - 4) - 2);
            c.strokeStyle = ink;
            c.lineWidth = 1.5;
            c.stroke();
            c.lineTo(width, height);
            c.lineTo(offset, height);
            c.closePath();
            var fill = c.createLinearGradient(0, 0, 0, height);
            fill.addColorStop(0, Qt.rgba(ink.r, ink.g, ink.b, 0.20));
            fill.addColorStop(1, Qt.rgba(ink.r, ink.g, ink.b, 0));
            c.fillStyle = fill;
            c.fill();
        }
    }

    component Card: Rectangle {
        color: Nocturne.bg
        radius: 22
        border.color: Nocturne.borderInactive
        border.width: 1
    }

    component QuietButton: Button {
        id: control
        property bool chosen: false
        padding: 12
        topPadding: 9
        bottomPadding: 9
        hoverEnabled: true
        contentItem: Text {
            text: control.text
            color: control.chosen ? root.gold : root.paper
            font.family: "Liberation Mono"
            font.pixelSize: 11
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: 10
            color: control.hovered ? Nocturne.surface3 : Nocturne.surface1
            border.color: control.chosen ? Nocturne.borderActive : Nocturne.borderInactive
        }
    }


    Label { x: 25; y: 25; text: "03  /  VITAL SIGNS"; color: root.gold }
    Row {
        x: 25
        y: 70
        spacing: 9
        Text { text: root.context.cpu; color: root.paper; font.family: "Noto Serif"; font.pixelSize: 46 }
        Label { text: "%"; color: root.violet; anchors.bottom: parent.bottom; anchors.bottomMargin: 9 }
    }
    Label { x: 27; y: 132; text: "PROCESSOR"; font.pixelSize: 8 }
    Trace { x: 25; y: 157; width: parent.width - 50; height: 64; values: root.context.cpuHistory }
    Rectangle { x: 25; y: 233; width: parent.width - 50; height: 1; color: Nocturne.surface3 }
    Row {
        x: 25
        y: 251
        spacing: 9
        Text { text: root.context.memory; color: root.paper; font.family: "Noto Serif"; font.pixelSize: 30 }
        Label { text: "%  MEMORY"; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 8; font.letterSpacing: 0.5 }
    }
    Trace { x: 25; y: 306; width: parent.width - 50; height: 30; values: root.context.memoryHistory; ink: root.gold }
    Label { x: 25; anchors.bottom: parent.bottom; anchors.bottomMargin: 25; text: "STEADY IS A SUPERPOWER."; font.pixelSize: 8; font.letterSpacing: 0.5 }
}
