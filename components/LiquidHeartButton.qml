import "../theme"
import QtQuick

Item {
    id: heartRoot

    property bool active: false
    property int buttonSize: 26
    property int heartSize: 14
    property bool darkSurface: false
    property color activeColor: Theme.red
    property var resumeService: null
    property string resumeId: ""
    property real fillLevel: heartRoot.active ? 1 : 0
    property real sloshPhase: 0
    property real sloshAmp: 0
    property bool _initialized: false

    signal clicked()

    width: heartRoot.buttonSize
    height: heartRoot.buttonSize
    implicitWidth: heartRoot.buttonSize
    implicitHeight: heartRoot.buttonSize
    scale: heartMouse.pressed ? 0.88 : (heartMouse.containsMouse ? 1.08 : 1)
    onActiveChanged: {
        if (!heartRoot._initialized)
            return ;

        if (heartRoot.active) {
            fillUpAnim.restart();
            sloshAnim.restart();
            popAnim.restart();
        } else {
            fillUpAnim.stop();
            sloshAnim.stop();
            drainDownAnim.restart();
        }
    }
    onFillLevelChanged: heartCanvas.requestPaint()
    onSloshPhaseChanged: heartCanvas.requestPaint()
    onSloshAmpChanged: heartCanvas.requestPaint()
    onActiveColorChanged: heartCanvas.requestPaint()
    Component.onCompleted: {
        if (heartRoot.active && heartRoot.resumeService && heartRoot.resumeId !== "" && heartRoot.resumeService.recentPinId === heartRoot.resumeId && (Date.now() - heartRoot.resumeService.recentPinAt) < 900) {
            heartRoot.resumeService.recentPinId = "";
            heartRoot.fillLevel = 0;
            heartRoot._initialized = true;
            fillUpAnim.restart();
            sloshAnim.restart();
            popAnim.restart();
        } else {
            heartRoot.fillLevel = heartRoot.active ? 1 : 0;
            heartRoot._initialized = true;
        }
        heartCanvas.requestPaint();
    }

    NumberAnimation {
        id: fillUpAnim

        target: heartRoot
        property: "fillLevel"
        to: 1
        duration: 420
        easing.type: Easing.OutCubic
    }

    NumberAnimation {
        id: drainDownAnim

        target: heartRoot
        property: "fillLevel"
        to: 0
        duration: 210
        easing.type: Easing.OutCubic
    }

    ParallelAnimation {
        id: sloshAnim

        NumberAnimation {
            target: heartRoot
            property: "sloshPhase"
            from: 0
            to: Math.PI * 5
            duration: 740
            easing.type: Easing.Linear
        }

        SequentialAnimation {
            NumberAnimation {
                target: heartRoot
                property: "sloshAmp"
                from: 0.4
                to: 2.8
                duration: 180
                easing.type: Easing.OutQuad
            }

            NumberAnimation {
                target: heartRoot
                property: "sloshAmp"
                to: 0
                duration: 560
                easing.type: Easing.OutCubic
            }

        }

    }

    SequentialAnimation {
        id: popAnim

        NumberAnimation {
            target: heartCanvas
            property: "scale"
            to: 1.22
            duration: 140
            easing.type: Easing.OutQuad
        }

        NumberAnimation {
            target: heartCanvas
            property: "scale"
            to: 1
            duration: 240
            easing.type: Easing.OutBack
            easing.overshoot: 1.4
        }

    }

    Rectangle {
        anchors.fill: parent
        radius: heartRoot.buttonSize / 2
        color: {
            if (heartRoot.active)
                return Theme.withAlpha(heartRoot.activeColor, heartRoot.darkSurface ? 0.24 : 0.14);

            if (heartMouse.containsMouse)
                return Theme.withAlpha(Theme.bright_foreground, heartRoot.darkSurface ? 0.14 : 0.08);

            return "transparent";
        }

        Behavior on color {
            ColorAnimation {
                duration: 120
            }

        }

    }

    Canvas {
        id: heartCanvas

        readonly property bool isHovered: heartMouse.containsMouse

        function traceHeart(c, w, h) {
            var cx = w * 0.5;
            var topY = h * 0.28;
            var botY = h * 0.86;
            var spanX = w * 0.44;
            c.beginPath();
            c.moveTo(cx, topY + h * 0.06);
            c.bezierCurveTo(cx - spanX * 0.18, topY - h * 0.16, cx - spanX, topY - h * 0.02, cx - spanX, topY + h * 0.2);
            c.bezierCurveTo(cx - spanX, topY + h * 0.42, cx - spanX * 0.28, botY - h * 0.14, cx, botY);
            c.bezierCurveTo(cx + spanX * 0.28, botY - h * 0.14, cx + spanX, topY + h * 0.42, cx + spanX, topY + h * 0.2);
            c.bezierCurveTo(cx + spanX, topY - h * 0.02, cx + spanX * 0.18, topY - h * 0.16, cx, topY + h * 0.06);
            c.closePath();
        }

        anchors.centerIn: parent
        width: heartRoot.heartSize + 4
        height: heartRoot.heartSize + 4
        antialiasing: true
        onIsHoveredChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            var w = width;
            var h = height;
            ctx.clearRect(0, 0, w, h);
            // Glass cavity background
            ctx.save();
            traceHeart(ctx, w, h);
            ctx.fillStyle = "rgba(255, 255, 255, 0.06)";
            ctx.fill();
            ctx.clip();
            // Liquid fill with wave surface sloshing inside glass heart
            if (heartRoot.fillLevel > 0.005) {
                var topBound = h * 0.14;
                var botBound = h * 0.88;
                var baseLevel = botBound - ((botBound - topBound) * Math.max(0, Math.min(1, heartRoot.fillLevel)));
                var amp = heartRoot.sloshAmp * (1 - Math.max(0, (heartRoot.fillLevel - 0.98) * 0.4));
                var phase = heartRoot.sloshPhase;
                var c = heartRoot.activeColor;
                ctx.beginPath();
                ctx.moveTo(0, h);
                ctx.lineTo(0, baseLevel + Math.sin(phase) * amp);
                var steps = 10;
                for (var i = 1; i <= steps; i++) {
                    var px = (w * i) / steps;
                    var wave = Math.sin(phase + (i * 0.55)) * amp;
                    ctx.lineTo(px, baseLevel + wave);
                }
                ctx.lineTo(w, h);
                ctx.closePath();
                var grad = ctx.createLinearGradient(0, topBound, 0, botBound);
                grad.addColorStop(0, Qt.rgba(Math.min(1, c.r + 0.18), Math.min(1, c.g + 0.18), Math.min(1, c.b + 0.18), 0.95).toString());
                grad.addColorStop(1, Qt.rgba(c.r, c.g, c.b, 0.92).toString());
                ctx.fillStyle = grad;
                ctx.fill();
                // Bright meniscus specular crest on top of sloshing liquid
                if (heartRoot.fillLevel < 0.96 || heartRoot.sloshAmp > 0.08) {
                    ctx.beginPath();
                    ctx.moveTo(0, baseLevel + Math.sin(phase) * amp);
                    for (var j = 1; j <= steps; j++) {
                        var sx = (w * j) / steps;
                        var sw = Math.sin(phase + (j * 0.55)) * amp;
                        ctx.lineTo(sx, baseLevel + sw);
                    }
                    ctx.strokeStyle = "rgba(255, 255, 255, 0.55)";
                    ctx.lineWidth = 1;
                    ctx.stroke();
                }
            }
            ctx.restore();
            // Outer crystal glass outline
            traceHeart(ctx, w, h);
            ctx.lineWidth = 1.3;
            if (heartRoot.active)
                ctx.strokeStyle = heartRoot.activeColor.toString();
            else if (isHovered)
                ctx.strokeStyle = "rgba(255, 255, 255, 0.92)";
            else
                ctx.strokeStyle = heartRoot.darkSurface ? "rgba(255, 255, 255, 0.72)" : "rgba(180, 190, 210, 0.65)";
            ctx.stroke();
        }
    }

    MouseArea {
        id: heartMouse

        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        onClicked: heartRoot.clicked()
    }

    Behavior on scale {
        NumberAnimation {
            duration: heartMouse.pressed ? 70 : 170
            easing.type: heartMouse.pressed ? Easing.OutQuad : Easing.OutBack
            easing.overshoot: heartMouse.pressed ? 1 : 1.35
        }

    }

}
