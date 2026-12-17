import "../theme"
import QtQuick

Item {
    id: holdRoot

    property string text: ""
    property string holdingText: "Hold..."
    property string glyph: ""
    property int glyphSize: 13
    property int textSize: 10
    property int holdDuration: 650
    property real cornerRadius: Appearance.radiusSmall
    property color dangerColor: Theme.red
    property bool darkSurface: false
    property real holdProgress: 0
    property bool isHolding: false
    property bool completedFlash: false

    signal confirmed()

    implicitWidth: 48
    implicitHeight: 24
    width: implicitWidth
    height: implicitHeight
    scale: holdRoot.isHolding ? (0.95 + (0.07 * holdRoot.holdProgress)) : (holdMouse.containsMouse ? 1.04 : 1)

    NumberAnimation {
        id: fillAnim

        target: holdRoot
        property: "holdProgress"
        to: 1
        duration: Math.max(80, Math.round(holdRoot.holdDuration * (1 - holdRoot.holdProgress)))
        easing.type: Easing.Linear
        onFinished: {
            if (holdRoot.isHolding && holdRoot.holdProgress >= 0.999) {
                holdRoot.isHolding = false;
                holdRoot.completedFlash = true;
                holdRoot.confirmed();
                resetDelayTimer.restart();
            }
        }
    }

    NumberAnimation {
        id: drainAnim

        target: holdRoot
        property: "holdProgress"
        to: 0
        duration: 210
        easing.type: Easing.OutCubic
    }

    Timer {
        id: resetDelayTimer

        interval: 180
        repeat: false
        onTriggered: {
            holdRoot.completedFlash = false;
            holdRoot.holdProgress = 0;
        }
    }

    Rectangle {
        id: bgBox

        anchors.fill: parent
        radius: holdRoot.cornerRadius
        clip: true
        color: {
            if (holdRoot.isHolding || holdRoot.completedFlash)
                return Theme.withAlpha(holdRoot.dangerColor, 0.18);

            if (holdMouse.containsMouse)
                return Theme.withAlpha(holdRoot.dangerColor, holdRoot.darkSurface ? 0.25 : 0.16);

            return Qt.rgba(1, 1, 1, holdRoot.darkSurface ? 0.08 : 0.06);
        }
        border.width: 1
        border.color: (holdRoot.isHolding || holdRoot.completedFlash || holdMouse.containsMouse) ? holdRoot.dangerColor : Qt.rgba(1, 1, 1, 0.12)

        // Progressive liquid drain/fill bar
        Rectangle {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: Math.round(parent.width * holdRoot.holdProgress)
            color: Theme.withAlpha(holdRoot.dangerColor, holdRoot.completedFlash ? 0.72 : 0.45)
        }

        Behavior on color {
            ColorAnimation {
                duration: 110
            }

        }

        Behavior on border.color {
            ColorAnimation {
                duration: 110
            }

        }

    }

    Text {
        visible: holdRoot.glyph.length > 0 && holdRoot.text.length === 0
        anchors.centerIn: parent
        text: holdRoot.glyph
        font.family: Icons.effectiveFont(holdRoot.glyph)
        font.pixelSize: holdRoot.glyphSize
        color: (holdRoot.isHolding || holdMouse.containsMouse) ? holdRoot.dangerColor : (holdRoot.darkSurface ? Theme.bright_foreground : Theme.muted)
    }

    Text {
        visible: holdRoot.text.length > 0
        anchors.centerIn: parent
        text: (holdRoot.isHolding && holdRoot.holdingText.length > 0 && holdRoot.holdProgress < 0.95) ? holdRoot.holdingText : holdRoot.text
        font.family: Fonts.uiFont
        font.pixelSize: holdRoot.textSize
        font.bold: true
        color: (holdRoot.isHolding || holdRoot.completedFlash) ? Theme.bright_foreground : (holdMouse.containsMouse ? holdRoot.dangerColor : Theme.muted)
    }

    MouseArea {
        id: holdMouse

        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        onPressed: {
            resetDelayTimer.stop();
            holdRoot.completedFlash = false;
            drainAnim.stop();
            holdRoot.isHolding = true;
            fillAnim.restart();
        }
        onReleased: {
            if (holdRoot.isHolding) {
                holdRoot.isHolding = false;
                fillAnim.stop();
                drainAnim.restart();
            }
        }
        onCanceled: {
            if (holdRoot.isHolding) {
                holdRoot.isHolding = false;
                fillAnim.stop();
                drainAnim.restart();
            }
        }
    }

    Behavior on scale {
        NumberAnimation {
            duration: 120
            easing.type: Easing.OutCubic
        }

    }

}
