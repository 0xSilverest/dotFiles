import QtQuick
import QtQuick.Controls
import "palette"

ToolTip {
    id: hint
    delay: 500
    timeout: 3500
    padding: 9
    contentItem: Text {
        text: hint.text
        textFormat: Text.PlainText
        color: Nocturne.fg
        font.family: "Liberation Mono"
        font.pixelSize: 10
    }
    background: Rectangle {
        color: Nocturne.surface1
        radius: 8
        border.color: Nocturne.plum
    }
    enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 100 } }
    exit: Transition { NumberAnimation { property: "opacity"; from: 1; to: 0; duration: 70 } }
}
