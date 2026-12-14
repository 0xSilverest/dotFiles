import QtQuick
import QtQuick.Controls
import "palette"

Rectangle {
    id: root
    color: Nocturne.abyss
    property bool motionEnabled: true
    property bool goldFlowers: true
    property bool busy: false
    objectName: "nocturneLogin"
    property bool responseVisible: false
    property bool revealPassword: false
    property string powerAction: ""
    property string message: ""
    property real drift: 0
    property date now: new Date()
    readonly property color gold: Nocturne.gold
    readonly property color violet: Nocturne.lavender
    readonly property color ivory: Nocturne.fg
    readonly property color ash: Nocturne.muted
    readonly property real unit: Math.min(width / 1600, height / 900)
    focus: true

    function submit() {
        if (busy || responseVisible || powerAction || !account.text.trim() || sessionCombo.currentIndex < 0) return;
        responseVisible = false;
        busy = true;
        message = "Opening the threshold…";
        sddm.login(account.text.trim(), password.text, sessionCombo.currentIndex);
    }
    function dismiss() {
        if (powerAction) powerAction = "";
        else if (responseVisible) responseVisible = false;
        password.forceActiveFocus();
    }
    function confirmPower() {
        if (powerAction === "restart" && sddm.canReboot) sddm.reboot();
        else if (powerAction === "shutdown" && sddm.canPowerOff) sddm.powerOff();
        powerAction = "";
    }
    Keys.onEscapePressed: dismiss()
    onPowerActionChanged: { if (powerAction) Qt.callLater(function() { powerCancel.forceActiveFocus(); }); }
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
        target: sddm
        function onLoginFailed() {
            root.busy = false;
            root.responseVisible = true;
            root.message = "";
            password.clear();
            root.revealPassword = false;
        }
        function onLoginSucceeded() {
            root.message = "Welcome back.";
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
                text: userModel.lastUser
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
                placeholderText: "Password"
                placeholderTextColor: Nocturne.muted
                echoMode: root.revealPassword ? TextInput.Normal : TextInput.Password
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
                text: "ENTER SESSION                         →"
                accented: true
                onClicked: root.submit()
            }
            ComboBox {
                id: sessionCombo
                objectName: "sessionPicker"
                y: 403
                width: parent.width
                height: 36
                model: sessionModel
                textRole: "name"
                currentIndex: sessionModel.lastIndex
                font.family: "Liberation Mono"
                font.pixelSize: 13
                leftPadding: 0
                rightPadding: 28
                hoverEnabled: true
                contentItem: Text {
                    renderType: Text.CurveRendering
                    text: sessionCombo.displayText
                    color: root.violet
                    font: sessionCombo.font
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                }
                indicator: Canvas {
                    x: parent.width - 17
                    y: 14
                    width: 10
                    height: 7
                    onPaint: {
                        var c = getContext("2d");
                        c.reset();
                        c.strokeStyle = root.gold;
                        c.lineWidth = 1.4;
                        c.beginPath();
                        c.moveTo(1, 1);
                        c.lineTo(5, 5);
                        c.lineTo(9, 1);
                        c.stroke();
                    }
                }
                background: Rectangle {
                    color: "transparent"
                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: 1
                        color: sessionCombo.activeFocus || sessionCombo.hovered ? root.gold : Nocturne.plum
                    }
                }
                delegate: ItemDelegate {
                    required property int index
                    required property string name
                    width: sessionCombo.width
                    height: 38
                    highlighted: sessionCombo.highlightedIndex === index
                    contentItem: Text { renderType: Text.CurveRendering; text: name; color: root.ivory; font: sessionCombo.font; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight }
                    background: Rectangle { radius: 6; color: parent.highlighted ? Nocturne.surface3 : "transparent" }
                }
                popup: Popup {
                    y: sessionCombo.height + 5
                    width: sessionCombo.width
                    padding: 5
                    implicitHeight: Math.min(contentItem.implicitHeight + 10, 200)
                    background: Rectangle { radius: 9; color: Nocturne.surface1; border.color: Nocturne.goldDeep }
                    contentItem: ListView {
                        clip: true
                        implicitHeight: contentHeight
                        model: sessionCombo.popup.visible ? sessionCombo.delegateModel : null
                        currentIndex: sessionCombo.highlightedIndex
                        ScrollIndicator.vertical: ScrollIndicator {}
                    }
                }
            }
            Note { y: 452; text: "YOUR NEXT CHAPTER AWAITS."; font.pixelSize: 9 }
        }

        Note { x: 1084; y: 739; width: 360; text: root.message; color: root.gold; font.letterSpacing: 0; wrapMode: Text.Wrap }
        Rectangle {
            visible: root.busy
            x: 1084
            y: 725
            height: 1
            width: 360
            color: Nocturne.plum
            Rectangle {
                width: 60; height: 1; color: root.gold
                NumberAnimation on x { from: 0; to: 300; duration: 700; loops: Animation.Infinite; running: root.busy }
            }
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
                if (!event.isAutoRepeat) root.dismiss();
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
            Note { x: 58; y: 112; width: 412; text: "Password not accepted. Try again."; font.pixelSize: 11; font.letterSpacing: 0; wrapMode: Text.Wrap }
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
                NumberAnimation { target: seal; property: "opacity"; from: 0; to: 1; duration: 65 }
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
        QuietButton { x: 1270; y: 851; width: 110; height: 31; text: "↻"; Accessible.name: "Restart"; enabled: sddm.canReboot; onClicked: root.powerAction = "restart" }
        QuietButton { x: 1391; y: 851; width: 131; height: 31; text: "⏻"; Accessible.name: "Shut down"; enabled: sddm.canPowerOff; onClicked: root.powerAction = "shutdown" }

        Rectangle {
            anchors.fill: parent
            visible: root.powerAction !== ""
            color: Qt.alpha(Nocturne.abyss, 0.4)
            MouseArea { anchors.fill: parent; onClicked: root.dismiss() }
            FocusScope {
                objectName: "powerDialog"
                anchors.centerIn: parent
                width: 600
                height: 238
                MouseArea { anchors.fill: parent }
                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: Qt.alpha(Nocturne.surface1, 0) }
                        GradientStop { position: 0.12; color: Qt.alpha(Nocturne.surface1, 0.94) }
                        GradientStop { position: 0.88; color: Qt.alpha(Nocturne.surface1, 0.94) }
                        GradientStop { position: 1; color: Qt.alpha(Nocturne.surface1, 0) }
                    }
                }
                Repeater {
                    model: [0, 237]
                    delegate: Rectangle {
                        required property int modelData
                        y: modelData
                        width: 600
                        height: 1
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: Qt.alpha(Nocturne.goldDim, 0) }
                            GradientStop { position: 0.5; color: Qt.alpha(Nocturne.goldDim, 0.6) }
                            GradientStop { position: 1; color: Qt.alpha(Nocturne.goldDim, 0) }
                        }
                    }
                }
                Note { y: 25; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: "TWILIGHT SERPENT  /  " + (root.powerAction === "restart" ? "BEGIN ANEW" : "NIGHTFALL"); color: Nocturne.goldDim; font.pixelSize: 9 }
                Text { y: 53; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.powerAction === "restart" ? "Begin again?" : "Let the night rest?"; font.family: "Noto Serif"; font.pixelSize: 32; renderType: Text.CurveRendering; color: Nocturne.gold }
                Note { y: 110; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.powerAction === "restart" ? "Restart this computer." : "Shut down this computer."; font.letterSpacing: 0; font.pixelSize: 12 }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 160
                    spacing: 14
                    QuietButton {
                        id: powerCancel
                        objectName: "powerCancel"
                        width: 150
                        height: 40
                        text: "Stay here"
                        onClicked: root.dismiss()
                        Keys.onReturnPressed: root.dismiss()
                        Keys.onEnterPressed: root.dismiss()
                        Keys.onLeftPressed: powerConfirm.forceActiveFocus()
                        Keys.onRightPressed: powerConfirm.forceActiveFocus()
                        KeyNavigation.tab: powerConfirm
                        KeyNavigation.backtab: powerConfirm
                    }
                    QuietButton {
                        id: powerConfirm
                        objectName: "powerConfirm"
                        width: 150
                        height: 40
                        text: root.powerAction === "restart" ? "Restart" : "Shut down"
                        accented: true
                        enabled: root.powerAction === "restart" ? sddm.canReboot : sddm.canPowerOff
                        onClicked: root.confirmPower()
                        Keys.onReturnPressed: root.confirmPower()
                        Keys.onEnterPressed: root.confirmPower()
                        Keys.onLeftPressed: powerCancel.forceActiveFocus()
                        Keys.onRightPressed: powerCancel.forceActiveFocus()
                        KeyNavigation.tab: powerCancel
                        KeyNavigation.backtab: powerCancel
                    }
                }
            }
        }
    }
}
