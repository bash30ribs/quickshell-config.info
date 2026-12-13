import "../theme"
import QtQuick
import QtQuick.Effects
import Quickshell

Rectangle {
    id: root

    readonly property var window: QsWindow.window
    property string icon: ""
    property string text: ""
    property bool active: false
    property bool accentActive: false
    property color customColor: "transparent"
    property int customPadding: Appearance.buttonPadding
    property int iconSize: Icons.sizeNormal
    property int textSize: Fonts.sizeRegular
    property bool vertical: Appearance.barIsVertical
    readonly property bool isHovered: mouseArea.containsMouse
    readonly property int buttonSize: root.vertical ? Math.max(28, Appearance.barThickness - 10) : Math.max(Appearance.barButtonHeight, Appearance.barThickness - 10)

    signal clicked()

    implicitWidth: root.vertical ? root.buttonSize : Math.max(Appearance.barButtonHeight, contentGrid.implicitWidth + (customPadding * 2))
    implicitHeight: root.vertical ? root.buttonSize : Appearance.barButtonHeight
    width: implicitWidth
    height: implicitHeight
    radius: Appearance.buttonRadius > 0 ? (root.vertical ? Appearance.radiusSmall : Appearance.buttonRadius) : 8
    clip: false
    antialiasing: true
    // Borderless bar item: zero background/border highlight box on hover or active
    scale: mouseArea.pressed ? 0.96 : 1
    color: "transparent"
    border.width: 0
    border.color: "transparent"

    // Pure glyph-only luminous aura behind icon & text when active/hovered
    Grid {
        id: glowGrid

        anchors.centerIn: parent
        columns: contentGrid.columns
        columnSpacing: contentGrid.columnSpacing
        rowSpacing: contentGrid.rowSpacing
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter
        z: -1
        opacity: (root.isHovered || root.active) ? (root.active ? 0.88 : 0.65) : (root.accentActive ? 0.36 : 0)
        visible: opacity > 0.01
        layer.enabled: opacity > 0.01

        Text {
            visible: root.icon.length > 0
            text: root.icon
            font.family: Icons.effectiveFont(root.icon)
            font.pixelSize: root.iconSize
            color: Theme.accent
        }

        Text {
            visible: !root.vertical && root.text.length > 0
            text: root.text
            font.family: Fonts.uiFont
            font.pixelSize: root.textSize
            font.weight: Font.Medium
            font.letterSpacing: 0.15
            horizontalAlignment: Text.AlignHCenter
            color: Theme.accent
        }

        Behavior on opacity {
            NumberAnimation {
                duration: 260
                easing.type: Easing.OutCubic
            }

        }

        layer.effect: MultiEffect {
            blurEnabled: true
            blur: 0.65
            blurMax: 12
        }

    }

    Grid {
        id: contentGrid

        anchors.centerIn: parent
        columns: root.vertical ? 1 : 2
        columnSpacing: Appearance.spacingMedium - 2 // 6px
        rowSpacing: 0
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter

        Text {
            visible: root.icon.length > 0
            text: root.icon
            font.family: Icons.effectiveFont(root.icon)
            font.pixelSize: root.iconSize
            color: {
                if (root.accentActive || root.active)
                    return Theme.accent;

                if (root.customColor.a > 0)
                    return root.customColor;

                return Theme.bright_foreground;
            }

            Behavior on color {
                ColorAnimation {
                    duration: Appearance.animDurationNormal
                }

            }

        }

        Text {
            visible: !root.vertical && root.text.length > 0
            text: root.text
            font.family: Fonts.uiFont
            font.pixelSize: root.textSize
            font.weight: Font.Medium
            font.letterSpacing: 0.15
            horizontalAlignment: Text.AlignHCenter
            color: (root.active || root.accentActive || root.isHovered) ? Theme.bright_foreground : ((root.customColor.a > 0) ? root.customColor : Theme.foreground)

            Behavior on color {
                ColorAnimation {
                    duration: Appearance.animDurationNormal
                }

            }

        }

    }

    MouseArea {
        id: mouseArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    Behavior on scale {
        NumberAnimation {
            duration: mouseArea.pressed ? 70 : 160
            easing.type: Easing.OutCubic
        }

    }

}
