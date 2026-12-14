import QtQuick
import QtQuick.Controls
import "palette"

Rectangle {
    id: root
    color: Nocturne.abyss
    property bool motionEnabled: true
    property bool goldFlowers: true
    required property var context
    property bool busy: false
    objectName: "nocturneLock"
    property bool responseVisible: false
    property bool revealPassword: false
    property string powerAction: ""
    property real drift: 0
    property date now: new Date()
    readonly property color gold: Nocturne.gold
    readonly property color violet: Nocturne.lavender
    readonly property color ivory: Nocturne.fg
    readonly property color ash: Nocturne.muted
    readonly property real unit: Math.min(width / 1600, height / 900)
    focus: true

    function submit() {
        if (busy || responseVisible) return;
        responseVisible = false;
        busy = true;
        var response = password.text;
        password.clear();
        revealPassword = false;
        context.submit(response);
    }
    function dismiss() {
        if (busy) return;
        responseVisible = false;
        password.clear();
        password.forceActiveFocus();
    }
    Keys.onEscapePressed: dismiss()
    onPowerActionChanged: { if (powerAction) forceActiveFocus(); }
    onResponseVisibleChanged: {
        if (responseVisible) {
            sealDissolve.stop();
            seal.step = 0;
            seal.scrambled = "▒he s░al h▒lds.";
            seal.forceActiveFocus();
            sealReveal.restart();
            scrambleTimer.restart();
        } else {
            scrambleTimer.stop();
            sealReveal.stop();
            sealDissolve.restart();
        }
    }
    Timer { interval: 30000; running: true; repeat: true; onTriggered: root.now = new Date() }
    Connections {
        target: root.context
        function onClearInput() { password.clear(); }
        function onFailed(reason) {
            root.busy = false;
            root.responseVisible = true;
            root.revealPassword = false;
            password.clear();
        }
    }
    Component.onCompleted: {
        if (account.text.length) password.forceActiveFocus();
        else account.forceActiveFocus();
    }
    SequentialAnimation on drift {
        running: root.motionEnabled
        loops: Animation.Infinite
        NumberAnimation { from: 0; to: -7; duration: 6500; easing.type: Easing.InOutSine }
        NumberAnimation { from: -7; to: 0; duration: 6500; easing.type: Easing.InOutSine }
    }
    FontLoader { id: makcasa; source: "assets/Makcasa-Regular.ttf" }
    Timer {
        running: root.motionEnabled && !root.busy && !root.responseVisible && !root.powerAction
        repeat: true
        interval: 1200
        onTriggered: {
            wordmarkFlicker.restart();
            interval = 4200 + Math.random() * 2800;
        }
    }
    SequentialAnimation {
        id: wordmarkFlicker
        NumberAnimation { target: wordmark; property: "opacity"; to: 0.32; duration: 65 }
        NumberAnimation { target: wordmark; property: "opacity"; to: 1; duration: 65 }
        NumberAnimation { target: wordmark; property: "opacity"; to: 0.55; duration: 55 }
        NumberAnimation { target: wordmark; property: "opacity"; to: 1; duration: 125 }
    }
    onMotionEnabledChanged: {
        if (!motionEnabled) {
            wordmarkFlicker.stop();
            wordmark.opacity = 1;
        }
    }

    component Note: Text {
        renderType: Text.CurveRendering
        color: root.ash
        textFormat: Text.PlainText
        font.family: "Liberation Mono"
        font.pixelSize: 10
        font.letterSpacing: 1.5
    }
    component QuietButton: Button {
        id: control
        property bool accented: false
        padding: 12
        implicitHeight: 36
        hoverEnabled: true
        contentItem: Text {
            text: control.text
            textFormat: Text.PlainText
            color: control.accented ? root.gold : root.violet
            font.family: "Liberation Mono"
            font.pixelSize: 11
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: 9
            color: control.down ? Nocturne.surface3 : control.hovered ? Nocturne.surface2 : Nocturne.bg
            border.color: control.activeFocus || control.accented ? Nocturne.goldDeep : Nocturne.plum
        }
    }

    Item {
        id: scene
        width: 1600
        height: 900
        scale: root.unit
        transformOrigin: Item.Center
        anchors.centerIn: parent

        Canvas {
            anchors.fill: parent
            onPaint: {
                var c = getContext("2d");
                c.reset();
                var haze = c.createRadialGradient(410, 500, 20, 410, 500, 720);
                haze.addColorStop(0, Nocturne.surface2);
                haze.addColorStop(0.55, Nocturne.bg);
                haze.addColorStop(1, Nocturne.abyss);
                c.fillStyle = haze;
                c.fillRect(0, 0, width, height);
                c.strokeStyle = Nocturne.surface3;
                c.lineWidth = 1;
                c.beginPath();
                c.moveTo(80, 159); c.lineTo(950, 159);
                c.moveTo(1000, 180); c.lineTo(1000, 730);
                c.stroke();
                for (var i = 0; i < 220; ++i) {
                    var x = ((i * 127.31) % 1600);
                    var y = ((i * 71.71) % 900);
                    c.fillStyle = i % 3 ? Nocturne.surface1 : Nocturne.surface2;
                    c.fillRect(x, y, 1, 1);
                }
            }
        }

        Note { x: 80; y: 44; text: "NOCTURNE  /  THE THRESHOLD"; color: root.gold }
        Text {
            id: wordmark
            renderType: Text.CurveRendering
            font.hintingPreference: Font.PreferNoHinting
            x: 76
            y: 68
            text: "TWI\ue03f\ue030T \ue04fRPENT"
            font.family: makcasa.name
            font.pixelSize: 68
            font.letterSpacing: 1.4
            color: root.ivory
        }
        Note { x: 82; y: 177; text: "A LITTLE WILDER. A LITTLE QUIETER."; font.pixelSize: 9 }

        Image {
            id: engraving
            x: 143
            y: 184 + root.drift
            width: 590
            height: 810
            source: root.goldFlowers ? "assets/serpent-gold-blended.png" : "assets/serpent-botanical.png"
            fillMode: Image.PreserveAspectFit
            opacity: 0.78
        }
        Item {
            x: 827
            y: 290
            width: 80
            height: 200
            Repeater {
                model: ["黄", "昏"]
                delegate: Text {
                    id: glyph
                    required property int index
                    required property string modelData
                    objectName: "japaneseGlyph" + index
                    y: index * 100
                    text: modelData
                    color: root.gold
                    opacity: 0.62
                    renderType: Text.CurveRendering
                    font.family: "Noto Serif CJK JP"
                    font.pixelSize: 65
                    Timer {
                        running: root.motionEnabled && !root.busy && !root.responseVisible && !root.powerAction
                        repeat: true
                        interval: 1800 + glyph.index * 1700
                        onTriggered: {
                            glyphFlicker.restart();
                            interval = 6500 + Math.random() * 6500;
                        }
                    }
                    SequentialAnimation {
                        id: glyphFlicker
                        NumberAnimation { target: glyph; property: "opacity"; to: 0.14; duration: 45 }
                        NumberAnimation { target: glyph; property: "opacity"; to: 0.62; duration: 60 }
                        NumberAnimation { target: glyph; property: "opacity"; to: 0.3; duration: 40 }
                        NumberAnimation { target: glyph; property: "opacity"; to: 0.62; duration: 120 }
                    }
                    Connections {
                        target: root
                        function onMotionEnabledChanged() {
                            if (!root.motionEnabled) {
                                glyphFlicker.stop();
                                glyph.opacity = 0.62;
                            }
                        }
                    }
                }
            }
        }
        Rectangle { x: 860; y: 494; width: 1; height: 153; color: Nocturne.goldDeep }
        Note { x: 797; y: 670; text: "BETWEEN\nDAY & NIGHT"; lineHeight: 1.7; font.pixelSize: 9 }
        Rectangle {
            x: 0; y: 792; width: 790; height: 108
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.alpha(Nocturne.abyss, 0) }
                GradientStop { position: 1; color: Nocturne.abyss }
            }
        }
        Text {
            x: 80
            y: 746
            text: "Beauty has a little bite."
            color: root.ivory
            font.family: "Noto Serif"
            font.italic: true
            font.pixelSize: 24
        }
        Note { x: 82; y: 786; text: "FLOWER / FANG / FAMILIAR"; font.pixelSize: 9; color: root.violet }

        Note { x: 1337; y: 44; width: 185; horizontalAlignment: Text.AlignRight; text: Qt.formatDateTime(root.now, "ddd · dd MMM").toUpperCase(); font.pixelSize: 9 }
        Text { x: 1320; y: 64; width: 202; horizontalAlignment: Text.AlignRight; text: Qt.formatDateTime(root.now, "hh:mm"); font.family: "Liberation Mono"; font.pixelSize: 28; color: root.gold; font.letterSpacing: 3 }

        Item {
            id: form
            x: 1084
            y: 222
            width: 360
            height: 485
            enabled: !root.busy && !root.powerAction && !root.responseVisible
            opacity: root.responseVisible || root.powerAction ? 0.25 : 1
            Behavior on opacity { NumberAnimation { duration: 180 } }
            Note { text: "01  /  ENTER YOUR SANCTUM"; color: root.gold; font.pixelSize: 9 }
            Text { y: 34; text: "Return to\nyour world."; font.family: "Noto Serif"; font.pixelSize: 41; lineHeight: 1.08; color: root.ivory }
            Note { y: 160; text: "ACCOUNT"; font.pixelSize: 9 }
            TextField {
                id: account
                y: 180
                width: parent.width
                height: 43
                text: root.context.username
                readOnly: true
                objectName: "account"
                placeholderText: "Username"
                placeholderTextColor: root.ash
                selectByMouse: true
                color: root.ivory
                font.family: "Liberation Mono"
                font.pixelSize: 14
                leftPadding: 0
                background: Rectangle { color: "transparent"; Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: account.activeFocus ? root.gold : Nocturne.plum } }
                KeyNavigation.tab: password
                onAccepted: password.forceActiveFocus()
            }
            Note { y: 248; text: "PASSWORD"; font.pixelSize: 9 }
            TextField {
                id: password
                objectName: "password"
                selectByMouse: true
                y: 268
                width: parent.width
                height: 43
                placeholderText: root.context.prompt === "PWD_" ? "Password" : root.context.prompt
                placeholderTextColor: Nocturne.muted
                echoMode: root.revealPassword || root.context.responseVisible ? TextInput.Normal : TextInput.Password
                inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                color: root.ivory
                leftPadding: 0
                rightPadding: 44
                font.family: "Liberation Mono"
                font.pixelSize: 14
                focus: true
                background: Rectangle { color: "transparent"; Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: password.activeFocus ? root.gold : Nocturne.plum } }
                onTextEdited: { if (root.responseVisible) root.responseVisible = false; }
                onAccepted: root.submit()
                Keys.onEscapePressed: root.dismiss()
            }
            QuietButton {
                x: parent.width - 36
                y: 270
                width: 36
                height: 32
                text: root.revealPassword ? "◉" : "◎"
                Accessible.name: "Show or hide password"
                onClicked: { root.revealPassword = !root.revealPassword; password.forceActiveFocus(); }
            }
            QuietButton {
                id: enterButton
                objectName: "enterSession"
                y: 342
                width: parent.width
                height: 44
                text: "UNLOCK SESSION                        →"
                accented: true
                onClicked: root.submit()
            }
            Note { y: 416; text: "YOUR SESSION IS SAFELY LOCKED."; font.pixelSize: 10 }
            Note { y: 452; text: "YOUR NEXT CHAPTER AWAITS."; font.pixelSize: 9 }
        }

        MouseArea {
            anchors.fill: parent
            z: 3
            visible: root.responseVisible
            onClicked: root.dismiss()
        }
        FocusScope {
            id: seal
            objectName: "failureSeal"
            x: 1000
            y: 418
            width: 528
            height: 211
            z: 4
            opacity: 0
            visible: root.responseVisible || opacity > 0
            property int step: 0
            property string scrambled: "The seal holds."
            Keys.onPressed: event => {
                event.accepted = true;
                if (!event.isAutoRepeat && !root.busy) root.dismiss();
            }
            MouseArea { anchors.fill: parent; onClicked: root.dismiss() }
            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: Qt.alpha(Nocturne.bg, 0) }
                    GradientStop { position: 0.12; color: Qt.alpha(Nocturne.surface1, 0.94) }
                    GradientStop { position: 0.85; color: Qt.alpha(Nocturne.surface1, 0.94) }
                    GradientStop { position: 1; color: Qt.alpha(Nocturne.bg, 0) }
                }
            }
            Rectangle {
                x: 26; y: 0; width: 476; height: 1
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: Qt.alpha(Nocturne.gold, 0) }
                    GradientStop { position: 0.45; color: Qt.alpha(Nocturne.gold, 0.8) }
                    GradientStop { position: 1; color: Qt.alpha(Nocturne.gold, 0) }
                }
            }
            Rectangle {
                x: 26; y: parent.height - 1; width: 476; height: 1
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: Qt.alpha(Nocturne.gold, 0) }
                    GradientStop { position: 0.6; color: Qt.alpha(Nocturne.gold, 0.4) }
                    GradientStop { position: 1; color: Qt.alpha(Nocturne.gold, 0) }
                }
            }
            Note { x: 58; y: 25; text: "黄昏  /  ACCESS SEALED"; color: root.gold; font.pixelSize: 10 }
            Text {
                objectName: "sealTitle"
                x: 56; y: 57; width: 420
                text: seal.scrambled
                font.family: "Noto Serif"
                font.pixelSize: 33
                renderType: Text.CurveRendering
                color: Nocturne.gold
            }
            Note { x: 58; y: 112; width: 412; text: root.context.errorText || "Password not accepted. Try again."; font.pixelSize: 11; font.letterSpacing: 0; wrapMode: Text.Wrap }
            Note { x: 58; y: 166; text: "PRESS A KEY TO BREAK THE SEAL"; font.pixelSize: 9; color: Nocturne.goldDim }
            Timer {
                id: scrambleTimer
                interval: 45
                repeat: true
                onTriggered: {
                    seal.step++;
                    var message = "The seal holds.";
                    var noise = "黄昏▒░01/<>";
                    var result = "";
                    for (var i = 0; i < message.length; i++) {
                        result += i < seal.step * 2 || message[i] === " " ? message[i] : noise[Math.floor(Math.random() * noise.length)];
                    }
                    seal.scrambled = result;
                    if (seal.step >= 8) stop();
                }
            }
            SequentialAnimation {
                id: sealReveal
                NumberAnimation { target: seal; property: "opacity"; from: 1; to: 0.7; duration: 45 }
                NumberAnimation { target: seal; property: "opacity"; to: 0.38; duration: 45 }
                NumberAnimation { target: seal; property: "opacity"; to: 1; duration: 70 }
                NumberAnimation { target: seal; property: "opacity"; to: 0.75; duration: 45 }
                NumberAnimation { target: seal; property: "opacity"; to: 1; duration: 160 }
            }
            NumberAnimation {
                id: sealDissolve
                target: seal
                property: "opacity"
                to: 0
                duration: 180
                onFinished: password.forceActiveFocus()
            }
        }

        Rectangle { x: 80; y: 839; width: 1442; height: 1; color: Nocturne.surface3 }
        Note { x: 80; y: 861; text: "TWILIGHT SERPENT  /  NOCTURNE"; font.pixelSize: 9 }

    }
}
