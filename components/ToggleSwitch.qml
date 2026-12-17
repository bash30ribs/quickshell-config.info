import "../theme"
import QtQuick

Item {
    id: root

    property bool checked: false
    property bool interactive: true

    signal toggled()

    implicitWidth: Appearance.toggleTrackWidth
    implicitHeight: Appearance.toggleTrackHeight
    width: implicitWidth
    height: implicitHeight

    // Rectangular Toggle Switch matching Speaker switch
    Rectangle {
        id: track

        width: Appearance.toggleTrackWidth
        height: Appearance.toggleTrackHeight
        radius: Appearance.toggleTrackRadius
        anchors.centerIn: parent
        color: root.checked ? Theme.selection : Theme.dark_background
        border.color: Theme.selection
        border.width: Appearance.toggleBorderWidth

        TapGlide {
            id: thumbGlide

            targetX: root.checked ? (track.width - Appearance.toggleThumbSize - 3) : 3
            targetWidth: Appearance.toggleThumbSize
            fastDuration: 80
            slowDuration: 155
            animationsEnabled: true
        }

        Rectangle {
            id: thumb

            readonly property real baseSize: Appearance.toggleThumbSize
            readonly property real stretchDelta: Math.max(0, thumbGlide.glideWidth - baseSize)

            width: Math.max(baseSize, thumbGlide.glideWidth)
            height: Math.max(baseSize - 2.5, baseSize - (stretchDelta * 0.25))
            radius: Math.min(Appearance.toggleThumbRadius, height / 2)
            anchors.verticalCenter: parent.verticalCenter
            x: thumbGlide.glideX
            color: root.checked ? Theme.accent : Theme.muted

            Behavior on color {
                ColorAnimation {
                    duration: 120
                }

            }

        }

        Behavior on color {
            ColorAnimation {
                duration: 120
            }

        }

    }

    MouseArea {
        id: mouseArea

        anchors.fill: parent
        enabled: root.interactive
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }

}
