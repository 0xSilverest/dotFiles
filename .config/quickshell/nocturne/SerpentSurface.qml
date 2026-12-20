import QtQuick
import QtQuick.Controls
import Qt5Compat.GraphicalEffects
import "palette"

Item {
    id: root
    required property var context
    property bool showcase: true
    property bool breathing: true
    // Design-space pixels the rail drops below its geometric centre. The
    // reserved strip ends at barHeight, but the window gap (Hyprland
    // gaps_out) lives below it, so a perfectly centred rail reads
    // top-heavy: the pill hugs the screen edge while the windows float
    // away underneath. Tuned against a 6px top gap; raise it to sink the
    // rail, lower it to lift it.
    readonly property real railSink: 3
    // Slow travelling highlight across the crest wordmark. The only thing in
    // the rail that moves on its own.
    property real glint: 0
    readonly property real textScale: context.preview === false ? 1 / context.barScale : 1
    property string selectedDrawer: ""
    signal panelRequested(string name, var trigger)
    readonly property color gold: Nocturne.gold
    readonly property color violet: Nocturne.lavender
    readonly property color paper: Nocturne.fg
    readonly property color ash: Nocturne.muted
    readonly property var sigils: ["λ", "β", "γ", "δ", "ε"]
    readonly property var names: ["WANDER", "MAKE", "LISTEN", "DISCOVER", "RETURN"]

    SequentialAnimation on glint {
        running: true
        loops: Animation.Infinite
        NumberAnimation { from: 0; to: 1; duration: 7000; easing.type: Easing.InOutSine }
        NumberAnimation { from: 1; to: 0; duration: 7000; easing.type: Easing.InOutSine }
    }

    FontLoader {
        id: makcasa
        source: "assets/Makcasa-Regular.ttf"
    }

    function focusLauncher() { context.launcher.show("apps"); exhibitLauncher.reset(); }
    function panelTrigger(name) {
        switch (name) {
            case "home": return crest;
            case "letters": return correspondence;
            case "vitals": return vitalsControl;
            case "output": return outputControl;
            case "input": return inputControl;
            case "media": return mediaControl;
            case "wifi": return wifiControl;
            case "tray": return trayControl;
            case "battery": return batteryControl.visible ? batteryControl : null;
            case "calendar": return clockControl;
        }
        return null;
    }

    component Label: Text {
        color: root.ash
        font.family: "Liberation Mono"
        font.pixelSize: 10 * root.textScale
        font.letterSpacing: 1.6
        textFormat: Text.PlainText
    }

    component Glyph: Button {
        id: control
        property bool lit: false
        property string hint: ""
        property int boxSize: 36
        property int iconSize: 15
        property int boxRadius: 12
        width: control.boxSize
        height: control.boxSize
        padding: 0
        hoverEnabled: true
        Accessible.name: hint
        HoverHint {
            visible: control.hovered && control.hint !== ""
            text: control.hint
        }
        contentItem: Text {
            text: control.text
            font.family: "Symbols Nerd Font Mono"
            font.pixelSize: control.iconSize * root.textScale
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: control.lit ? root.gold : root.violet
        }
        background: Rectangle {
            radius: control.boxRadius
            color: control.down ? Nocturne.surface3 : control.hovered ? Nocturne.surface2 : "transparent"
            border.width: 1
            border.color: control.lit ? Nocturne.borderActive : "transparent"
            Behavior on color { ColorAnimation { duration: 160 } }
        }
    }

    component Trace: Canvas {
        id: trace
        property var values: []
        property color ink: root.violet
        onValuesChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            var c = getContext("2d");
            c.reset();
            if (values.length < 2) return;
            var step = width / (values.length - 1);
            var offset = width - (values.length - 1) * step;
            c.beginPath();
            c.moveTo(offset, height - values[0] / 100 * (height - 4) - 2);
            for (var i = 1; i < values.length; ++i)
                c.lineTo(offset + i * step, height - values[i] / 100 * (height - 4) - 2);
            c.strokeStyle = ink;
            c.lineWidth = 1.5;
            c.stroke();
            c.lineTo(width, height);
            c.lineTo(offset, height);
            c.closePath();
            var fill = c.createLinearGradient(0, 0, 0, height);
            fill.addColorStop(0, Qt.rgba(ink.r, ink.g, ink.b, 0.20));
            fill.addColorStop(1, Qt.rgba(ink.r, ink.g, ink.b, 0));
            c.fillStyle = fill;
            c.fill();
        }
    }

    component Card: Rectangle {
        color: Nocturne.bg
        radius: 22
        border.color: Nocturne.borderInactive
        border.width: 1
    }

    component QuietButton: Button {
        id: control
        property bool chosen: false
        padding: 12
        topPadding: 9
        bottomPadding: 9
        hoverEnabled: true
        contentItem: Text {
            text: control.text
            color: control.chosen ? root.gold : root.paper
            font.family: "Liberation Mono"
            font.pixelSize: 11 * root.textScale
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: 10
            color: control.hovered ? Nocturne.surface3 : Nocturne.surface1
            border.color: control.chosen ? Nocturne.borderActive : Nocturne.borderInactive
        }
    }

    Canvas {
        anchors.fill: parent
        visible: root.showcase
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            var c = getContext("2d");
            c.reset();
            var haze = c.createRadialGradient(width * 0.24, height * 0.65, 0, width * 0.24, height * 0.65, width * 0.68);
            haze.addColorStop(0, Nocturne.surface2);
            haze.addColorStop(0.7, Nocturne.abyss);
            haze.addColorStop(1, Nocturne.abyss);
            c.fillStyle = haze;
            c.fillRect(0, 0, width, height);
            c.strokeStyle = Nocturne.surface1;
            c.lineWidth = 1;
            for (var y = 28; y < height; y += 36) {
                for (var x = 28; x < width; x += 36) {
                    c.beginPath(); c.moveTo(x - 2, y); c.lineTo(x + 2, y); c.stroke();
                }
            }
            c.strokeStyle = Nocturne.surface2;
            c.beginPath();
            c.moveTo(width * 0.28, height);
            c.bezierCurveTo(width * 0.88, height * 0.50, width * 0.10, height * 0.25, width * 0.70, 0);
            c.stroke();
        }
    }

    Label {
        x: 32
        y: 24
        visible: root.showcase
        text: "TWILIGHT SERPENT  /  NOCTURNE"
        color: root.violet
    }
    Label {
        anchors.right: parent.right
        anchors.rightMargin: 32
        y: 24
        visible: root.showcase
        text: "A QUIET THING. VERY MUCH ALIVE."
    }

    Item {
        id: rail
        x: root.showcase ? 28 : 12
        y: root.showcase ? 66 : root.context.preview ? 6 : Math.round((root.context.barHeight / root.context.barScale - 62) / 2) + root.railSink
        width: parent.width - x * 2
        height: 62

        Rectangle {
            id: crest
            width: root.showcase ? 250 : wordmark.x + wordmark.width + correspondence.width + 6
            height: 50
            anchors.verticalCenter: parent.verticalCenter
            radius: 18
            color: Nocturne.bg
            border.color: root.selectedDrawer === "sanctum" ? Nocturne.borderActive : Nocturne.borderInactive

            SerpentMark {
                visible: false
                x: 10
                anchors.verticalCenter: parent.verticalCenter
                width: 28
                height: 28
                ink: root.violet
                eyes: root.gold
                awake: root.selectedDrawer === "sanctum"
                breathe: root.breathing
            }
            Item {
                id: wordmark
                x: 14
                width: wordmarkText.width
                height: wordmarkText.height
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: 2

                Text {
                    id: wordmarkText
                    visible: false
                    text: "TWI\ue03f\ue030T \ue04fRPENT"
                    color: "white"
                    font.family: makcasa.name
                    font.pixelSize: 26 * root.textScale
                    font.letterSpacing: 0.6
                    textFormat: Text.PlainText
                }
                LinearGradient {
                    anchors.fill: parent
                    source: wordmarkText
                    start: Qt.point(-0.35 * width + 0.7 * width * root.glint, 0)
                    end: Qt.point(0.65 * width + 0.7 * width * root.glint, 0)
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: root.gold }
                        GradientStop { position: 0.15; color: root.gold }
                        GradientStop { position: 0.45; color: Nocturne.wordmarkRose }
                        GradientStop { position: 0.70; color: Nocturne.wordmarkViolet }
                        GradientStop { position: 1.0; color: Nocturne.wordmarkViolet }
                    }
                }
            }
            Item {
                id: correspondence
                x: wordmark.x + wordmark.width + 1
                anchors.verticalCenter: parent.verticalCenter
                width: 29
                height: parent.height
                visible: !root.showcase
                readonly property bool active: root.selectedDrawer === "letters"
                readonly property int count: root.context.notifications.unread
                readonly property color ink: active || letterHover.containsMouse ? root.gold : count > 0 ? Nocturne.muted : Nocturne.plum
                Canvas {
                    id: tail
                    x: 2
                    y: 23
                    width: 12
                    height: 7
                    onPaint: {
                        var c = getContext("2d");
                        c.reset();
                        c.beginPath();
                        c.moveTo(0, 4);
                        c.bezierCurveTo(4, 4, 6, 2, 9, 2.5);
                        c.quadraticCurveTo(10, 2.5, 12, 3);
                        c.strokeStyle = correspondence.ink;
                        c.lineWidth = 0.65;
                        c.stroke();
                    }
                    Connections { target: correspondence; function onInkChanged() { tail.requestPaint(); } }
                }
                Text {
                    x: 16
                    y: 16
                    text: correspondence.count > 99 ? "99⁺" : correspondence.count > 0 ? String(correspondence.count) : "·"
                    color: correspondence.ink
                    font.family: "Liberation Mono"
                    font.pixelSize: 8 * root.textScale
                    Behavior on color { ColorAnimation { duration: 180 } }
                }
                Rectangle {
                    x: 18; y: 31; width: 2; height: 1
                    color: Nocturne.muted
                    visible: root.context.notifications.quiet
                }
                MouseArea {
                    id: letterHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.panelRequested("letters", correspondence)
                }
                HoverHint { visible: letterHover.containsMouse; text: "Night Letters · " + correspondence.count + " unread" + (root.context.notifications.quiet ? " · Quiet hours" : "") }
            }
            MouseArea {
                id: crestHover
                width: root.showcase ? parent.width : correspondence.x
                height: parent.height
                hoverEnabled: true
                onClicked: { if (root.showcase) root.selectedDrawer = "sanctum"; root.panelRequested("home", crest); }
            }
        }

        Rectangle {
            id: spine
            width: 260
            height: 46
            anchors.centerIn: parent
            radius: 21
            color: Nocturne.bg
            border.color: Nocturne.borderInactive

            Repeater {
                model: 4
                Rectangle {
                    required property int index
                    x: 44 + index * 51
                    y: parent.height / 2
                    width: 18
                    height: 1
                    color: Nocturne.plum
                }
            }
            Rectangle {
                visible: root.context.workspace >= 1 && root.context.workspace <= 5
                x: 6 + (root.context.workspace - 1) * 51
                y: 6
                width: 44
                height: 34
                topLeftRadius: root.context.workspace === 1 ? 14 : 11
                bottomLeftRadius: topLeftRadius
                topRightRadius: root.context.workspace === 5 ? 14 : 11
                bottomRightRadius: topRightRadius
                color: Nocturne.surface3
                border.color: Nocturne.goldDim
                Behavior on x { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                Behavior on topLeftRadius { NumberAnimation { duration: 220; easing.type: Easing.InOutQuad } }
                Behavior on topRightRadius { NumberAnimation { duration: 220; easing.type: Easing.InOutQuad } }
            }
            Row {
                x: 6
                anchors.verticalCenter: parent.verticalCenter
                spacing: 7
                Repeater {
                    id: workspaceNodes
                    model: 5
                    Item {
                        id: node
                        required property int index
                        width: 44
                        height: 34
                        readonly property bool active: root.context.workspace === index + 1
                        Text {
                            anchors.centerIn: parent
                            text: root.sigils[node.index]
                            color: node.active ? root.gold : wsMouse.containsMouse ? root.paper : root.violet
                            font.family: "Liberation Mono"
                            font.pixelSize: 15 * root.textScale
                        }
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: parent.height - 4
                            width: 3
                            height: 2
                            radius: 1
                            color: node.active ? root.gold : Nocturne.muted
                            visible: !node.active && root.context.occupied(node.index + 1)
                        }
                        MouseArea {
                            id: wsMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.context.chooseWorkspace(node.index + 1)
                            onWheel: function(wheel) {
                                var next = root.context.workspace + (wheel.angleDelta.y > 0 ? -1 : 1);
                                if (next >= 1 && next <= 5) root.context.chooseWorkspace(next);
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            id: controlCluster
            width: root.showcase ? 286 : 394 + (batteryControl.visible ? batteryControl.width + 13.2 : 0)
            height: 46
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            radius: 17
            color: Nocturne.bg
            border.color: Nocturne.borderInactive
            Row {
                x: Math.round((parent.width - implicitWidth) / 2)
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                Item {
                    id: vitalsControl
                    width: 56
                    height: 30
                    anchors.verticalCenter: parent.verticalCenter
                    Label { x: 3; text: "VITALS"; font.pixelSize: 9 * root.textScale; font.letterSpacing: 0.8 }
                    Text { x: 3; y: 12; text: root.context.cpu + "%"; color: root.violet; font.family: "Liberation Mono"; font.pixelSize: 11 * root.textScale }
                    Trace { x: 35; y: 11; width: 19; height: 16; values: root.context.cpuHistory }
                    MouseArea { anchors.fill: parent; onClicked: { if (root.showcase) root.selectedDrawer = "vitals"; root.panelRequested("vitals", parent); } }
                }
                // 1.2px: the rail is drawn at 86%, and a 1px divider at this
                // position falls between pixel samples and disappears.
                Rectangle { width: 1.2; height: 18; color: Nocturne.plum; anchors.verticalCenter: parent.verticalCenter }
                Glyph { id: outputControl; boxSize: 30; iconSize: 14; boxRadius: 10; anchors.verticalCenter: parent.verticalCenter; text: root.context.muted ? "\ueee8" : root.context.outputGlyph; lit: root.selectedDrawer === "audio" || root.selectedDrawer === "output"; hint: "Output devices"; onClicked: { if (root.showcase) root.selectedDrawer = "audio"; root.panelRequested("output", this); } }
                Glyph { id: inputControl; boxSize: 30; iconSize: 14; boxRadius: 10; anchors.verticalCenter: parent.verticalCenter; text: root.context.micMuted ? "\uf131" : "\uf130"; lit: !root.context.micMuted; hint: "Microphone devices"; onClicked: root.panelRequested("input", this) }
                Glyph { id: mediaControl; boxSize: 30; iconSize: 14; boxRadius: 10; anchors.verticalCenter: parent.verticalCenter; visible: !root.showcase; text: "\uf001"; lit: root.selectedDrawer === "media"; hint: "Media players"; onClicked: root.panelRequested("media", this) }
                Glyph { id: wifiControl; boxSize: 30; iconSize: 14; boxRadius: 10; anchors.verticalCenter: parent.verticalCenter; visible: !root.showcase; text: root.context.connectionType === "ethernet" ? "\uef44" : root.context.connectionType === "disconnected" ? "\uf127" : "\uf1eb"; lit: root.context.connectionType === "ethernet" || root.context.connectionType === "wifi"; hint: root.context.connectionLabel || "Network connections"; onClicked: root.panelRequested("wifi", this) }
                Glyph { id: trayControl; boxSize: 30; iconSize: 14; boxRadius: 10; anchors.verticalCenter: parent.verticalCenter; visible: !root.showcase; text: "\uf141"; hint: "System tray"; onClicked: root.panelRequested("tray", this) }
                Rectangle { visible: batteryControl.visible; width: 1.2; height: 18; color: Nocturne.plum; anchors.verticalCenter: parent.verticalCenter }
                Item {
                    id: batteryControl
                    readonly property color ink: {
                        switch (root.context.batteryLevel) {
                            case "plugged": return root.gold;
                            case "low": return Nocturne.warning;
                            case "critical": return Nocturne.error;
                        }
                        return root.violet;
                    }
                    visible: !root.showcase && root.context.hasBattery === true
                    width: Math.ceil(batteryIcon.implicitWidth + batteryBolt.implicitWidth + batteryWidest.advanceWidth + batteryRow.spacing * 2) + 8
                    height: 30
                    anchors.verticalCenter: parent.verticalCenter
                    Accessible.name: "Battery " + root.context.batteryPercent + "%"
                    Rectangle {
                        anchors.fill: parent
                        radius: 10
                        color: batteryHover.hovered ? Nocturne.surface2 : "transparent"
                        border.color: root.selectedDrawer === "battery" ? Nocturne.borderActive : "transparent"
                        Behavior on color { ColorAnimation { duration: 160 } }
                    }
                    TextMetrics { id: batteryWidest; text: "100%"; font.family: "Liberation Mono"; font.pixelSize: 11 * root.textScale }
                    Row {
                        id: batteryRow
                        anchors.centerIn: parent
                        spacing: 5
                        Text { id: batteryIcon; anchors.verticalCenter: parent.verticalCenter; text: root.context.batteryGlyph || ""; color: batteryControl.ink; font.family: "Symbols Nerd Font Mono"; font.pixelSize: 14 * root.textScale; Behavior on color { ColorAnimation { duration: 160 } } }
                        Text { id: batteryBolt; anchors.verticalCenter: parent.verticalCenter; visible: root.context.batteryLevel === "plugged"; text: "\uf0e7"; color: batteryControl.ink; font.family: "Symbols Nerd Font Mono"; font.pixelSize: 9 * root.textScale }
                        Text { anchors.verticalCenter: parent.verticalCenter; text: root.context.batteryPercent + "%"; color: batteryControl.ink; font.family: "Liberation Mono"; font.pixelSize: 11 * root.textScale; Behavior on color { ColorAnimation { duration: 160 } } }
                    }
                    HoverHandler { id: batteryHover; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: root.panelRequested("battery", batteryControl) }
                    HoverHint { visible: batteryHover.hovered; text: root.context.batteryHint || "" }
                }
                Rectangle { width: 1.2; height: 18; color: Nocturne.plum; anchors.verticalCenter: parent.verticalCenter }
                Column {
                    id: clockControl
                    width: 118
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: 2
                    spacing: 0
                    TapHandler { enabled: !root.showcase && root.context.agenda !== undefined; onTapped: root.panelRequested("calendar", clockControl) }
                    HoverHandler { enabled: !root.showcase; cursorShape: Qt.PointingHandCursor }
                    Text { anchors.right: parent.right; anchors.rightMargin: 4; text: root.context.time; color: root.gold; font.family: "Liberation Mono"; font.pixelSize: 18 * root.textScale; font.letterSpacing: 1.5 }
                    Label { anchors.right: parent.right; anchors.rightMargin: 4; text: root.context.date; font.pixelSize: 11 * root.textScale; font.letterSpacing: 0.3 }
                }
            }
        }

        AgendaChip {
            enabled: !root.showcase && root.context.agenda !== undefined && root.context.agenda !== null
            opacity: enabled ? 1 : 0
            context: root.context
            textScale: root.textScale
            anchors.right: controlCluster.left
            anchors.rightMargin: 10
            anchors.verticalCenter: controlCluster.verticalCenter
            onActivated: root.panelRequested("calendar", clockControl)
        }
    }

    Item {
        id: chambers
        x: 28
        y: rail.y + rail.height + 37
        width: parent.width - 56
        height: parent.height - y - 62
        visible: root.showcase

        Row {
            spacing: 18
            width: parent.width
            height: parent.height

            LauncherPanel {
                id: exhibitLauncher
                showSessionButtons: true
                showModeControls: true
                width: (parent.width - 36) * 0.38
                height: parent.height
                maximumHeight: parent.height
                context: root.context.launcher
                Component.onCompleted: { if (root.showcase) root.context.launcher.show("apps"); }
            }

            Card {
                width: (parent.width - 36) * 0.34
                height: parent.height
                border.color: root.selectedDrawer === "audio" ? Nocturne.borderActive : Nocturne.borderInactive
                Label { x: 25; y: 25; text: "02  /  THE CURRENT"; color: root.gold }
                ComboBox {
                    id: playerPicker
                    anchors.right: parent.right
                    anchors.rightMargin: 50
                    y: 16
                    width: 164
                    height: 28
                    model: {
                        var choices = ["Auto · playing"];
                        var players = root.context.players || [];
                        for (var i = 0; i < players.length; ++i)
                            choices.push(players[i].identity || "Player " + (i + 1));
                        return choices;
                    }
                    currentIndex: {
                        var players = root.context.players || [];
                        return root.context.preferredPlayer ? players.indexOf(root.context.preferredPlayer) + 1 : 0;
                    }
                    onActivated: function(index) { root.context.selectPlayer(index - 1); }
                    Accessible.name: "Media player"
                    contentItem: Text {
                        leftPadding: 10
                        rightPadding: 24
                        text: playerPicker.displayText
                        color: root.violet
                        font.family: "Liberation Mono"
                        font.pixelSize: 10
                        elide: Text.ElideRight
                        verticalAlignment: Text.AlignVCenter
                    }
                    background: Rectangle {
                        color: Nocturne.surface1
                        radius: 9
                        border.color: playerPicker.activeFocus ? root.gold : Nocturne.borderInactive
                    }
                }
                Text {
                    x: 25
                    y: 68
                    width: parent.width - 50
                    text: root.context.player ? root.context.player.trackTitle || "Untitled" : "No player available"
                    elide: Text.ElideRight
                    color: root.paper
                    font.family: "Noto Serif"
                    font.pixelSize: 25
                }
                Label {
                    x: 26
                    y: 109
                    width: parent.width - 52
                    text: root.context.player ? root.context.player.trackArtist || root.context.player.identity : "WAITING FOR A TRANSMISSION"
                    elide: Text.ElideRight
                    font.pixelSize: 9
                    font.letterSpacing: 0.8
                }
                Row {
                    x: 24
                    y: 147
                    spacing: 11
                    Glyph { text: "\uf048"; hint: "Previous track"; enabled: root.context.player && root.context.player.canGoPrevious; onClicked: root.context.player.previous() }
                    Glyph { text: root.context.player && root.context.player.isPlaying ? "\uf04c" : "\uf04b"; lit: true; hint: "Play or pause"; enabled: root.context.player && root.context.player.canTogglePlaying; onClicked: root.context.player.togglePlaying() }
                    Glyph { text: "\uf051"; hint: "Next track"; enabled: root.context.player && root.context.player.canGoNext; onClicked: root.context.player.next() }
                }
                Canvas {
                    id: wavePattern
                    x: 26
                    y: 208
                    width: parent.width - 52
                    height: 35
                    onWidthChanged: requestPaint()
                    onPaint: {
                        var c = getContext("2d"); c.reset();
                        for (var i = 0; i < 44; i++) {
                            var h = 3 + 22 * Math.pow(Math.sin(i * 0.31), 2) * Math.pow(Math.cos(i * 0.11), 2);
                            c.fillStyle = i < root.context.volume / 100 * 44 ? Nocturne.lavender : Nocturne.surface3;
                            c.fillRect(i * width / 44, (height - h) / 2, 2, h);
                        }
                    }
                    Connections { target: root.context; function onVolumeChanged() { wavePattern.requestPaint(); } }
                }
                Label { x: 26; y: 264; text: "OUTPUT INTENSITY"; font.pixelSize: 8 }
                Row {
                    x: 24
                    y: 284
                    width: parent.width - 48
                    spacing: 10
                    Glyph { text: root.context.muted ? "\ueee8" : "\uf028"; lit: root.context.muted; hint: "Toggle output mute"; onClicked: root.context.toggleMute() }
                    Slider {
                        id: intensity
                        height: 32
                        width: parent.width - 78
                        from: 0
                        to: 100
                        value: root.context.volume
                        onMoved: root.context.setVolume(Math.round(value))
                        background: Rectangle {
                            x: intensity.leftPadding
                            y: intensity.topPadding + intensity.availableHeight / 2 - 2
                            width: intensity.availableWidth
                            height: 3
                            radius: 2
                            color: Nocturne.surface3
                            Rectangle { width: intensity.visualPosition * parent.width; height: 3; radius: 2; color: root.gold }
                        }
                        handle: Rectangle {
                            x: intensity.leftPadding + intensity.visualPosition * (intensity.availableWidth - width)
                            y: intensity.topPadding + intensity.availableHeight / 2 - height / 2
                            width: 9; height: 9; radius: 5; color: root.gold
                        }
                    }
                    Label { width: 28; anchors.verticalCenter: parent.verticalCenter; text: root.context.volume; color: root.gold; font.letterSpacing: 0 }
                }
                Label { x: 26; anchors.bottom: parent.bottom; anchors.bottomMargin: 25; text: "SOUND IS A KIND OF SPELL."; font.pixelSize: 8; font.letterSpacing: 0.8 }
            }

            Card {
                width: (parent.width - 36) * 0.28
                height: parent.height
                border.color: root.selectedDrawer === "vitals" ? Nocturne.borderActive : Nocturne.borderInactive
                Label { x: 25; y: 25; text: "03  /  VITAL SIGNS"; color: root.gold }
                Row {
                    x: 25
                    y: 70
                    spacing: 9
                    Text { text: root.context.cpu; color: root.paper; font.family: "Noto Serif"; font.pixelSize: 46 }
                    Label { text: "%"; color: root.violet; anchors.bottom: parent.bottom; anchors.bottomMargin: 9 }
                }
                Label { x: 27; y: 132; text: "PROCESSOR"; font.pixelSize: 8 }
                Trace { x: 25; y: 157; width: parent.width - 50; height: 64; values: root.context.cpuHistory }
                Rectangle { x: 25; y: 233; width: parent.width - 50; height: 1; color: Nocturne.surface3 }
                Row {
                    x: 25
                    y: 251
                    spacing: 9
                    Text { text: root.context.memory; color: root.paper; font.family: "Noto Serif"; font.pixelSize: 30 }
                    Label { text: "%  MEMORY"; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 8; font.letterSpacing: 0.5 }
                }
                Trace { x: 25; y: 306; width: parent.width - 50; height: 30; values: root.context.memoryHistory; ink: root.gold }
                Label { x: 25; anchors.bottom: parent.bottom; anchors.bottomMargin: 25; text: "STEADY IS A SUPERPOWER."; font.pixelSize: 8; font.letterSpacing: 0.5 }
            }
        }
    }

    Label {
        x: 32
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24
        visible: root.showcase
        text: "◌  FIELD NOTES  /  001"
        color: Nocturne.goldDim
        font.pixelSize: 9
    }
    Label {
        anchors.right: parent.right
        anchors.rightMargin: 32
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24
        visible: root.showcase
        text: root.context.date.toUpperCase() + "  ·  AFTER HOURS"
        font.pixelSize: 9
    }
}
