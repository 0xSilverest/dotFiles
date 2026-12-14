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
    border.color: Nocturne.plum
    implicitWidth: 440
    implicitHeight: 393
    focus: true
    function focusControls() {
        if (context.pendingMediaAction) {
            playerPicker.popup.close();
            picker.forceActiveFocus();
        } else forceActiveFocus();
    }
    Keys.onPressed: function(event) { root.handleKey(event); }
    function handleKey(event) {
        if (context.pendingMediaAction) { event.accepted = false; return; }
        if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (!event.isAutoRepeat) root.context.mediaAction("play-pause");
        } else if (event.key === Qt.Key_Left) root.context.mediaAction("previous");
        else if (event.key === Qt.Key_Right) root.context.mediaAction("next");
        else if (event.key === Qt.Key_Up || event.key === Qt.Key_K) root.context.cyclePlayer(-1);
        else if (event.key === Qt.Key_Down || event.key === Qt.Key_J) root.context.cyclePlayer(1);
        else { event.accepted = false; return; }
        event.accepted = true;
    }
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
        Keys.onPressed: function(event) { root.handleKey(event); }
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
            border.color: control.lit ? Nocturne.goldDeep : "transparent"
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
        border.color: Nocturne.surface3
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
            border.color: control.chosen ? Nocturne.goldDeep : Nocturne.surface3
        }
    }


    Label { x: 25; y: 25; text: root.context.pendingMediaAction ? "CHOOSE A PLAYER" : "CURRENT PLAYER"; color: root.gold }
    ComboBox {
        id: playerPicker
        anchors.right: parent.right
        anchors.rightMargin: 50
        y: 16
        width: 164
        height: 28
        model: {
            var choices = ["Auto · playing"];
            var players = root.context.players || [];
            for (var i = 0; i < players.length; ++i)
                choices.push(players[i].identity || "Player " + (i + 1));
            return choices;
        }
        currentIndex: {
            var players = root.context.players || [];
            return root.context.preferredPlayer ? players.indexOf(root.context.preferredPlayer) + 1 : 0;
        }
        onActivated: function(index) {
            root.context.selectPlayer(index - 1);
        }
        Accessible.name: "Media player"
        delegate: ItemDelegate {
            id: choice
            required property string modelData
            required property int index
            width: playerPicker.width - 8
            height: 30
            contentItem: Text { text: choice.modelData; color: choice.index === playerPicker.currentIndex ? root.gold : root.violet; font.family: "Liberation Mono"; font.pixelSize: 10; elide: Text.ElideRight; verticalAlignment: Text.AlignVCenter }
            background: Rectangle { radius: 7; color: choice.hovered || choice.highlighted ? Nocturne.surface3 : "transparent" }
            highlighted: playerPicker.highlightedIndex === index
        }
        popup: Popup {
            y: playerPicker.height + 6
            width: playerPicker.width
            padding: 4
            implicitHeight: Math.min(contentItem.implicitHeight + 8, 230)
            contentItem: ListView {
                clip: true
                implicitHeight: contentHeight
                model: playerPicker.popup.visible ? playerPicker.delegateModel : null
                currentIndex: playerPicker.highlightedIndex
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
            }
            background: Rectangle { color: Nocturne.surface1; radius: 10; border.color: Nocturne.plum }
        }
        contentItem: Text {
            leftPadding: 10
            rightPadding: 24
            text: playerPicker.displayText
            color: root.violet
            font.family: "Liberation Mono"
            font.pixelSize: 10
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            color: Nocturne.surface1
            radius: 9
            border.color: playerPicker.activeFocus ? root.gold : Nocturne.plum
        }
    }
    Text {
        x: 25
        y: 68
        width: parent.width - 50
        text: root.context.pendingMediaAction ? ({"play-pause":"Select player for playback",play:"Select player to play",pause:"Select player to pause",next:"Select player for next track",previous:"Select player for previous track",stop:"Select player to stop"})[root.context.pendingMediaAction] || "Select player" : root.context.player ? root.context.player.trackTitle || "Untitled" : "No player available"
        elide: Text.ElideRight
        color: root.paper
        font.family: "Noto Serif"
        font.pixelSize: 25
    }
    Label {
        x: 26
        y: 109
        width: parent.width - 52
        text: root.context.pendingMediaAction ? "Select a player · Escape cancels" : root.context.player ? root.context.player.trackArtist || root.context.player.identity : "No player selected"
        elide: Text.ElideRight
        font.pixelSize: 9
        font.letterSpacing: 0.8
    }
    Row {
        x: 24
        y: 147
        enabled: !root.context.pendingMediaAction
        spacing: 11
        Glyph { text: "\uf048"; hint: "Previous track"; enabled: root.context.player && root.context.player.canGoPrevious; onClicked: root.context.mediaAction("previous") }
        Glyph { text: root.context.player && root.context.player.isPlaying ? "\uf04c" : "\uf04b"; lit: true; hint: "Play or pause"; enabled: root.context.player && root.context.player.canTogglePlaying; onClicked: root.context.mediaAction("play-pause") }
        Glyph { text: "\uf051"; hint: "Next track"; enabled: root.context.player && root.context.player.canGoNext; onClicked: root.context.mediaAction("next") }
    }
    Canvas {
        id: wavePattern
        x: 26
        y: 208
        width: parent.width - 52
        height: 35
        onWidthChanged: requestPaint()
        onPaint: {
            var c = getContext("2d"); c.reset();
            for (var i = 0; i < 44; i++) {
                var h = 3 + 22 * Math.pow(Math.sin(i * 0.31), 2) * Math.pow(Math.cos(i * 0.11), 2);
                c.fillStyle = i < root.context.volume / 100 * 44 ? Nocturne.lavender : Nocturne.surface3;
                c.fillRect(i * width / 44, (height - h) / 2, 2, h);
            }
        }
        Connections { target: root.context; function onVolumeChanged() { wavePattern.requestPaint(); } }
    }
    Label { x: 26; y: 264; text: "OUTPUT INTENSITY"; font.pixelSize: 8 }
    Row {
        x: 24
        y: 284
        width: parent.width - 48
        spacing: 10
        Glyph { text: root.context.muted ? "\ueee8" : "\uf028"; lit: root.context.muted; hint: "Toggle output mute"; onClicked: root.context.toggleMute() }
        Slider {
            id: intensity
            height: 32
            width: parent.width - 78
            from: 0
            to: 100
            value: root.context.volume
            onMoved: root.context.setVolume(Math.round(value))
            background: Rectangle {
                x: intensity.leftPadding
                y: intensity.topPadding + intensity.availableHeight / 2 - 2
                width: intensity.availableWidth
                height: 3
                radius: 2
                color: Nocturne.surface3
                Rectangle { width: intensity.visualPosition * parent.width; height: 3; radius: 2; color: root.gold }
            }
            handle: Rectangle {
                x: intensity.leftPadding + intensity.visualPosition * (intensity.availableWidth - width)
                y: intensity.topPadding + intensity.availableHeight / 2 - height / 2
                width: 9; height: 9; radius: 5; color: root.gold
            }
        }
        Label { width: 28; anchors.verticalCenter: parent.verticalCenter; text: root.context.volume; color: root.gold; font.letterSpacing: 0 }
    }
    Label { x: 26; anchors.bottom: parent.bottom; anchors.bottomMargin: 25; text: "SPACE play/pause · ←/→ track · ↑/↓ or J/K player"; font.pixelSize: 8; font.letterSpacing: 0.8 }

    PlayerPicker {
        id: picker
        anchors.fill: parent
        z: 20
        visible: root.context.pendingMediaAction !== ""
        context: root.context
        onPicked: function(player) { root.context.finishMediaChoice(player); }
        onCancelled: root.context.cancelMediaChoice()
    }
}
