import "../theme"
import QtQuick

Item {
    id: bubble

    required property bool active
    required property real anchorCenterX
    required property string text
    property color accentColor: Theme.accent
    property real parentWidth: parent ? parent.width : 240
    property real _lastX: 0
    property double _lastMs: 0
    property real tiltAngle: 0

    x: Math.max(-6, Math.min(bubble.parentWidth - width + 6, bubble.anchorCenterX - (width / 2)))
    y: -height - 7
    width: Math.max(36, labelText.implicitWidth + 14)
    height: 22
    z: 60
    opacity: bubble.active ? 1 : 0
    scale: bubble.active ? 1 : 0.72
    visible: opacity > 0.01
    onActiveChanged: {
        if (bubble.active) {
            bubble._lastX = bubble.anchorCenterX;
            bubble._lastMs = Date.now();
            bubble.tiltAngle = 0;
        } else {
            settleTimer.stop();
            bubble.tiltAngle = 0;
        }
    }
    onAnchorCenterXChanged: {
        if (!bubble.active)
            return ;

        var now = Date.now();
        var dt = Math.max(8, now - bubble._lastMs);
        var dx = bubble.anchorCenterX - bubble._lastX;
        bubble._lastX = bubble.anchorCenterX;
        bubble._lastMs = now;
        if (Math.abs(dx) < 0.4)
            return ;

        var vx = dx / dt;
        bubble.tiltAngle = Math.max(-18, Math.min(18, -vx * 8.5));
        settleTimer.restart();
    }

    Timer {
        id: settleTimer

        interval: 60
        repeat: false
        onTriggered: bubble.tiltAngle = 0
    }

    Rectangle {
        anchors.fill: parent
        radius: 7
        color: Qt.rgba(10 / 255, 13 / 255, 20 / 255, 0.94)
        border.width: 1
        border.color: Theme.withAlpha(bubble.accentColor, 0.65)
        antialiasing: true

        Text {
            id: labelText

            anchors.centerIn: parent
            text: bubble.text
            font.family: Fonts.monoFont
            font.pixelSize: 10
            font.weight: Font.Bold
            color: Theme.bright_foreground
        }

    }

    Behavior on tiltAngle {
        NumberAnimation {
            duration: 135
            easing.type: Easing.OutCubic
        }

    }

    Behavior on opacity {
        NumberAnimation {
            duration: bubble.active ? 90 : 140
            easing.type: Easing.OutCubic
        }

    }

    Behavior on scale {
        NumberAnimation {
            duration: bubble.active ? 160 : 120
            easing.type: bubble.active ? Easing.OutBack : Easing.OutCubic
            easing.overshoot: 1.25
        }

    }

    transform: Rotation {
        origin.x: bubble.width / 2
        origin.y: bubble.height + 5
        angle: bubble.tiltAngle
    }

}
