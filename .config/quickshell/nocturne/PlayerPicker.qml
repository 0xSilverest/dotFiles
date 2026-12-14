import QtQuick
import QtQuick.Controls
import "palette"

Rectangle {
    id: root
    required property var context
    property int currentIndex: 0
    property bool hoverReady: false
    readonly property var players: context.players || []
    readonly property color gold: Nocturne.gold
    readonly property color violet: Nocturne.lavender
    readonly property color paper: Nocturne.fg
    readonly property color ash: Nocturne.muted
    readonly property var entries: {
        var ordered = [];
        for (var i = 0; i < players.length; ++i) ordered.push(players[i]);
        ordered.sort(function(a, b) {
            return Number(b.isPlaying) - Number(a.isPlaying) ||
                String(a.identity || "").localeCompare(String(b.identity || ""));
        });
        var list = [{player: null, auto: true, identity: "AUTO", detail: "Follow whichever source is playing", playing: false}];
        for (var j = 0; j < ordered.length; ++j) {
            var p = ordered[j];
            list.push({
                player: p,
                auto: false,
                identity: p.identity || "Player " + (j + 1),
                detail: p.trackTitle || p.trackArtist || "Nothing queued",
                playing: p.isPlaying === true
            });
        }
        return list;
    }
    readonly property string prompt: ({
        "play-pause": "Select player for playback",
        "play": "Select player to play",
        "pause": "Select player to pause",
        "next": "Select player for next track",
        "previous": "Select player for previous track",
        "stop": "Select player to stop"
    })[context.pendingMediaAction] || "Select player"
    signal picked(var player)
    signal cancelled()

    color: Nocturne.bg
    radius: 22
    border.color: Nocturne.goldDim
    focus: true

    function resetSelection() {
        var index = 0;
        for (var i = 1; i < entries.length; ++i)
            if (entries[i].player === context.preferredPlayer) index = i;
        list.currentIndex = index;
        list.positionViewAtIndex(index, ListView.Contain);
    }

    function move(step) {
        if (!entries.length) return;
        list.currentIndex = ((list.currentIndex + step) % entries.length + entries.length) % entries.length;
        list.positionViewAtIndex(list.currentIndex, ListView.Contain);
    }

    function page(direction) {
        if (!entries.length) return;
        var rows = Math.max(1, Math.floor(list.height / 54));
        list.currentIndex = Math.max(0, Math.min(entries.length - 1, list.currentIndex + rows * direction));
        list.positionViewAtIndex(list.currentIndex, ListView.Contain);
    }

    function jump(index) {
        if (!entries.length) return;
        list.currentIndex = Math.max(0, Math.min(entries.length - 1, index));
        list.positionViewAtIndex(list.currentIndex, ListView.Contain);
    }

    function choose(index) {
        var entry = entries[index];
        if (entry) root.picked(entry.player);
    }

    onVisibleChanged: if (visible) { hoverReady = false; resetSelection(); forceActiveFocus(); hoverGate.restart(); }
    onEntriesChanged: if (list.currentIndex >= entries.length) list.currentIndex = 0
    Component.onCompleted: if (visible) { hoverReady = false; resetSelection(); forceActiveFocus(); hoverGate.restart(); }
    Timer {
        id: hoverGate
        interval: 300
        onTriggered: root.hoverReady = true
    }
    Keys.onPressed: function(event) {
        var key = event.key;
        if (key === Qt.Key_Up || key === Qt.Key_K) root.move(-1);
        else if (key === Qt.Key_Down || key === Qt.Key_J) root.move(1);
        else if (key === Qt.Key_PageUp) root.page(-1);
        else if (key === Qt.Key_PageDown) root.page(1);
        else if (key === Qt.Key_Home) root.jump(0);
        else if (key === Qt.Key_End) root.jump(root.entries.length - 1);
        else if (key === Qt.Key_Return || key === Qt.Key_Enter || key === Qt.Key_Space) {
            root.choose(list.currentIndex);
        } else if (key === Qt.Key_Escape) {
            root.cancelled();
        } else return;
        event.accepted = true;
    }

    Text {
        x: 25
        y: 24
        text: "CHOOSE A PLAYER"
        color: root.gold
        font.family: "Liberation Mono"
        font.pixelSize: 10
        font.letterSpacing: 1.6
    }
    Text {
        anchors.right: parent.right
        anchors.rightMargin: 25
        y: 24
        text: "THE CURRENT"
        color: root.ash
        font.family: "Liberation Mono"
        font.pixelSize: 9
        font.letterSpacing: 1.2
    }
    Text {
        x: 25
        y: 45
        width: parent.width - 50
        text: root.prompt
        color: root.paper
        font.family: "Noto Serif"
        font.pixelSize: 22
        elide: Text.ElideRight
    }
    Rectangle {
        x: 25
        y: 84
        width: parent.width - 50
        height: 1
        color: Nocturne.surface3
    }

    ListView {
        id: list
        x: 14
        y: 94
        width: parent.width - 28
        height: parent.height - y - 40
        clip: true
        model: root.entries
        currentIndex: 0
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

        delegate: Rectangle {
            id: row
            required property var modelData
            required property int index
            readonly property bool selected: list.currentIndex === index
            width: list.width
            height: 54
            radius: 10
            color: row.selected ? Nocturne.surface2 : hover.hovered ? Nocturne.surface1 : "transparent"
            border.width: 1
            border.color: row.selected ? Nocturne.goldDeep : "transparent"

            Rectangle {
                visible: row.selected
                x: 0
                anchors.verticalCenter: parent.verticalCenter
                width: 2
                height: 24
                radius: 1
                color: root.gold
            }
            Text {
                x: 16
                anchors.verticalCenter: parent.verticalCenter
                text: row.modelData.auto ? "λ" : "◈"
                color: row.modelData.auto ? root.gold : row.modelData.playing ? root.gold : root.violet
                font.family: "Liberation Mono"
                font.pixelSize: 14
            }
            Text {
                x: 42
                y: 8
                width: parent.width - 128
                text: row.modelData.identity
                color: row.modelData.playing ? root.gold : root.paper
                font.family: "Liberation Mono"
                font.pixelSize: 11
                font.letterSpacing: 0.6
                elide: Text.ElideRight
            }
            Text {
                x: 42
                y: 27
                width: parent.width - 128
                text: row.modelData.detail
                color: root.ash
                font.family: "Noto Serif"
                font.pixelSize: 11
                elide: Text.ElideRight
            }
            Text {
                anchors.right: parent.right
                anchors.rightMargin: 13
                y: 8
                text: row.modelData.auto ? "AUTO" : row.modelData.playing ? "PLAYING" : "PAUSED"
                color: row.modelData.playing ? root.gold : root.ash
                font.family: "Liberation Mono"
                font.pixelSize: 8
                font.letterSpacing: 1.1
            }
            MouseArea {
                id: hover
                anchors.fill: parent
                hoverEnabled: true
                onEntered: if (root.hoverReady) list.currentIndex = row.index
                onPositionChanged: if (root.hoverReady) list.currentIndex = row.index
                onClicked: root.choose(row.index)
            }
        }
    }

    Text {
        x: 25
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 16
        text: "↑↓/JK SELECT  ·  ENTER CONFIRM  ·  ESC CANCEL"
        color: root.ash
        font.family: "Liberation Mono"
        font.pixelSize: 8
        font.letterSpacing: 0.8
    }
}
