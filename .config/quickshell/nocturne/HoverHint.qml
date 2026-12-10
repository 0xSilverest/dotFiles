import QtQuick
import QtQuick.Controls

ToolTip {
    id: hint
    delay: 500
    timeout: 3500
    padding: 9
    contentItem: Text {
        text: hint.text
        textFormat: Text.PlainText
        color: "#e5ddd1"
        font.family: "Liberation Mono"
        font.pixelSize: 10
    }
    background: Rectangle {
        color: "#241e2b"
        radius: 8
        border.color: "#504158"
    }
    enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 100 } }
    exit: Transition { NumberAnimation { property: "opacity"; from: 1; to: 0; duration: 70 } }
}
