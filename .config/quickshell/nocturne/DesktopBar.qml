import Quickshell
import Quickshell.Wayland
import QtQuick

PanelWindow {
    id: bar
    required property var context
    readonly property bool expanded: daily.openPanel !== ""
    screen: context.barScreen
    anchors { top: true; left: true; right: true }
    implicitHeight: screen ? screen.height : 1080
    exclusiveZone: context.reserveSpace ? context.barHeight : 0
    exclusionMode: context.reserveSpace ? ExclusionMode.Normal : ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "nocturne-bar"
    WlrLayershell.keyboardFocus: expanded ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: Region {
        width: bar.width
        height: bar.expanded ? bar.height : bar.context.barHeight
    }
    DailySurface {
        id: daily
        anchors.fill: parent
        context: bar.context
        desktop: true
        Component.onCompleted: bar.context.dailySurface = this
    }
    onExpandedChanged: { if (expanded) Qt.callLater(function() { daily.focusPanel(); }); }
}
