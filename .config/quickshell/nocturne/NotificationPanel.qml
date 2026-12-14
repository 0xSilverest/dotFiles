import QtQuick
import QtQuick.Controls
import "Scroll.js" as Scroll
import "palette"

Rectangle {
    id: root
    required property var center
    implicitWidth: 370
    implicitHeight: 510
    radius: 22
    color: Nocturne.bg
    border.color: Nocturne.goldDim
    focus: true

    function scrollKey(event) {
        var key = event.key;
        if (key === Qt.Key_Down || key === Qt.Key_J) Scroll.down(history);
        else if (key === Qt.Key_Up || key === Qt.Key_K) Scroll.up(history);
        else if (key === Qt.Key_PageDown) Scroll.pageDown(history);
        else if (key === Qt.Key_PageUp) Scroll.pageUp(history);
        else if (key === Qt.Key_Home) Scroll.top(history);
        else if (key === Qt.Key_End) Scroll.bottom(history);
        else return false;
        event.accepted = true;
        return true;
    }

    Keys.onPressed: function(event) { root.scrollKey(event); }
    Component.onCompleted: forceActiveFocus()

    Column {
        x: 20; y: 20
        width: parent.width - 40
        spacing: 15
        Row {
            width: parent.width
            spacing: 12
            Column {
                width: parent.width
                spacing: 4
                DeckText { text: "NOCTURNE  /  CORRESPONDENCE"; color: Nocturne.goldDim; font.pixelSize: 9; font.letterSpacing: 1 }
                Text { text: "Night Letters"; color: Nocturne.fg; font.family: "Noto Serif"; font.pixelSize: 25 }
            }
        }
        Rectangle { width: parent.width; height: 1; color: Nocturne.plum }
        Row {
            spacing: 8
            width: parent.width
            DeckButton { text: root.center.quiet ? "☾  Quiet hours on" : "☾  Quiet hours"; chosen: root.center.quiet; Accessible.name: "Toggle Do Not Disturb"; onClicked: root.center.quiet = !root.center.quiet }
            DeckButton { text: "Clear letters"; enabled: root.center.entries.length > 0; onClicked: root.center.clear() }
        }
        DeckText { text: root.center.quiet ? "Rest easy. Urgent letters still arrive." : root.center.entries.length + " letters kept during this session"; color: Nocturne.muted; font.pixelSize: 10 }
    }
    ListView {
        id: history
        anchors { top: parent.top; topMargin: 166; bottom: parent.bottom; bottomMargin: 18; left: parent.left; leftMargin: 14; right: parent.right; rightMargin: 14 }
        clip: true
        model: root.center.entries
        spacing: 10
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
        delegate: NotificationCard {
            required property var modelData
            width: history.width
            entry: modelData
            center: root.center
            archived: true
        }
    }
    ScrollEdges { view: history; rightInset: 12 }
    Column {
        visible: root.center.entries.length === 0
        anchors.centerIn: history
        spacing: 16
        SerpentMark { anchors.horizontalCenter: parent.horizontalCenter; width: 74; height: 74; opacity: 0.65 }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "The night is quiet."; font.family: "Noto Serif"; font.pixelSize: 22; color: Nocturne.lavender }
        DeckText { anchors.horizontalCenter: parent.horizontalCenter; text: "New letters will find their way here."; font.pixelSize: 10; color: Nocturne.muted }
    }
}
