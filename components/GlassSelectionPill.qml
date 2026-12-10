import "../theme"
import QtQuick
import Quickshell

Rectangle {
    // ─────────────────────────────────────────────────────────────────────────
    // Mornye Selection Pill Specification (mornye_selection_pill.dart)
    // Fluid Animated Selection Background Indicator
    // ─────────────────────────────────────────────────────────────────────────

    id: root

    property int targetX: 0
    property int targetWidth: 0
    property color pillColor: Qt.tint(Qt.rgba(1, 1, 1, Appearance.hyprglassEnabled ? 0.1 : 0.14), Theme.withAlpha(Theme.accent, 0.14))
    property color rimColor: Qt.tint(Qt.rgba(1, 1, 1, 0.34), Theme.withAlpha(Theme.accent, 0.38))
    property int pillRadius: height / 2

    x: targetX
    width: targetWidth
    radius: pillRadius
    color: pillColor
    border.color: rimColor
    border.width: 1
    clip: true
    antialiasing: true

    // Top diffuse specular arc
    Rectangle {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 1
        height: Math.max(4, parent.height * 0.45)
        radius: Math.max(0, parent.radius - 1)
        antialiasing: true

        gradient: Gradient {
            GradientStop {
                position: 0
                color: Qt.rgba(1, 1, 1, 0.22)
            }

            GradientStop {
                position: 0.45
                color: Qt.rgba(1, 1, 1, 0.05)
            }

            GradientStop {
                position: 1
                color: "transparent"
            }

        }

    }

    // Bottom internal caustic bounce rim
    Rectangle {
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 1
        height: Math.max(3, parent.height * 0.25)
        radius: Math.max(0, parent.radius - 1)
        antialiasing: true

        gradient: Gradient {
            GradientStop {
                position: 0
                color: "transparent"
            }

            GradientStop {
                position: 1
                color: Qt.rgba(1, 1, 1, 0.12)
            }

        }

    }

    // Smooth Spring Animation on Position & Width Transitions
    Behavior on x {
        NumberAnimation {
            duration: 220
            easing.type: Easing.OutBack
            easing.overshoot: 1.15
        }

    }

    Behavior on width {
        NumberAnimation {
            duration: 200
            easing.type: Easing.OutCubic
        }

    }

}
