import QtQuick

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
            GradientStop { position: 0; color: "#1b1820" }
            GradientStop { position: 1; color: "#001b1820" }
        }
    }
    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width - parent.rightInset
        height: 12
        visible: !parent.view.atYEnd
        gradient: Gradient {
            GradientStop { position: 0; color: "#001b1820" }
            GradientStop { position: 1; color: "#1b1820" }
        }
    }
}
