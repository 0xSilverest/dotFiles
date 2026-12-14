import Quickshell
import QtQuick
import QtQuick.Controls
import "Notifications.js" as Policy
import "palette"

Item {
    id: card
    required property var entry
    required property var center
    property bool archived: false
    readonly property bool urgent: entry.urgency === 2
    readonly property color accent: urgent ? Nocturne.rose : Nocturne.gold
    readonly property string subject: entry.summary || ""
    readonly property string kind: Policy.discKind(entry)
    readonly property bool round: kind === "image" || kind === "initials" || kind === "serpent"
    readonly property string iconSource: entry.icon ? (entry.icon.indexOf("/") === 0 || entry.icon.indexOf(":") >= 0 ? entry.icon : Quickshell.iconPath(entry.icon, true)) : ""
    readonly property string imageSource: entry.image ? (String(entry.image).indexOf("/") === 0 || String(entry.image).indexOf(":") >= 0 ? entry.image : Quickshell.iconPath(entry.image, true)) : ""
    readonly property bool imageIsIcon: entry.image ? String(entry.image).indexOf("/") < 0 && String(entry.image).indexOf(":") < 0 : false
    property string displayed: subject
    property int step: 0
    implicitWidth: 300
    implicitHeight: Math.ceil(content.implicitHeight + 24)
    opacity: archived ? 1 : 0

    function dismiss() {
        if (exit.running) return;
        exit.restart();
    }
    function scramble() {
        if (archived || subject.length === 0) {
            displayed = subject;
            return;
        }
        step = 0;
        displayed = Policy.decrypt(subject, 0, "黄昏▒░01/<>");
        steps.start();
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.alpha(Nocturne.surface1, 0) }
            GradientStop { position: 0.12; color: Qt.alpha(Nocturne.surface1, 0.95) }
            GradientStop { position: 0.88; color: Qt.alpha(Nocturne.surface1, 0.95) }
            GradientStop { position: 1; color: Qt.alpha(Nocturne.surface1, 0) }
        }
    }
    TornBand {
        anchors.fill: parent
        seed: card.entry.id
        fill: Qt.alpha(Nocturne.fg, 0.06)
        opacity: hover.hovered ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 160 } }
    }
    Rectangle {
        x: 20
        y: 0
        width: parent.width - 40
        height: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.rgba(card.accent.r, card.accent.g, card.accent.b, 0) }
            GradientStop { position: 0.45; color: Qt.rgba(card.accent.r, card.accent.g, card.accent.b, 0.85) }
            GradientStop { position: 0.55; color: Qt.rgba(card.accent.r, card.accent.g, card.accent.b, 1) }
            GradientStop { position: 1; color: Qt.rgba(card.accent.r, card.accent.g, card.accent.b, 0) }
        }
    }
    Rectangle {
        x: 20
        y: parent.height - 1
        width: parent.width - 40
        height: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.rgba(card.accent.r, card.accent.g, card.accent.b, 0) }
            GradientStop { position: 0.45; color: Qt.rgba(card.accent.r, card.accent.g, card.accent.b, 0.85) }
            GradientStop { position: 0.55; color: Qt.rgba(card.accent.r, card.accent.g, card.accent.b, 1) }
            GradientStop { position: 1; color: Qt.rgba(card.accent.r, card.accent.g, card.accent.b, 0) }
        }
    }
    HoverHandler {
        id: hover
        onHoveredChanged: {
            if (!card.archived) {
                if (hovered) card.center.hoveredId = card.entry.id;
                else if (card.center.hoveredId === card.entry.id) card.center.hoveredId = -1;
            }
        }
    }
    Accessible.role: Accessible.Button
    Accessible.name: entry.summary + ". Click to dismiss"
    Accessible.onPressAction: card.dismiss()
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: card.dismiss()
    }
    Row {
        id: content
        x: 12
        y: 11
        width: parent.width - 24
        spacing: 11
        Item {
            id: disc
            width: 34
            height: 34
            y: 1
            Rectangle {
                anchors.fill: parent
                radius: card.round ? 17 : 9
                clip: true
                visible: card.kind === "initials"
                gradient: Gradient {
                    GradientStop { position: 0; color: Nocturne.rose }
                    GradientStop { position: 0.62; color: Nocturne.muted }
                    GradientStop { position: 1; color: Nocturne.plum }
                }
                Text {
                    anchors.centerIn: parent
                    text: Policy.discText(card.entry)
                    color: Nocturne.bg
                    font.family: "Noto Serif"
                    font.pixelSize: 11
                }
            }
            Rectangle {
                anchors.fill: parent
                radius: 17
                visible: card.kind === "serpent"
                color: Nocturne.surface1
                border.width: 1
                border.color: Nocturne.plum
                SerpentMark { anchors.centerIn: parent; width: 19; height: 19; breathe: false; ink: Nocturne.goldDim }
            }
            Rectangle {
                anchors.fill: parent
                radius: 9
                visible: card.kind === "app"
                color: Nocturne.surface2
                border.width: 1
                border.color: Nocturne.plum
                Text {
                    anchors.centerIn: parent
                    text: Policy.initials(card.entry.app)
                    color: Nocturne.goldDim
                    font.family: "Liberation Mono"
                    font.pixelSize: 11
                }
                Image {
                    anchors.centerIn: parent
                    width: 22
                    height: 22
                    source: card.iconSource
                    sourceSize.width: 44
                    sourceSize.height: 44
                    visible: status === Image.Ready
                }
            }
            Rectangle {
                anchors.fill: parent
                radius: card.kind === "image" && !card.imageIsIcon ? 17 : 9
                clip: true
                visible: card.kind === "image" || card.kind === "art"
                color: Nocturne.surface2
                Image {
                    anchors.fill: parent
                    visible: !card.imageIsIcon
                    source: card.kind === "art" ? card.entry.art : card.imageSource
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.width: 68
                    sourceSize.height: 68
                }
                Image {
                    anchors.centerIn: parent
                    width: 20
                    height: 20
                    visible: card.imageIsIcon
                    source: card.imageSource
                    fillMode: Image.PreserveAspectFit
                    sourceSize.width: 40
                    sourceSize.height: 40
                }
            }
            Rectangle {
                width: 15
                height: 15
                radius: 7.5
                visible: card.kind === "initials" && card.iconSource !== ""
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.rightMargin: -3
                anchors.bottomMargin: -3
                color: Nocturne.surface2
                border.width: 2
                border.color: Nocturne.bg
                Image {
                    anchors.centerIn: parent
                    width: 9
                    height: 9
                    source: card.iconSource
                    sourceSize.width: 18
                    sourceSize.height: 18
                }
            }
        }
        Column {
            width: parent.width - 45
            spacing: 3
            Item {
                width: parent.width
                height: appLabel.implicitHeight
                DeckText {
                    id: appLabel
                    anchors.left: parent.left
                    anchors.right: timeText.left
                    anchors.rightMargin: 8
                    text: card.entry.app.toUpperCase() + (card.urgent ? "  ·  URGENT" : "")
                    color: card.urgent ? Nocturne.rose : Nocturne.goldDim
                    font.pixelSize: 8
                    font.letterSpacing: 1.1
                }
                DeckText {
                    id: timeText
                    anchors.right: parent.right
                    text: card.entry.time
                    color: Nocturne.muted
                    font.pixelSize: 8
                }
            }
            Text {
                width: parent.width
                text: card.displayed
                textFormat: Text.PlainText
                color: Nocturne.fg
                font.family: "Noto Serif"
                font.pixelSize: 14
                elide: Text.ElideRight
                maximumLineCount: 1
            }
            Text {
                width: parent.width
                visible: text.length > 0
                text: card.entry.body
                textFormat: Text.PlainText
                color: Nocturne.lavender
                font.family: "Liberation Mono"
                font.pixelSize: 9
                lineHeight: 1.35
                wrapMode: Text.Wrap
                maximumLineCount: card.archived ? 4 : 2
                elide: Text.ElideRight
            }
            Flow {
                width: parent.width
                spacing: 12
                visible: card.entry.live !== null && actionRepeater.count > 0
                Repeater {
                    id: actionRepeater
                    model: card.entry.live ? card.entry.live.actions : []
                    delegate: Item {
                        required property var modelData
                        width: label.implicitWidth
                        height: 14
                        DeckText {
                            id: label
                            text: modelData.text || "Open"
                            color: Nocturne.goldDim
                            font.pixelSize: 9
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: modelData.invoke()
                        }
                    }
                }
            }
        }
    }
    Timer {
        id: steps
        interval: 45
        repeat: true
        onTriggered: {
            card.step += 1;
            card.displayed = Policy.decrypt(card.subject, card.step, "黄昏▒░01/<>");
            if (card.step >= Policy.decryptSteps(card.subject)) {
                card.displayed = card.subject;
                stop();
            }
        }
    }
    Component.onCompleted: {
        if (archived) {
            displayed = subject;
            return;
        }
        reveal.start();
        scramble();
    }
    SequentialAnimation {
        id: reveal
        NumberAnimation { target: card; property: "opacity"; from: 0; to: 1; duration: 40 }
        NumberAnimation { target: card; property: "opacity"; to: 0.32; duration: 45 }
        NumberAnimation { target: card; property: "opacity"; to: 1; duration: 45 }
        NumberAnimation { target: card; property: "opacity"; to: 0.55; duration: 40 }
        NumberAnimation { target: card; property: "opacity"; to: 1; duration: 120 }
    }
    NumberAnimation {
        id: exit
        target: card
        property: "opacity"
        to: 0
        duration: 160
        easing.type: Easing.OutQuad
        onFinished: card.center.dismiss(card.entry.id)
    }
}
