import Quickshell
import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import "." as Nocturne

Rectangle {
    id: root
    required property var context
    property real maximumHeight: 650
    property bool showSessionButtons: false
    property bool showModeControls: false
    readonly property bool modeControlsVisible: showModeControls && (appMode || context.mode === "run")
    property int selectedIndex: 0
    property string pendingAction: ""
    property int sessionIndex: 0
    readonly property var sessionKeys: ["lock", "logout", "restart", "shutdown"]
    readonly property bool sessionMode: context.mode === "session"
    readonly property bool appMode: context.mode === "apps" || context.mode === "windows"
    readonly property string searchHint: context.mode === "run" ? "Type a command…" : context.mode === "web" ? "URL or web search…" : context.mode === "routines" ? "Find a routine…" : context.mode === "windows" ? "Find an open window…" : "Find an application…"
    readonly property string suggestedCommand: {
        if (context.mode !== "run" || !searchInput.text || pendingAction || searchInput.cursorPosition !== searchInput.text.length || searchInput.selectionStart !== searchInput.selectionEnd) return "";
        var typed = searchInput.text;
        var entries = context.results;
        for (var i = 0; i < entries.length; ++i) {
            var command = entries[i].command || "";
            if (command.length > typed.length && command.indexOf(typed) === 0) return command;
        }
        return "";
    }
    readonly property real listHeight: sessionMode ? 0 : Math.min(Math.max(48, Math.min(6, context.results.length) * 52 - 6), Math.max(48, maximumHeight - resultsList.y - (showSessionButtons ? 71 : 24)))
    implicitWidth: 440
    implicitHeight: sessionMode ? 138 : Math.max(pendingAction ? 178 : 0, resultsList.y + listHeight + (showSessionButtons ? 71 : 24))
    color: "transparent"
    radius: 22
    focus: true


    function reset() {
        pendingAction = "";
        searchInput.text = "";
        selectedIndex = 0;
        sessionIndex = 0;
        resultsList.positionViewAtBeginning();
        Qt.callLater(function() { if (!root.sessionMode) searchInput.forceActiveFocus(); else root.forceActiveFocus(); });
    }
    function moveSelection(amount) {
        if (!context.results.length) return;
        selectedIndex = (selectedIndex + amount + context.results.length) % context.results.length;
        resultsList.positionViewAtIndex(selectedIndex, ListView.Contain);
    }
    function pageSelection(direction) {
        if (!context.results.length) return;
        var rows = Math.max(1, Math.floor(resultsList.height / 52));
        selectedIndex = Math.max(0, Math.min(context.results.length - 1, selectedIndex + rows * direction));
        resultsList.positionViewAtIndex(selectedIndex, ListView.Contain);
    }
    function requestSession(action) {
        if (pendingAction) return;
        if (action === "lock") context.sessionAction(action);
        else {
            pendingAction = action;
            Qt.callLater(function() { cancelButton.forceActiveFocus(); });
        }
    }
    function cancelConfirmation() {
        pendingAction = "";
        if (sessionMode) forceActiveFocus();
        else searchInput.forceActiveFocus();
    }
    function dismissOrCancel() {
        if (pendingAction) cancelConfirmation();
        else context.close();
    }
    Keys.onEscapePressed: root.dismissOrCancel()
    Keys.onPressed: event => {
        if (!root.sessionMode || root.pendingAction) return;
        if ([Qt.Key_Left, Qt.Key_Up, Qt.Key_Backtab].indexOf(event.key) !== -1) root.sessionIndex = (root.sessionIndex + 3) % 4;
        else if ([Qt.Key_Right, Qt.Key_Down, Qt.Key_Tab].indexOf(event.key) !== -1) root.sessionIndex = (root.sessionIndex + 1) % 4;
        else if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].indexOf(event.key) !== -1) {
            if (!event.isAutoRepeat) root.requestSession(root.sessionKeys[root.sessionIndex]);
        } else return;
        event.accepted = true;
    }
    Connections {
        target: root.context
        function onFocusRequested() { root.reset(); }
        function onResultsChanged() {
            root.selectedIndex = Math.max(0, Math.min(root.selectedIndex, root.context.results.length - 1));
        }
    }
    Component.onCompleted: reset()

    Item {
        id: menuContents
        anchors.fill: parent
        enabled: !root.pendingAction
        layer.enabled: root.pendingAction !== ""
        layer.effect: MultiEffect {
            blurEnabled: true
            blurMax: 24
            blur: 1
            saturation: -0.15
        }
    Rectangle {
        anchors.fill: parent
        anchors.bottomMargin: 0
        radius: root.radius
        color: "#1b1820"
        border.color: "#403448"
    }
    Rectangle {
        id: searchBox
        x: 24
        y: 24
        width: parent.width - 48
        height: 40
        radius: 12
        visible: !root.sessionMode
        color: "#241e2b"
        border.color: searchInput.activeFocus ? "#806843" : "#403448"
        Text { x: 12; width: 24; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter; text: "⌕"; font.pixelSize: 23; color: "#b3a0ce" }
        TextInput {
            id: searchInput
            x: 48
            width: parent.width - 62
            anchors.verticalCenter: parent.verticalCenter
            color: "#e5ddd1"
            selectionColor: "#59466b"
            selectedTextColor: "#e5ddd1"
            font.family: "Liberation Mono"
            font.pixelSize: 12
            selectByMouse: true
            clip: true
            onTextChanged: {
                root.context.query = text;
                root.selectedIndex = 0;
                resultsList.positionViewAtBeginning();
            }
            Keys.onRightPressed: function(event) {
                if (root.suggestedCommand) {
                    text = root.suggestedCommand;
                    cursorPosition = text.length;
                } else event.accepted = false;
            }
            Keys.onDownPressed: root.moveSelection(1)
            Keys.onUpPressed: root.moveSelection(-1)
            Keys.onTabPressed: {
                var entry = root.context.results[root.selectedIndex];
                if (root.context.mode === "run" && entry) text = entry.command + " ";
                else root.moveSelection(1);
            }
            Keys.onBacktabPressed: root.moveSelection(-1)
            Keys.onReturnPressed: function(event) {
                if (root.pendingAction) return;
                if (root.context.mode === "run" && (event.modifiers & Qt.ControlModifier)) root.context.launchTerminal(root.selectedIndex);
                else root.context.launch(root.selectedIndex);
            }
            Keys.onEnterPressed: function(event) {
                if (root.pendingAction) return;
                if (root.context.mode === "run" && (event.modifiers & Qt.ControlModifier)) root.context.launchTerminal(root.selectedIndex);
                else root.context.launch(root.selectedIndex);
            }
            Keys.onEscapePressed: root.dismissOrCancel()
            Keys.onPressed: function(event) {
                var key = event.key;
                if (key === Qt.Key_PageDown) root.pageSelection(1);
                else if (key === Qt.Key_PageUp) root.pageSelection(-1);
                else if ((event.modifiers & Qt.ControlModifier) && key === Qt.Key_J) root.moveSelection(1);
                else if ((event.modifiers & Qt.ControlModifier) && key === Qt.Key_K) root.moveSelection(-1);
                else return;
                event.accepted = true;
            }
            Text {
                x: searchInput.cursorRectangle.x + 1
                height: parent.height
                text: root.suggestedCommand ? root.suggestedCommand.slice(searchInput.text.length) : ""
                color: "#857c91"
                opacity: 0.75
                font: searchInput.font
                verticalAlignment: Text.AlignVCenter
            }
            Text {
                anchors.fill: parent
                text: root.searchHint
                color: "#857c91"
                font: searchInput.font
                visible: !searchInput.text && !searchInput.inputMethodComposing
            }
        }
    }
    Row {
        x: 24
        y: 78
        spacing: 8
        visible: root.modeControlsVisible
        Nocturne.DeckButton { visible: root.appMode; text: "Apps"; height: 28; chosen: root.context.mode === "apps"; onClicked: root.context.show("apps") }
        Nocturne.DeckButton { visible: root.appMode; text: "Windows"; height: 28; chosen: root.context.mode === "windows"; onClicked: root.context.show("windows") }
        Nocturne.DeckButton { visible: root.context.mode === "run"; text: "Terminal"; height: 28; chosen: root.context.terminalRun === true; onClicked: root.context.terminalRun = !root.context.terminalRun }
    }
    ListView {
        id: resultsList
        x: 24
        y: root.modeControlsVisible ? 116 : 78
        width: parent.width - 48
        height: root.listHeight
        visible: !root.sessionMode
        model: root.context.results
        spacing: 6
        clip: true
        snapMode: ListView.SnapToItem
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar {
            parent: root
            x: root.width - 16
            y: resultsList.y
            width: 4
            height: resultsList.height
            policy: ScrollBar.AsNeeded
        }
        delegate: Rectangle {
            id: row
            required property var modelData
            required property int index
            readonly property bool selected: root.selectedIndex === index
            width: resultsList.width
            height: 46
            radius: 12
            color: selected ? "#302636" : pointer.containsMouse ? "#241e2b" : "transparent"
            border.color: selected ? "#806843" : "transparent"
            Image {
                id: icon
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                width: 24
                height: 24
                source: row.modelData.icon ? Quickshell.iconPath(row.modelData.icon, true) : ""
                sourceSize.width: 32
                sourceSize.height: 32
                fillMode: Image.PreserveAspectFit
            }
            Text { anchors.centerIn: icon; visible: icon.status !== Image.Ready; text: "◇"; color: "#b3a0ce"; font.pixelSize: 22 }
            Nocturne.DeckText {
                x: 48
                width: parent.width - (root.context.mode === "apps" ? 98 : 62)
                anchors.verticalCenter: parent.verticalCenter
                text: row.modelData.name + (root.context.mode === "windows" && row.modelData.workspace ? "  ·  " + row.modelData.workspace : "")
                color: row.selected ? "#e5ddd1" : "#b3a0ce"
                font.pixelSize: 12
            }
            MouseArea {
                id: pointer
                anchors.fill: parent
                hoverEnabled: true
                onPositionChanged: { if (containsMouse) root.selectedIndex = row.index; }
                onClicked: root.context.launch(row.index)
            }
            Nocturne.DeckButton {
                anchors.right: parent.right
                anchors.rightMargin: 7
                anchors.verticalCenter: parent.verticalCenter
                width: 30
                height: 30
                visible: root.context.mode === "apps"
                text: root.context.isPinned(row.modelData.id) ? "★" : "☆"
                chosen: root.context.isPinned(row.modelData.id)
                Accessible.name: chosen ? "Unpin application" : "Pin application"
                onClicked: root.context.togglePin(row.modelData.id)
            }
        }
    }
    Nocturne.ScrollEdges { view: resultsList; rightInset: 0; visible: !root.sessionMode }
    Nocturne.DeckText { x: 24; y: resultsList.y + 17; visible: !root.sessionMode && !root.context.results.length; text: root.context.modeError || (root.context.mode === "web" ? "Type a URL or search the web." : root.context.mode === "routines" ? "No routines found." : "Nothing found. Try another name."); color: "#857c91" }
    Rectangle { x: 24; y: resultsList.y + resultsList.height + 12; width: parent.width - 48; height: 1; color: "#352b3e"; visible: !root.sessionMode && root.showSessionButtons }
    Nocturne.DeckText {
        x: 24
        y: 24
        visible: root.sessionMode
        text: "SESSION"
        color: "#e6c385"
        font.letterSpacing: 1.5
    }
    Row {
        id: sessionActions
        x: 24
        y: root.sessionMode ? 58 : resultsList.y + resultsList.height + 23
        width: parent.width - 48
        spacing: 6
        visible: root.sessionMode || root.showSessionButtons
        Repeater {
            model: [{key:"lock", icon:"\uf023", name:"Lock"},{key:"logout", icon:"\uf08b", name:"Log out"},{key:"restart", icon:"\uf021", name:"Restart"},{key:"shutdown", icon:"\uf011", name:"Shut down"}]
            Nocturne.DeckButton {
                id: sessionButton
                required property var modelData
                required property int index
                readonly property bool selected: root.sessionMode && root.sessionIndex === index
                focusPolicy: root.sessionMode ? Qt.NoFocus : Qt.StrongFocus
                onHoveredChanged: { if (hovered && root.sessionMode) root.sessionIndex = index; }
                width: (sessionActions.width - 18) / 4
                height: root.sessionMode ? 56 : 32
                text: modelData.icon
                contentItem: Item {
                    implicitWidth: 64
                    implicitHeight: 18
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.verticalCenter: parent.verticalCenter
                        text: sessionButton.modelData.icon
                        font.family: "Symbols Nerd Font Mono"
                        font.pixelSize: 18
                        color: sessionButton.hovered || sessionButton.activeFocus || sessionButton.selected ? "#e6c385" : "#b3a0ce"
                    }
                }
                background: Rectangle {
                    radius: 10
                    color: sessionButton.down ? "#39303d" : sessionButton.hovered || sessionButton.selected ? "#302837" : "#24202a"
                    border.width: sessionButton.activeFocus ? 2 : 1
                    border.color: sessionButton.activeFocus ? "#e6c385" : sessionButton.selected ? "#806843" : "#403448"
                    Behavior on color { ColorAnimation { duration: 120 } }

                }
                Accessible.name: modelData.name
                Nocturne.HoverHint { visible: !root.sessionMode && sessionButton.hovered; text: sessionButton.modelData.name }
                onClicked: root.requestSession(modelData.key)
            }
        }
    }
    }
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: "#65111015"
        visible: root.pendingAction !== ""
        MouseArea { anchors.fill: parent }
        Row {
            anchors.centerIn: parent
            spacing: 10
            Nocturne.DeckButton { id: cancelButton; Keys.onLeftPressed: confirmButton.forceActiveFocus(); Keys.onRightPressed: confirmButton.forceActiveFocus(); text: "Cancel"; Keys.onReturnPressed: root.cancelConfirmation(); Keys.onEnterPressed: root.cancelConfirmation(); KeyNavigation.tab: confirmButton; KeyNavigation.backtab: confirmButton; onClicked: root.cancelConfirmation() }
            Nocturne.DeckButton { id: confirmButton; Keys.onLeftPressed: cancelButton.forceActiveFocus(); Keys.onRightPressed: cancelButton.forceActiveFocus(); Keys.onReturnPressed: root.context.sessionAction(root.pendingAction); Keys.onEnterPressed: root.context.sessionAction(root.pendingAction); KeyNavigation.tab: cancelButton; KeyNavigation.backtab: cancelButton; text: root.pendingAction === "shutdown" ? "Shut down" : root.pendingAction === "restart" ? "Restart" : "Log out"; chosen: true; contentItem: Text { text: confirmButton.text; font.family: "Liberation Mono"; font.pixelSize: 11; color: "#d79a91"; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter } onClicked: root.context.sessionAction(root.pendingAction) }
        }
    }

}
