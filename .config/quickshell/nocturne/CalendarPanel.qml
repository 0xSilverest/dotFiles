import QtQuick
import QtQuick.Controls
import "Agenda.js" as Agenda
import "palette"

Rectangle {
    id: root
    required property var context
    readonly property var agenda: context.agenda
    readonly property var snapshot: agenda ? agenda.snapshot : null
    readonly property real now: agenda ? agenda.now : Date.now()
    readonly property color gold: Nocturne.gold
    readonly property color rose: Nocturne.rose
    readonly property color violet: Nocturne.lavender
    readonly property color paper: Nocturne.fg
    readonly property color ash: Nocturne.muted
    readonly property var monthNames: ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
    property string selected: Agenda.dayKey(Date.now())
    property string month: selected.slice(0, 7)
    property var form: null
    readonly property var dotDays: {
        var set = {};
        if (snapshot && snapshot.month === month) snapshot.days.forEach(function(d) { set[d] = true; });
        return set;
    }
    property var dayList: []
    function syncDay() { dayList = agenda && agenda.dayDate === selected ? agenda.dayMeetings : []; }
    Connections {
        target: root.agenda
        function onDayMeetingsChanged() { root.syncDay(); }
        function onDayDateChanged() { root.syncDay(); }
    }
    color: Nocturne.bg
    radius: 22
    border.color: Nocturne.goldDim
    implicitWidth: 400
    implicitHeight: content.implicitHeight + 36
    focus: true

    onSelectedChanged: { if (selected.slice(0, 7) !== month) month = selected.slice(0, 7); if (agenda) agenda.requestDay(selected); syncDay(); }
    onMonthChanged: if (agenda) agenda.requestMonth(month)
    Component.onCompleted: {
        if (!agenda) return;
        agenda.requestMonth(month);
        agenda.requestDay(selected);
        forceActiveFocus();
    }

    function openForm(meeting) {
        form = Agenda.formFor(meeting, selected);
        if (agenda) agenda.lastError = "";
        titleField.text = form.title;
        dateField.text = form.date;
        startField.text = form.start;
        endField.text = form.end;
        linkField.text = form.link;
        notesField.text = form.notes;
        Qt.callLater(function() { titleField.input.forceActiveFocus(); });
    }
    function closeForm() {
        form = null;
        root.forceActiveFocus();
    }
    function save() {
        var next = {
            id: form.id, title: titleField.text, date: dateField.text, start: startField.text, end: endField.text,
            allDay: form.allDay, link: linkField.text, notes: notesField.text, repeat: form.repeat
        };
        var result = Agenda.validateEvent(next);
        if (!result.ok) { agenda.lastError = result.error; return; }
        if (result.event.id) agenda.updateEvent(result.event);
        else agenda.addEvent(result.event);
        pendingSave.restart();
    }
    function cycleRepeat() {
        var order = ["none", "daily", "weekdays", "weekly"];
        var copy = Object.assign({}, form);
        copy.repeat = order[(order.indexOf(form.repeat) + 1) % order.length];
        form = copy;
    }
    function toggleAllDay() {
        var copy = Object.assign({}, form);
        copy.allDay = !form.allDay;
        form = copy;
    }
    Timer {
        id: pendingSave
        interval: 400
        onTriggered: if (root.agenda && root.agenda.lastError === "") root.closeForm()
    }

    Keys.onPressed: function(event) {
        if (root.form) return;
        var step = {};
        step[Qt.Key_Left] = -1; step[Qt.Key_Right] = 1; step[Qt.Key_Up] = -7; step[Qt.Key_Down] = 7;
        if (step[event.key] !== undefined) { root.selected = Agenda.addDays(root.selected, step[event.key]); event.accepted = true; }
        else if (event.key === Qt.Key_PageUp || event.key === Qt.Key_PageDown) {
            root.month = Agenda.shiftMonth(root.month, event.key === Qt.Key_PageUp ? -1 : 1);
            root.selected = root.month + "-01";
            event.accepted = true;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { root.openForm(null); event.accepted = true; }
    }

    component Small: DeckText {
        font.pixelSize: 10
        color: root.ash
    }
    component Field: Column {
        id: field
        property string label
        property alias text: input.text
        property alias input: input
        property string hint: ""
        spacing: 3
        Small { text: field.label; font.letterSpacing: 1.4 }
        Rectangle {
            width: field.width
            height: 30
            radius: 8
            color: Nocturne.surface1
            border.color: input.activeFocus ? root.gold : Nocturne.plum
            TextInput {
                id: input
                x: 9
                width: parent.width - 18
                anchors.verticalCenter: parent.verticalCenter
                color: root.paper
                selectionColor: Nocturne.plum
                selectedTextColor: root.paper
                font.family: "Liberation Mono"
                font.pixelSize: 12
                selectByMouse: true
                clip: true
                Keys.onEscapePressed: function(event) { root.closeForm(); event.accepted = true; }
                Keys.onReturnPressed: root.save()
                Keys.onEnterPressed: root.save()
                Text {
                    visible: !input.text && !input.activeFocus
                    text: field.hint
                    color: Nocturne.plum
                    font: input.font
                }
            }
        }
    }

    Column {
        id: content
        x: 18
        y: 18
        width: parent.width - 36
        spacing: 12

        Item {
            width: parent.width
            height: 30
            DeckButton { id: prevMonth; width: 30; implicitHeight: 28; padding: 2; text: "‹"; onClicked: { root.month = Agenda.shiftMonth(root.month, -1); root.selected = root.month + "-01"; } }
            DeckText {
                anchors.centerIn: parent
                text: root.monthNames[Number(root.month.slice(5, 7)) - 1] + " " + root.month.slice(0, 4)
                color: root.gold
                font.family: "Noto Serif"
                font.pixelSize: 16
            }
            Row {
                anchors.right: parent.right
                spacing: 6
                DeckButton { width: 30; implicitHeight: 28; padding: 2; text: "›"; onClicked: { root.month = Agenda.shiftMonth(root.month, 1); root.selected = root.month + "-01"; } }
                DeckButton { width: 30; implicitHeight: 28; padding: 2; text: "+"; chosen: root.form !== null && !root.form.id; onClicked: root.openForm(null) }
            }
        }

        Grid {
            id: grid
            columns: 7
            width: parent.width
            readonly property real cell: width / 7
            Repeater {
                model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                delegate: Small { required property string modelData; width: grid.cell; height: 18; text: modelData; horizontalAlignment: Text.AlignHCenter }
            }
            Repeater {
                model: Agenda.monthGrid(Number(root.month.slice(0, 4)), Number(root.month.slice(5, 7)))
                delegate: Item {
                    required property var modelData
                    readonly property bool isToday: modelData.date === Agenda.dayKey(root.now)
                    readonly property bool isSelected: modelData.date === root.selected
                    width: grid.cell
                    height: 32
                    Rectangle {
                        anchors.centerIn: parent
                        width: 32
                        height: 28
                        radius: 9
                        color: parent.isSelected ? Nocturne.surface3 : dayHover.hovered ? Nocturne.surface2 : "transparent"
                        border.width: parent.isToday ? 1 : 0
                        border.color: root.gold
                    }
                    DeckText {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -2
                        text: modelData.day
                        color: !modelData.inMonth ? Nocturne.plum : parent.isSelected || parent.isToday ? root.gold : root.paper
                        font.pixelSize: 12
                    }
                    Rectangle {
                        visible: root.dotDays[modelData.date] === true
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: parent.height - 8
                        width: 4
                        height: 4
                        radius: 2
                        color: parent.isToday ? root.rose : root.violet
                    }
                    HoverHandler { id: dayHover }
                    TapHandler { onTapped: { root.selected = modelData.date; root.closeForm(); } }
                }
            }
        }

        Rectangle { width: parent.width; height: 1; color: Nocturne.plum }

        Column {
            width: parent.width
            spacing: 8
            visible: root.form === null
            DeckText {
                text: Agenda.dayLabel(root.selected, root.now).toUpperCase()
                color: root.gold
                font.pixelSize: 10
                font.letterSpacing: 2
            }
            Small {
                visible: root.dayList.length === 0
                text: "No meetings. Enter or + adds one of your own."
            }
            Repeater {
                model: root.dayList
                delegate: MeetingRow { width: parent.width; meeting: modelData }
            }
        }

        Column {
            width: parent.width
            spacing: 8
            visible: root.form !== null
            Field { id: titleField; width: parent.width; label: "TITLE" }
            Row {
                spacing: 8
                Field { id: dateField; width: 128; label: "DATE"; hint: "YYYY-MM-DD" }
                Field { id: startField; width: 70; label: "START"; hint: "HH:MM"; visible: root.form && !root.form.allDay }
                Field { id: endField; width: 70; label: "END"; hint: "HH:MM"; visible: root.form && !root.form.allDay }
            }
            Row {
                spacing: 8
                DeckButton { implicitHeight: 28; padding: 6; text: "all day"; chosen: root.form !== null && root.form.allDay; onClicked: root.toggleAllDay() }
                DeckButton { implicitHeight: 28; padding: 6; text: "repeat: " + (root.form ? root.form.repeat : ""); chosen: root.form !== null && root.form.repeat !== "none"; onClicked: root.cycleRepeat() }
            }
            Field { id: linkField; width: parent.width; label: "LINK"; hint: "Teams, Meet, Zoom or any URL" }
            Field { id: notesField; width: parent.width; label: "NOTES"; hint: "passcode, dial-in, agenda" }
            Small {
                width: parent.width
                wrapMode: Text.Wrap
                text: "Notes are stored as plain text — fine for meeting passcodes, not for passwords."
            }
            Small {
                visible: root.agenda && root.agenda.lastError !== ""
                text: root.agenda ? root.agenda.lastError : ""
                color: root.rose
            }
            Row {
                spacing: 8
                DeckButton { implicitHeight: 30; text: "Save"; chosen: true; onClicked: root.save() }
                DeckButton { implicitHeight: 30; text: "Cancel"; onClicked: root.closeForm() }
                DeckButton {
                    implicitHeight: 30
                    text: "Delete"
                    visible: root.form !== null && root.form.id !== ""
                    onClicked: { root.agenda.deleteEvent(root.form.id); root.closeForm(); }
                }
            }
        }

        Column {
            width: parent.width
            Small { text: Agenda.syncedLabel(root.snapshot, root.now); color: root.snapshot && !root.snapshot.thunderbird ? root.rose : root.ash }
        }
    }

    component MeetingRow: Item {
        id: row
        property var meeting
        readonly property bool hideable: row.meeting.source !== "own"
        readonly property bool soon: Agenda.imminent(meeting, root.now)
        readonly property bool live: Agenda.current(meeting, root.now)
        readonly property bool canJoin: Agenda.joinable(meeting, root.now)
        height: body.implicitHeight + (hideable ? 26 : 12)
        Rectangle {
            anchors.fill: parent
            anchors.leftMargin: -8
            anchors.rightMargin: -8
            radius: 10
            color: row.live ? Nocturne.surface2 : rowHover.hovered ? Nocturne.surface2 : "transparent"
            border.width: row.live ? 1 : 0
            border.color: Nocturne.goldDeep
        }
        HoverHandler { id: rowHover }
        Column {
            id: body
            y: 6
            width: parent.width - actions.width - 10
            spacing: 2
            DeckText {
                width: parent.width
                text: Agenda.timeRange(row.meeting) + (row.live ? "  ·  now" : row.soon ? "  ·  " + Agenda.countdown(row.meeting, root.now) : "")
                color: row.soon || row.live ? root.gold : root.violet
                font.pixelSize: 10
            }
            DeckText { width: parent.width; text: row.meeting.title || "Meeting"; color: root.paper; font.pixelSize: 12 }
            DeckText {
                width: parent.width
                text: row.meeting.source === "own" ? "✎ yours" + (row.meeting.series ? " · repeats" : "") : (row.meeting.organizer || "") + (row.meeting.status === "pending" ? "  · pending" : "")
                visible: text !== ""
                color: root.ash
                font.pixelSize: 10
            }
            DeckText {
                width: parent.width
                text: row.meeting.notes
                visible: text !== ""
                color: Nocturne.fg
                font.pixelSize: 10
                wrapMode: Text.Wrap
                maximumLineCount: 3
            }
        }
        Column {
            id: actions
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            DeckButton {
                width: 56
                implicitHeight: 26
                padding: 4
                text: "Join"
                visible: row.meeting.link !== ""
                enabled: row.canJoin
                chosen: row.canJoin
                onClicked: root.agenda.join(row.meeting.link)
            }
            DeckButton {
                width: 56
                implicitHeight: 26
                padding: 4
                text: "Edit"
                visible: row.meeting.source === "own"
                onClicked: root.openForm(row.meeting)
            }
        }
        Row {
            anchors.left: body.left
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 4
            spacing: 4
            visible: rowHover.hovered && row.meeting.source !== "own"
            Small {
                text: "hide"
                color: hideTap.hovered ? root.paper : root.ash
                HoverHandler { id: hideTap; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: { root.agenda.hide(row.meeting.id); root.agenda.requestDay(root.selected); } }
            }
            Small {
                visible: row.meeting.series === true
                text: "· all"
                color: hideAll.hovered ? root.paper : root.ash
                HoverHandler { id: hideAll; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: { root.agenda.hideSeries(row.meeting.id); root.agenda.requestDay(root.selected); } }
            }
        }
    }
}
