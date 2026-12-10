import Quickshell
import QtQuick
import QtTest
import "." as Nocturne

ShellRoot {
    FloatingWindow {
        implicitWidth: 400
        implicitHeight: 300
        visible: true
        QtObject {
            id: mockCenter
            property int hoveredId: -1
            property int dismissed: -1
            function dismiss(id) { dismissed = id; }
        }
        QtObject {
            id: action
            property string text: "Open letter"
            property int invoked: 0
            function invoke() { invoked++; }
        }
        Nocturne.NotificationCard {
            id: card
            width: 300
            center: mockCenter
            entry: ({id:42, urgency:1, app:"Nocturne", summary:"A lighter touch", body:"Click the letter to dismiss", icon:"", image:"", time:"20:00", live:{actions:[action]}})
        }
        Timer { interval: 400; running: true; onTriggered: { test.test_interactions(); console.log("INTERACTIONS PASSED"); Qt.quit(); } }
        TestCase {
            id: test
            name: "NotificationCard"
            when: false
            function test_interactions() {
                wait(300);
                mouseClick(card, 100, 20);
                wait(260);
                compare(mockCenter.dismissed, 42);
                mockCenter.dismissed = -1;
                card.opacity = 1;
                mouseClick(card, 70, card.height - 16);
                compare(action.invoked, 1);
                compare(mockCenter.dismissed, -1);
                console.log("CLICK DISMISS AND ACTION BUTTON PASSED");
            }
        }
    }
}
