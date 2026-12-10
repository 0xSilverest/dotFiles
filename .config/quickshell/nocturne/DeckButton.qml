import QtQuick
import QtQuick.Controls

Button {
    id: control
    property bool chosen: false
    implicitHeight: 34
    padding: 10
    hoverEnabled: true
    contentItem: Text {
        text: control.text
        textFormat: Text.PlainText
        color: control.enabled ? control.chosen ? "#e6c385" : "#e5ddd1" : "#857c91"
        font.family: "Liberation Mono"
        font.pixelSize: 11
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: Text.AlignHCenter
    }
    background: Rectangle {
        radius: 10
        color: control.down ? "#39303d" : control.hovered ? "#302837" : "#24202a"
        border.width: control.activeFocus ? 2 : 1
        border.color: control.activeFocus ? "#e6c385" : control.chosen ? "#806843" : "#403448"
    }
}
