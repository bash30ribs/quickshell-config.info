import "../theme"
import QtQuick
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
    property int fixedWidth: 0
    property bool showDot: false
    property color dotColor: Theme.yellow
    property int iconSize: Icons.sizeNormal
    property int textSize: Fonts.sizeRegular
    property bool vertical: Appearance.barIsVertical
    readonly property bool isHovered: mouseArea.containsMouse
    readonly property int buttonSize: root.vertical ? Math.max(28, Appearance.barThickness - 10) : Math.max(Appearance.barButtonHeight, Appearance.barThickness - 10)

    signal clicked()

    implicitWidth: root.vertical ? root.buttonSize : (root.fixedWidth > 0 ? root.fixedWidth : Math.max(Appearance.barButtonHeight, contentGrid.implicitWidth + (customPadding * 2)))
    implicitHeight: root.vertical ? root.buttonSize : Appearance.barButtonHeight
    width: implicitWidth
    height: implicitHeight
    radius: Appearance.buttonRadius > 0 ? (root.vertical ? Appearance.radiusSmall : Appearance.buttonRadius) : 8
    clip: false
    antialiasing: true
    scale: mouseArea.pressed ? 0.95 : 1
    color: "transparent"
    border.width: 0
    border.color: "transparent"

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
                if (root.active || root.isHovered)
                    return "#ffffff";

                if (root.customColor.a > 0)
                    return root.customColor;

                return Qt.rgba(1, 1, 1, root.accentActive ? 0.92 : 0.62);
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
            color: (root.active || root.isHovered) ? "#ffffff" : ((root.customColor.a > 0) ? root.customColor : Qt.rgba(1, 1, 1, root.accentActive ? 0.95 : 0.88))
            font.features: ({
                "tnum": 1
            })

            Behavior on color {
                ColorAnimation {
                    duration: Appearance.animDurationNormal
                }

            }

        }

    }

    Rectangle {
        visible: root.showDot
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 4
        anchors.rightMargin: 4
        width: 4
        height: 4
        radius: 2
        color: root.dotColor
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
