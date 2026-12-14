import QtQuick
import QtQuick.Controls
import "palette"

Button {
    id: control
    property bool chosen: false
    implicitHeight: 34
    padding: 10
    hoverEnabled: true
    contentItem: Text {
        text: control.text
        textFormat: Text.PlainText
        color: control.enabled ? control.chosen ? Nocturne.gold : Nocturne.fg : Nocturne.muted
        font.family: "Liberation Mono"
        font.pixelSize: 11
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: Text.AlignHCenter
    }
    background: Rectangle {
        radius: 10
        color: control.down ? Nocturne.surface3 : control.hovered ? Nocturne.surface3 : Nocturne.surface1
        border.width: control.activeFocus ? 2 : 1
        border.color: control.activeFocus ? Nocturne.gold : control.chosen ? Nocturne.goldDeep : Nocturne.plum
    }
}
