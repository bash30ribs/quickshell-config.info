import "../services"
import "../theme"
import QtQuick

// Workspace switcher container on the glass bar
Item {
    id: root

    required property WorkspacesService service
    readonly property bool isVertical: Appearance.barIsVertical
    readonly property int capsuleThickness: Appearance.barButtonHeight - (Appearance.workspacesPaddingVertical * 2)

    implicitHeight: root.isVertical ? (wsRow.implicitHeight + (Appearance.workspacesPaddingHorizontal * 2)) : Appearance.barButtonHeight
    implicitWidth: root.isVertical ? Math.max(Appearance.barButtonHeight, Appearance.barThickness - 10) : (wsRow.implicitWidth + (Appearance.workspacesPaddingHorizontal * 2))
    width: implicitWidth
    height: implicitHeight

    HoverHandler {
        id: wsContainerHover
    }

    WheelHandler {
        onWheel: (event) => {
            if (event.angleDelta.y < 0)
                root.service.next();
            else if (event.angleDelta.y > 0)
                root.service.prev();
        }
    }

    // Frosted Liquid Glass capsule holding workspace indicators on the pitch-black bar
    Rectangle {
        id: wsGlassPill

        anchors.fill: parent
        radius: Appearance.buttonRadius > 0 ? (root.isVertical ? Appearance.radiusSmall : Appearance.buttonRadius) : 8
        antialiasing: true
        color: wsContainerHover.hovered ? Qt.rgba(1, 1, 1, 0.095) : Qt.rgba(1, 1, 1, 0.055)
        border.width: 1
        border.color: wsContainerHover.hovered ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(1, 1, 1, 0.1)

        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: 1
            anchors.leftMargin: 1
            anchors.rightMargin: 1
            height: Math.max(6, Math.round(parent.height * 0.46))
            topLeftRadius: Math.max(1, parent.radius - 1)
            topRightRadius: Math.max(1, parent.radius - 1)
            bottomLeftRadius: 0
            bottomRightRadius: 0
            color: "transparent"

            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: Qt.rgba(1, 1, 1, wsContainerHover.hovered ? 0.11 : 0.065)
                }

                GradientStop {
                    position: 1
                    color: "transparent"
                }

            }

        }

        Behavior on color {
            ColorAnimation {
                duration: Appearance.animDurationFast
            }

        }

        Behavior on border.color {
            ColorAnimation {
                duration: Appearance.animDurationFast
            }

        }

    }

    Grid {
        id: wsRow

        anchors.centerIn: parent
        columns: root.isVertical ? 1 : 24
        columnSpacing: Appearance.workspacesSpacing
        rowSpacing: Appearance.workspacesSpacing
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter

        Repeater {
            model: root.service.workspaceIds

            Rectangle {
                id: wsCapsule

                required property int modelData
                readonly property bool isActive: root.service.activeWorkspaceId === modelData
                readonly property bool isOccupied: !!root.service.occupiedWorkspaces[modelData]
                readonly property string resolvedInactiveIcon: {
                    if (isOccupied && Icons.workspaceOccupied && Icons.workspaceOccupied.length > 0)
                        return Icons.workspaceOccupied;

                    if (!isOccupied && Icons.workspaceEmpty && Icons.workspaceEmpty.length > 0)
                        return Icons.workspaceEmpty;

                    return Icons.workspaceInactive || "";
                }
                readonly property bool hasCustomInactiveIcon: resolvedInactiveIcon.length > 0

                height: root.isVertical ? (isActive ? Math.max(30, Appearance.workspacesActiveCapsuleWidth - 12) : root.capsuleThickness) : root.capsuleThickness
                width: root.isVertical ? root.capsuleThickness : (isActive ? Appearance.workspacesActiveCapsuleWidth : Appearance.workspacesCapsuleWidth)
                radius: Math.min(width, height) / 2
                antialiasing: true
                scale: wsMouse.pressed ? 0.94 : 1
                color: isActive ? Theme.accent : "transparent"
                border.width: 0
                border.color: "transparent"

                // Inactive workspace indicator: circular dot
                Rectangle {
                    id: dot

                    anchors.centerIn: parent
                    width: Appearance.workspacesDotSize
                    height: Appearance.workspacesDotSize
                    radius: width / 2
                    visible: opacity > 0.01 && !wsCapsule.hasCustomInactiveIcon
                    color: Theme.bright_foreground
                    opacity: wsCapsule.isActive ? 0 : (wsMouse.containsMouse ? 0.92 : (wsCapsule.isOccupied ? 0.95 : 0.4))
                    antialiasing: true

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Appearance.animDurationNormal
                            easing.type: Easing.OutCubic
                        }

                    }

                }

                // Inactive workspace indicator: custom glyph
                Text {
                    id: inactiveIcon

                    anchors.centerIn: parent
                    anchors.horizontalCenterOffset: Appearance.workspacesIconOffsetX
                    anchors.verticalCenterOffset: Appearance.workspacesIconOffsetY
                    visible: opacity > 0.01 && wsCapsule.hasCustomInactiveIcon
                    text: wsCapsule.resolvedInactiveIcon
                    font.family: Icons.effectiveFont(text)
                    font.pixelSize: Appearance.workspacesInactiveIconSize
                    color: Theme.bright_foreground
                    opacity: wsCapsule.isActive ? 0 : (wsCapsule.isOccupied ? 0.95 : 0.4)
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignHCenter

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Appearance.animDurationNormal
                            easing.type: Easing.OutCubic
                        }

                    }

                }

                // Active workspace indicator: icon
                Text {
                    id: activeIcon

                    anchors.centerIn: parent
                    anchors.horizontalCenterOffset: Appearance.workspacesIconOffsetX
                    anchors.verticalCenterOffset: Appearance.workspacesIconOffsetY
                    opacity: wsCapsule.isActive ? 1 : 0
                    visible: opacity > 0.01
                    text: Icons.workspaceActive || Icons.workspace
                    font.family: Icons.effectiveFont(text)
                    font.pixelSize: Appearance.workspacesIconSize
                    color: Theme.dark_background
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignHCenter

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Appearance.animDurationNormal
                            easing.type: Easing.OutCubic
                        }

                    }

                }

                MouseArea {
                    id: wsMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.service.switchTo(wsCapsule.modelData)
                }

                Behavior on scale {
                    NumberAnimation {
                        duration: wsMouse.pressed ? 70 : 180
                        easing.type: wsMouse.pressed ? Easing.OutQuad : Easing.OutBack
                        easing.overshoot: wsMouse.pressed ? 1 : 1.25
                    }

                }

                Behavior on width {
                    enabled: !Appearance.barTransitioning

                    NumberAnimation {
                        duration: 230
                        easing.type: Easing.OutBack
                        easing.overshoot: 1.14
                    }

                }

                Behavior on height {
                    enabled: !Appearance.barTransitioning

                    NumberAnimation {
                        duration: 230
                        easing.type: Easing.OutBack
                        easing.overshoot: 1.14
                    }

                }

                Behavior on color {
                    ColorAnimation {
                        duration: Appearance.animDurationNormal
                    }

                }

            }

        }

    }

}
