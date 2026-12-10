import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import QtQuick.Controls

Scope {
    id: root
    required property var center
    required property var context
    readonly property var activeScreen: Quickshell.screens.find(function(s) { return Hyprland.focusedMonitor && s.name === Hyprland.focusedMonitor.name; }) || Quickshell.screens[0] || null
    PanelWindow {
        id: popup
        screen: root.activeScreen
        anchors { top: true; right: true }
        margins { top: root.context.barHeight + 14; right: 18 }
        implicitWidth: 300
        implicitHeight: Math.min(screen ? screen.height - root.context.barHeight - 36 : 900, stack.implicitHeight)
        visible: root.center.toasts.length > 0 && !root.center.opened
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "nocturne-notifications"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        mask: Region { item: stack }
        Column {
            id: stack
            width: parent.width
            spacing: 8
            Repeater {
                model: root.center.toasts
                NotificationCard {
                    required property var modelData
                    width: stack.width
                    entry: modelData
                    center: root.center
                }
            }
        }
    }
}
