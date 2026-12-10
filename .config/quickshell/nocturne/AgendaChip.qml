import QtQuick
import "Agenda.js" as Agenda

Rectangle {
    id: chip
    required property var context
    property real textScale: 1
    readonly property var agenda: context.agenda
    readonly property var snapshot: agenda ? agenda.snapshot : null
    readonly property real now: agenda ? agenda.now : Date.now()
    readonly property var meeting: snapshot ? Agenda.todayNext(snapshot.meetings, now) : null
    readonly property bool soon: meeting !== null && (Agenda.imminent(meeting, now) || Agenda.current(meeting, now))
    readonly property color gold: "#e6c385"
    readonly property color rose: "#df929b"
    signal activated()
    visible: meeting !== null
    width: row.implicitWidth + 28
    height: 46
    radius: 17
    color: hover.hovered ? "#29232f" : "#201b23"
    border.color: soon ? "#7a4d55" : "#403448"
    Behavior on color { ColorAnimation { duration: 160 } }

    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: chip.activated() }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 10
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 7
            height: 7
            radius: 3.5
            color: chip.soon ? chip.rose : chip.gold
            SequentialAnimation on opacity {
                running: chip.soon
                loops: Animation.Infinite
                alwaysRunToEnd: true
                NumberAnimation { to: 0.3; duration: 700 }
                NumberAnimation { to: 1; duration: 700 }
            }
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: 1
            DeckText {
                width: Math.min(implicitWidth, 210 * chip.textScale)
                text: chip.meeting ? chip.meeting.title || "Meeting" : ""
                color: "#e5ddd1"
                font.pixelSize: 12 * chip.textScale
            }
            DeckText {
                text: chip.meeting ? Agenda.barLabel(chip.meeting, chip.now) : ""
                color: chip.soon ? chip.rose : chip.gold
                font.pixelSize: 10 * chip.textScale
            }
        }
    }
}
