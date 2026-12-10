import Quickshell
import QtQuick

ShellRoot {
    AuthContext {
        id: authentication
        onUnlocked: Qt.quit()
    }

    FloatingWindow {
        title: "Twilight Serpent lock preview"
        implicitWidth: 1280
        implicitHeight: 720
        color: "#181616"

        Loader {
            anchors.fill: parent
            sourceComponent: Quickshell.env("QS_LOCK_AMBIENT") === "1" ? ambientView : unlockView
        }
        Component { id: unlockView; LockView { context: authentication } }
        Component { id: ambientView; AmbientView {} }
    }
}
