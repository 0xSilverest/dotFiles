import Quickshell
import QtQuick
import QtQuick.Controls
import "palette"

Rectangle {
    id: root
    required property var context
    signal activated()
    property string expandedId: ""
    readonly property var items: context.trayItems
    readonly property bool menuOpen: expandedId !== "" && context.menuStack.length > 0
    readonly property string tally: items.length < 10 ? "0" + items.length : String(items.length)
    implicitWidth: 304
    implicitHeight: header.height + (items.length ? rows.implicitHeight : 26) + 12
    radius: 18
    color: Nocturne.bg
    border.width: 1
    border.color: Nocturne.goldDim
    focus: true

    function closeMenu() {
        expandedId = "";
        context.menuStack = [];
        forceActiveFocus();
    }
    function openMenu(item) {
        if (!item.hasMenu) {
            activate(item);
            return;
        }
        if (expandedId === item.id) {
            closeMenu();
            return;
        }
        context.openTray(item);
        expandedId = item.id;
    }
    function activate(item) {
        context.activateTray(item, Qt.LeftButton);
    }
    function back() {
        if (context.menuStack.length > 1) context.menuStack = context.menuStack.slice(0, -1);
        else closeMenu();
    }
    function choose(entry) {
        context.chooseTrayEntry(entry);
        if (!context.menuStack.length) {
            expandedId = "";
            forceActiveFocus();
        }
    }
    function moveMenu(view, step) {
        var model = view.model;
        if (!model || !model.length) return;
        var start = view.currentIndex < 0 ? (step > 0 ? -1 : 0) : view.currentIndex;
        for (var offset = 1; offset <= model.length; ++offset) {
            var at = (start + step * offset + model.length * 2) % model.length;
            if (model[at].enabled !== false && !model[at].isSeparator) {
                view.currentIndex = at;
                view.positionViewAtIndex(at, ListView.Contain);
                return;
            }
        }
    }
    function jumpMenu(view, index) {
        var model = view.model;
        if (!model || !model.length) return;
        var step = index <= 0 ? 1 : -1;
        var at = Math.max(0, Math.min(model.length - 1, index));
        while (at >= 0 && at < model.length && (model[at].enabled === false || model[at].isSeparator)) at += step;
        if (at < 0 || at >= model.length) return;
        view.currentIndex = at;
        view.positionViewAtIndex(at, ListView.Contain);
    }
    function pageMenu(view, direction) {
        var model = view.model;
        if (!model || !model.length) return;
        var page = Math.max(1, Math.floor(view.height / 30));
        var start = view.currentIndex < 0 ? (direction > 0 ? -1 : 0) : view.currentIndex;
        var at = Math.max(0, Math.min(model.length - 1, start + page * direction));
        while (at >= 0 && at < model.length && (model[at].enabled === false || model[at].isSeparator)) at += direction;
        if (at < 0 || at >= model.length) return;
        view.currentIndex = at;
        view.positionViewAtIndex(at, ListView.Contain);
    }

    onItemsChanged: if (menuOpen) closeMenu()
    Keys.onEscapePressed: function(event) {
        if (menuOpen) closeMenu();
        else event.accepted = false;
    }
    Component.onCompleted: forceActiveFocus()

    Item {
        id: header
        width: parent.width
        height: 44
        DeckText { x: 18; y: 14; text: "TRAY"; color: Nocturne.gold; font.pixelSize: 9; font.letterSpacing: 2 }
        DeckText { anchors.right: parent.right; anchors.rightMargin: 18; y: 14; text: root.tally; color: Nocturne.muted; font.pixelSize: 9 }
        Rectangle {
            x: 18
            y: 36
            width: parent.width - 36
            height: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.alpha(Nocturne.gold, 0) }
                GradientStop { position: 0.5; color: Qt.alpha(Nocturne.gold, 0.8) }
                GradientStop { position: 1; color: Qt.alpha(Nocturne.gold, 0) }
            }
        }
    }
    Column {
        id: rows
        y: 44
        width: parent.width
        Repeater {
            model: root.items
            delegate: Column {
                id: rowBlock
                required property var modelData
                width: root.width
                Item {
                    id: row
                    width: parent.width
                    height: 52
                    Rectangle {
                        x: 8
                        y: 3
                        width: parent.width - 16
                        height: 46
                        radius: 9
                        color: rowHover.hovered || root.expandedId === rowBlock.modelData.id ? Nocturne.surface1 : "transparent"
                        Behavior on color { ColorAnimation { duration: 120 } }
                    }
                    Image {
                        x: 18
                        anchors.verticalCenter: parent.verticalCenter
                        width: 24
                        height: 24
                        source: rowBlock.modelData.icon
                        sourceSize.width: 32
                        sourceSize.height: 32
                        fillMode: Image.PreserveAspectFit
                    }
                    Text {
                        id: name
                        x: 54
                        y: Math.round((row.height - implicitHeight) / 2)
                        width: row.width - 96
                        text: rowBlock.modelData.title || rowBlock.modelData.id
                        color: Nocturne.fg
                        font.family: "Noto Serif"
                        font.pixelSize: 14
                        elide: Text.ElideRight
                    }
                    Text {
                        x: 54
                        anchors.top: name.bottom
                        width: row.width - 96
                        visible: text.length > 0
                        text: rowBlock.modelData.tooltipTitle || ""
                        color: Nocturne.muted
                        font.family: "Liberation Mono"
                        font.pixelSize: 9
                        elide: Text.ElideRight
                    }
                    Text {
                        visible: rowBlock.modelData.hasMenu
                        anchors.right: parent.right
                        anchors.rightMargin: 18
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.expandedId === rowBlock.modelData.id ? "⌄" : "›"
                        color: Nocturne.gold
                        font.pixelSize: 17
                    }
                    HoverHandler { id: rowHover }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        onClicked: function(mouse) {
                            if (mouse.button === Qt.RightButton) root.openMenu(rowBlock.modelData);
                            else if (mouse.button === Qt.MiddleButton) {
                                rowBlock.modelData.secondaryActivate();
                                root.activated();
                            } else if (rowBlock.modelData.onlyMenu) root.openMenu(rowBlock.modelData);
                            else root.activate(rowBlock.modelData);
                        }
                        onWheel: function(wheel) {
                            rowBlock.modelData.scroll(wheel.angleDelta.y > 0 ? 1 : -1, false);
                        }
                    }
                    MouseArea {
                        x: parent.width - 46
                        width: 38
                        height: parent.height
                        visible: rowBlock.modelData.hasMenu
                        onClicked: root.openMenu(rowBlock.modelData)
                    }
                }
                Rectangle {
                    visible: root.expandedId !== rowBlock.modelData.id
                    x: 18
                    width: parent.width - 36
                    height: 1
                    color: Nocturne.surface3
                }
                Column {
                    width: parent.width
                    visible: root.expandedId === rowBlock.modelData.id && root.context.menuStack.length > 0
                    Item {
                        width: parent.width
                        height: root.context.menuStack.length > 1 ? 28 : 0
                        Text {
                            x: 54
                            anchors.verticalCenter: parent.verticalCenter
                            text: "‹  Back"
                            color: Nocturne.goldDim
                            font.family: "Liberation Mono"
                            font.pixelSize: 10
                        }
                        MouseArea { anchors.fill: parent; onClicked: root.back() }
                    }
                    ListView {
                        id: entries
                        width: parent.width
                        height: Math.min(contentHeight, 280)
                        clip: true
                        focus: root.menuOpen
                        currentIndex: -1
                        model: root.context.menuEntries
                        boundsBehavior: Flickable.StopAtBounds
                        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                        onVisibleChanged: if (visible) forceActiveFocus()
                        Keys.onPressed: function(event) {
                            var key = event.key;
                            if (key === Qt.Key_J) root.moveMenu(entries, 1);
                            else if (key === Qt.Key_K) root.moveMenu(entries, -1);
                            else if (key === Qt.Key_PageDown) root.pageMenu(entries, 1);
                            else if (key === Qt.Key_PageUp) root.pageMenu(entries, -1);
                            else if (key === Qt.Key_Home) root.jumpMenu(entries, 0);
                            else if (key === Qt.Key_End) root.jumpMenu(entries, entries.model.length - 1);
                            else return;
                            event.accepted = true;
                        }
                        Keys.onDownPressed: root.moveMenu(entries, 1)
                        Keys.onUpPressed: root.moveMenu(entries, -1)
                        Keys.onReturnPressed: if (entries.currentIndex >= 0) root.choose(entries.model[entries.currentIndex])
                        Keys.onEnterPressed: if (entries.currentIndex >= 0) root.choose(entries.model[entries.currentIndex])
                        Keys.onEscapePressed: root.closeMenu()
                        delegate: Item {
                            id: entry
                            required property var modelData
                            required property int index
                            width: entries.width
                            height: modelData.isSeparator ? 9 : 30
                            Rectangle {
                                visible: (entryMouse.containsMouse || entries.currentIndex === entry.index) && !entry.modelData.isSeparator
                                x: 8
                                width: parent.width - 16
                                height: 26
                                radius: 6
                                anchors.verticalCenter: parent.verticalCenter
                                color: Nocturne.surface2
                            }
                            Rectangle {
                                visible: entry.modelData.isSeparator === true
                                x: 54
                                width: parent.width - 76
                                height: 1
                                anchors.verticalCenter: parent.verticalCenter
                                color: Nocturne.surface3
                            }
                            Image {
                                visible: !entry.modelData.isSeparator && Boolean(entry.modelData.icon)
                                x: 54
                                anchors.verticalCenter: parent.verticalCenter
                                width: 14
                                height: 14
                                source: entry.modelData.icon || ""
                                sourceSize.width: 14
                                sourceSize.height: 14
                                opacity: entry.modelData.enabled === false ? 0.4 : 1
                            }
                            Text {
                                x: entry.modelData.icon ? 74 : 54
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - x - (entry.modelData.hasChildren || entry.modelData.buttonType ? 44 : 24)
                                text: entry.modelData.isSeparator ? "" : entry.modelData.text
                                color: entry.modelData.enabled === false ? Nocturne.muted : Nocturne.fg
                                font.family: "Liberation Mono"
                                font.pixelSize: 11
                                elide: Text.ElideRight
                            }
                            Text {
                                visible: entry.modelData.hasChildren === true
                                anchors.right: parent.right
                                anchors.rightMargin: 22
                                anchors.verticalCenter: parent.verticalCenter
                                text: "›"
                                color: Nocturne.goldDim
                                font.pixelSize: 15
                            }
                            Rectangle {
                                visible: entry.modelData.buttonType !== undefined && entry.modelData.buttonType !== 0 && !entry.modelData.isSeparator && !entry.modelData.hasChildren
                                anchors.right: parent.right
                                anchors.rightMargin: 20
                                anchors.verticalCenter: parent.verticalCenter
                                width: 12
                                height: 12
                                radius: 3
                                color: entry.modelData.checkState === Qt.Checked ? Nocturne.gold : "transparent"
                                border.width: 1
                                border.color: Nocturne.goldDim
                            }
                            MouseArea {
                                id: entryMouse
                                anchors.fill: parent
                                enabled: entry.modelData.enabled !== false && !entry.modelData.isSeparator
                                hoverEnabled: true
                                onClicked: root.choose(entry.modelData)
                            }
                        }
                    }
                    Item {
                        width: parent.width
                        height: 0
                        Rectangle {
                            y: -22
                            width: parent.width
                            height: 22
                            visible: entries.contentHeight > entries.height
                            gradient: Gradient {
                                GradientStop { position: 0; color: Qt.alpha(Nocturne.bg, 0) }
                                GradientStop { position: 1; color: Nocturne.bg }
                            }
                        }
                    }
                }
            }
        }
    }
    DeckText { x: 18; y: 52; visible: !root.items.length; text: "No tray applications"; font.pixelSize: 10 }
}
