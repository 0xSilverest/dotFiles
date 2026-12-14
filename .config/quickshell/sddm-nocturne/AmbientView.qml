import QtQuick
import "palette"

Rectangle {
    id: root
    color: Nocturne.abyss
    property date now: new Date()
    readonly property real unit: Math.min(width / 850, height / 1300)
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }
    FontLoader { id: makcasa; source: "assets/Makcasa-Regular.ttf" }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: Nocturne.abyss }
            GradientStop { position: 0.5; color: Nocturne.surface1 }
            GradientStop { position: 1; color: Nocturne.abyss }
        }
    }
    Item {
        width: 850
        height: 1300
        anchors.centerIn: parent
        scale: root.unit
        Text { x: 70; y: 62; text: "NOCTURNE  /  THE STILL HOURS"; color: Nocturne.goldDim; font.family: "Liberation Mono"; font.pixelSize: 12; font.letterSpacing: 2 }
        Text { x: 65; y: 104; text: Qt.formatDateTime(root.now, "hh:mm"); color: Nocturne.fg; font.family: "Noto Serif"; font.pixelSize: 92; renderType: Text.CurveRendering }
        Text { x: 71; y: 222; text: Qt.formatDateTime(root.now, "dddd · dd MMMM").toUpperCase(); color: Nocturne.lavender; font.family: "Liberation Mono"; font.pixelSize: 13; font.letterSpacing: 1.5 }
        Rectangle { x: 70; y: 266; width: 710; height: 1; color: Nocturne.plum }
        Image {
            x: 110
            y: 303
            width: 610
            height: 805
            source: "assets/serpent-gold-blended.png"
            fillMode: Image.PreserveAspectFit
            opacity: 0.65
        }
        Column {
            x: 714; y: 435; spacing: 15
            Repeater {
                model: ["黄", "昏"]
                delegate: Text {
                    id: glyph
                    required property int index
                    required property string modelData
                    text: modelData
                    color: Nocturne.goldDim
                    font.family: "Noto Serif CJK JP"
                    font.pixelSize: 43
                    renderType: Text.CurveRendering
                    opacity: 0.8
                    Timer { interval: 5000 + glyph.index * 3700; running: true; repeat: true; onTriggered: flicker.restart() }
                    SequentialAnimation {
                        id: flicker
                        NumberAnimation { target: glyph; property: "opacity"; to: 0.2; duration: 50 }
                        NumberAnimation { target: glyph; property: "opacity"; to: 0.8; duration: 65 }
                        NumberAnimation { target: glyph; property: "opacity"; to: 0.5; duration: 40 }
                        NumberAnimation { target: glyph; property: "opacity"; to: 0.8; duration: 120 }
                    }
                }
            }
        }
        Rectangle { x: 70; y: 1120; width: 710; height: 1; color: Nocturne.plum }
        Text { x: 70; y: 1148; text: "TWI\ue03f\ue030T \ue04fRPENT"; color: Nocturne.fg; font.family: makcasa.name; font.pixelSize: 43; renderType: Text.CurveRendering }
        Text { x: 72; y: 1218; text: "THE WORLD CAN WAIT.  /  UNLOCK ON YOUR MAIN DISPLAY"; color: Nocturne.lavender; font.family: "Liberation Mono"; font.pixelSize: 11; font.letterSpacing: 1 }
    }
}
