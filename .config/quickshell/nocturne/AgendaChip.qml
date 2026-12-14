import QtQuick
import "Agenda.js" as Agenda
import "palette"

Rectangle {
    id: chip
    required property var context
    property real textScale: 1
    readonly property var agenda: context.agenda
    readonly property var snapshot: agenda ? agenda.snapshot : null
    readonly property real now: agenda ? agenda.now : Date.now()
    readonly property var meeting: snapshot ? Agenda.todayNext(snapshot.meetings, now) : null
    readonly property bool soon: meeting !== null && (Agenda.imminent(meeting, now) || Agenda.current(meeting, now))
    readonly property color gold: Nocturne.gold
    readonly property color rose: Nocturne.rose
    signal activated()
    visible: meeting !== null
    width: row.implicitWidth + 28
    height: 46
    radius: 17
    color: hover.hovered ? Nocturne.surface2 : Nocturne.bg
    border.color: soon ? Nocturne.rose : Nocturne.plum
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
                color: Nocturne.fg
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
