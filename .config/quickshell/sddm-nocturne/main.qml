import QtQuick
import QtQuick.Window
import "palette"

Rectangle {
    id: root
    objectName: "sddmDisplay"
    color: Nocturne.abyss
    property string displayName: Screen.name
    readonly property string preferredScreenName: typeof config !== "undefined" && config.LoginScreen ? config.LoginScreen : "DP-2"
    readonly property string loginScreenName: {
        var screens = Qt.application.screens;
        for (var i = 0; i < screens.length; i++) {
            if (screens[i].name === preferredScreenName) return screens[i].name;
        }
        for (var j = 0; j < screens.length; j++) {
            if (screens[j].width >= screens[j].height) return screens[j].name;
        }
        return screens.length ? screens[0].name : displayName;
    }
    readonly property bool loginDisplay: displayName === loginScreenName
    Loader {
        objectName: "displayContent"
        anchors.fill: parent
        source: root.loginDisplay ? "LoginView.qml" : "AmbientView.qml"
    }
}
