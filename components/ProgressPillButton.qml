import "../theme"
import QtQuick

Item {
    id: btnRoot

    property bool busy: false
    property bool activeState: false
    property bool destructiveHover: true
    property bool solidAccent: false
    property string idleText: "Connect"
    property string activeText: "Disconnect"
    property int idleWidth: 54
    property int activeWidth: 68
    property int busyWidth: 74
    property int buttonHeight: 24
    property real cornerRadius: Appearance.radiusSmall
    readonly property bool isHovered: pillMouse.containsMouse
    readonly property color fillBg: {
        if (btnRoot.busy)
            return Qt.rgba(1, 1, 1, 0.08);

        if (btnRoot.solidAccent)
            return pillMouse.containsMouse ? Qt.lighter(Theme.accent, 1.12) : Theme.accent;

        if (btnRoot.activeState && btnRoot.destructiveHover)
            return pillMouse.containsMouse ? Qt.rgba(1, 0.3, 0.3, 0.2) : Qt.rgba(1, 1, 1, 0.06);

        return pillMouse.containsMouse ? Theme.withAlpha(Theme.accent, 0.22) : Qt.rgba(1, 1, 1, 0.06);
    }
    readonly property color strokeColor: {
        if (btnRoot.busy)
            return Theme.withAlpha(Theme.accent, 0.55);

        if (btnRoot.solidAccent)
            return Theme.accent;

        if (btnRoot.activeState && btnRoot.destructiveHover)
            return pillMouse.containsMouse ? Theme.red : Qt.rgba(1, 1, 1, 0.12);

        return pillMouse.containsMouse ? Theme.accent : Qt.rgba(1, 1, 1, 0.12);
    }

    signal clicked()

    implicitWidth: btnRoot.busy ? btnRoot.busyWidth : (btnRoot.activeState ? btnRoot.activeWidth : btnRoot.idleWidth)
    implicitHeight: btnRoot.buttonHeight
    width: implicitWidth
    height: implicitHeight

    Rectangle {
        id: morphRect

        anchors.centerIn: parent
        width: parent.width
        height: btnRoot.busy ? 8 : btnRoot.buttonHeight
        radius: btnRoot.busy ? 4 : btnRoot.cornerRadius
        clip: true
        color: btnRoot.fillBg
        border.color: btnRoot.strokeColor
        border.width: 1

        // Traveling Progress Bar Indicator (only runs while busy & visible)
        Rectangle {
            id: progressRunner

            property real travelPos: -0.35

            visible: btnRoot.busy && morphRect.visible
            y: 1
            height: Math.max(2, parent.height - 2)
            width: Math.max(18, Math.round(parent.width * 0.42))
            x: Math.round((parent.width - width) * travelPos)
            radius: height / 2
            color: Theme.accent
            opacity: btnRoot.busy ? 0.92 : 0

            SequentialAnimation on travelPos {
                running: btnRoot.busy && btnRoot.visible
                loops: Animation.Infinite

                NumberAnimation {
                    from: -0.15
                    to: 1.15
                    duration: 780
                    easing.type: Easing.InOutSine
                }

                NumberAnimation {
                    from: 1.15
                    to: -0.15
                    duration: 780
                    easing.type: Easing.InOutSine
                }

            }

        }

        Text {
            anchors.centerIn: parent
            text: btnRoot.activeState ? btnRoot.activeText : btnRoot.idleText
            font.family: Fonts.uiFont
            font.pixelSize: 10
            font.bold: true
            opacity: btnRoot.busy ? 0 : 1
            color: {
                if (btnRoot.solidAccent)
                    return Theme.bright_foreground;

                if (btnRoot.activeState && btnRoot.destructiveHover)
                    return pillMouse.containsMouse ? Theme.red : Theme.foreground;

                return pillMouse.containsMouse ? Theme.accent : Theme.foreground;
            }

            Behavior on opacity {
                NumberAnimation {
                    duration: 110
                    easing.type: Easing.OutCubic
                }

            }

        }

        Behavior on height {
            NumberAnimation {
                duration: 200
                easing.type: Easing.OutBack
                easing.overshoot: 1.08
            }

        }

        Behavior on radius {
            NumberAnimation {
                duration: 180
                easing.type: Easing.OutCubic
            }

        }

        Behavior on color {
            ColorAnimation {
                duration: 120
            }

        }

        Behavior on border.color {
            ColorAnimation {
                duration: 120
            }

        }

    }

    MouseArea {
        id: pillMouse

        anchors.fill: parent
        enabled: !btnRoot.busy
        hoverEnabled: true
        cursorShape: btnRoot.busy ? Qt.ArrowCursor : Qt.PointingHandCursor
        onClicked: btnRoot.clicked()
    }

    Behavior on width {
        NumberAnimation {
            duration: 180
            easing.type: Easing.OutCubic
        }

    }

}
