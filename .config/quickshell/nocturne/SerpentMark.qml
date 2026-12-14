import QtQuick
import "palette"

Item {
    id: root
    property color ink: Nocturne.lavender
    property color eyes: Nocturne.gold
    property bool awake: false
    property bool breathe: true
    implicitWidth: 42
    implicitHeight: 42
    transformOrigin: Item.Center

    Image {
        anchors.fill: parent
        source: "assets/serpent.svg"
        fillMode: Image.PreserveAspectFit
        sourceSize.width: Math.ceil(width * 2)
        sourceSize.height: Math.ceil(height * 2)
        smooth: true
    }

    // Two slow, mismatched periods so the pulse never lands on a beat you can
    // count. This is the only ambient motion in the rail.
    SequentialAnimation on scale {
        running: root.breathe
        loops: Animation.Infinite
        NumberAnimation { from: 1.0; to: 1.035; duration: 2600; easing.type: Easing.InOutSine }
        NumberAnimation { from: 1.035; to: 1.0; duration: 2600; easing.type: Easing.InOutSine }
    }
    SequentialAnimation on opacity {
        running: root.breathe
        loops: Animation.Infinite
        NumberAnimation { from: 0.86; to: 1.0; duration: 3400; easing.type: Easing.InOutSine }
        NumberAnimation { from: 1.0; to: 0.86; duration: 3400; easing.type: Easing.InOutSine }
    }
}
