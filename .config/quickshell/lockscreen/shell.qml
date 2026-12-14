import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import "palette"

ShellRoot {
    id: root
    readonly property var unlockScreen: Quickshell.screens.find(screen => screen.name === "DP-2")
        || Quickshell.screens.find(screen => screen.width >= screen.height)
        || Quickshell.screens[0] || null
    Component.onCompleted: Quickshell.watchFiles = false

    AuthContext {
        id: authentication
        onUnlocked: {
            sessionLock.locked = false
            Qt.quit()
        }
    }

    FileView {
        path: "/etc/pam.d/quickshell-lock"
        onLoaded: sessionLock.locked = true
        onLoadFailed: Qt.exit(1)
    }

    WlSessionLock {
        id: sessionLock
        locked: false

        WlSessionLockSurface {
            id: surface
            color: Nocturne.abyss
            Loader {
                anchors.fill: parent
                active: surface.screen !== null && root.unlockScreen !== null
                sourceComponent: surface.screen === root.unlockScreen ? unlockView : ambientView
            }
            Component {
                id: unlockView
                LockView { context: authentication }
            }
            Component {
                id: ambientView
                AmbientView {}
            }
        }
    }

    Timer {
        interval: 5000
        running: true
        onTriggered: {
            if (!sessionLock.secure)
                Qt.exit(1)
        }
    }
}
