import QtQuick
import QtTest
import ".."

Item {
    width: 400
    height: 300

    QtObject {
        id: ctx
        property int batteryPercent: 82
        property string batteryLevel: "normal"
        property string batteryHint: "Discharging"
        property real batteryWatts: 8.4
        property int batteryHealth: 91
        property int powerMode: 1
        property var powerModes: [{id:0, name:"Saver"}, {id:1, name:"Balanced"}, {id:2, name:"Performance"}]
        function setPowerMode(mode) { powerMode = mode; }
    }

    BatteryPanel { id: panel; width: 370; height: 244; context: ctx }

    TestCase {
        name: "BatteryPanel"
        when: windowShown

        function init() {
            ctx.powerMode = 1;
            ctx.powerModes = [{id:0, name:"Saver"}, {id:1, name:"Balanced"}, {id:2, name:"Performance"}];
            panel.forceActiveFocus();
        }
        function test_click() {
            mouseClick(panel, 60, 200);
            compare(ctx.powerMode, 0);
            mouseClick(panel, 310, 200);
            compare(ctx.powerMode, 2);
        }
        function test_keys() {
            keyClick(Qt.Key_Right);
            compare(ctx.powerMode, 2);
            keyClick(Qt.Key_L);
            compare(ctx.powerMode, 2);
            keyClick(Qt.Key_H);
            keyClick(Qt.Key_Left);
            keyClick(Qt.Key_Left);
            compare(ctx.powerMode, 0);
        }
        function test_without_performance() {
            ctx.powerModes = [{id:0, name:"Saver"}, {id:1, name:"Balanced"}];
            keyClick(Qt.Key_Right);
            compare(ctx.powerMode, 1);
            mouseClick(panel, 300, 200);
            compare(ctx.powerMode, 1);
        }
    }
}
