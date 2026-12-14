import QtQuick
import "palette"

Item {
    required property var view
    property real rightInset: 8
    x: view.x
    y: view.y
    width: view.width
    height: view.height
    z: 2
    Rectangle {
        width: parent.width - parent.rightInset
        height: 12
        visible: !parent.view.atYBeginning
        gradient: Gradient {
            GradientStop { position: 0; color: Nocturne.bg }
            GradientStop { position: 1; color: Qt.alpha(Nocturne.bg, 0) }
        }
    }
    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width - parent.rightInset
        height: 12
        visible: !parent.view.atYEnd
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(Nocturne.bg, 0) }
            GradientStop { position: 1; color: Nocturne.bg }
        }
    }
}
