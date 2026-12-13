import "../components"
import "../services"
import "../theme"
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts

Item {
    id: root

    required property BatteryService batteryService
    required property PowerService powerService
    property bool showPercentage: Appearance.batteryShowPercentage
    property bool showCycles: Appearance.batteryShowCycles
    property bool showHealth: Appearance.batteryShowHealth
    property int cycleOverride: Appearance.batteryCycleOverride
    property int iconSize: Appearance.batteryIconSize
    readonly property bool isCharging: root.batteryService && (root.batteryService.isCharging || root.batteryService.isPluggedIn)
    readonly property bool isVertical: Appearance.barIsVertical

    function toggle() {
        batPopup.toggle();
        if (batPopup.open)
            root.batteryService.refresh();

    }

    implicitWidth: batButton.implicitWidth
    implicitHeight: batButton.implicitHeight
    width: implicitWidth
    height: implicitHeight

    Rectangle {
        id: batButton

        readonly property bool isHovered: batMouse.containsMouse

        implicitHeight: root.isVertical ? Math.max(28, Appearance.barThickness - 10) : Appearance.barButtonHeight
        implicitWidth: root.isVertical ? Math.max(28, Appearance.barThickness - 10) : Math.max(Appearance.barButtonHeight, contentContainer.implicitWidth + (Appearance.buttonPadding * 2))
        width: implicitWidth
        height: implicitHeight
        radius: Appearance.buttonRadius > 0 ? (root.isVertical ? Appearance.radiusMedium : Appearance.buttonRadius) : 8
        clip: false
        antialiasing: true
        scale: batMouse.pressed ? 0.96 : 1
        color: "transparent"
        border.width: 0
        border.color: "transparent"

        // Hidden white glyph mask sized 1:1 with contentContainer (inside-glyph shine on hover/open only)
        Row {
            id: batMaskRow

            anchors.fill: contentContainer
            visible: false
            spacing: 2
            layer.enabled: !root.isVertical && (batPopup.open || batButton.isHovered)

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: capText.text
                font.family: Fonts.uiFont
                font.pixelSize: Fonts.sizeRegular
                font.weight: Fonts.weightDemiBold
                color: "white"
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: !root.isCharging
                text: "%"
                font.family: Fonts.uiFont
                font.pixelSize: Fonts.sizeRegular
                font.weight: Fonts.weightDemiBold
                color: "white"
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.isCharging
                text: Icons.electricBolt
                font.family: Icons.effectiveFont(text)
                font.pixelSize: Fonts.sizeRegular + 1
                color: "white"
            }

        }

        // Inside-the-glyph hover/open highlight (zero outer glow)
        Item {
            anchors.fill: contentContainer
            opacity: (!root.isVertical && (batPopup.open || batButton.isHovered)) ? 1 : 0
            visible: opacity > 0.01
            layer.enabled: visible

            Rectangle {
                anchors.fill: parent

                gradient: Gradient {
                    orientation: Gradient.Vertical

                    GradientStop {
                        position: 0
                        color: batPopup.open ? Qt.lighter(Theme.accent, 1.42) : Theme.bright_foreground
                    }

                    GradientStop {
                        position: 0.45
                        color: Qt.lighter(Theme.accent, 1.2)
                    }

                    GradientStop {
                        position: 1
                        color: Theme.accent
                    }

                }

            }

            Behavior on opacity {
                NumberAnimation {
                    duration: 140
                    easing.type: Easing.OutCubic
                }

            }

            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: batMaskRow
            }

        }

        // ── Horizontal Layout ──
        Row {
            id: contentContainer

            anchors.centerIn: parent
            visible: !root.isVertical
            opacity: (batPopup.open || batButton.isHovered) ? 0 : 1
            spacing: 2

            // Battery Capacity Number
            Text {
                id: capText

                anchors.verticalCenter: parent.verticalCenter
                text: (root.batteryService ? root.batteryService.capacity : 0)
                font.family: Fonts.uiFont
                font.pixelSize: Fonts.sizeRegular
                font.weight: Fonts.weightDemiBold
                color: {
                    if (root.batteryService && root.batteryService.capacity <= 20)
                        return Theme.red;

                    if (root.batteryService && root.batteryService.capacity <= 40)
                        return Theme.yellow;

                    return Theme.bright_foreground;
                }
            }

            // State 1: When NOT charging -> show "%" symbol next to battery number
            Text {
                id: percentSign

                anchors.verticalCenter: parent.verticalCenter
                visible: !root.isCharging
                text: "%"
                font.family: Fonts.uiFont
                font.pixelSize: Fonts.sizeRegular
                font.weight: Fonts.weightDemiBold
                color: capText.color
            }

            // State 2: When CHARGING -> percentage "%" won't be shown, instead show static electric_bolt
            Text {
                id: boltGlyph

                anchors.verticalCenter: parent.verticalCenter
                visible: root.isCharging
                text: Icons.electricBolt
                font.family: Icons.effectiveFont(text)
                font.pixelSize: Fonts.sizeRegular + 1
                color: Theme.accent
            }

            Behavior on opacity {
                NumberAnimation {
                    duration: 140
                    easing.type: Easing.OutCubic
                }

            }

        }

        // ── Vertical Bar Layout ──
        Item {
            id: contentContainerVertical

            anchors.centerIn: parent
            visible: root.isVertical
            width: 18
            height: 18

            Text {
                anchors.centerIn: parent
                text: root.isCharging ? Icons.electricBolt : (root.batteryService ? root.batteryService.icon : Icons.batteryFull)
                font.family: Icons.effectiveFont(text)
                font.pixelSize: 15
                color: {
                    if (root.isCharging)
                        return Theme.accent;

                    if (root.batteryService && root.batteryService.capacity <= 20)
                        return Theme.red;

                    if (root.batteryService && root.batteryService.capacity <= 40)
                        return Theme.yellow;

                    return Theme.bright_foreground;
                }
            }

        }

        MouseArea {
            id: batMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                root.toggle();
            }
        }

        Behavior on implicitWidth {
            enabled: !Appearance.barTransitioning

            NumberAnimation {
                duration: 220
                easing.type: Easing.OutCubic
            }

        }

        Behavior on scale {
            NumberAnimation {
                duration: batMouse.pressed ? 70 : 160
                easing.type: Easing.OutCubic
            }

        }

    }

    PopupCard {
        id: batPopup

        anchorItem: batButton
        onOpenChanged: {
            if (root.batteryService)
                root.batteryService.menuOpen = batPopup.open;

            if (batPopup.open && root.batteryService)
                root.batteryService.refresh();

        }
        showDefaultHeader: false
        contentWidth: 360
        contentHeight: (root.showCycles && root.showHealth) ? 265 : 240

        Column {
            anchors.fill: parent
            spacing: 12

            // Top Banner: Battery icon + title + status, and percentage
            Item {
                width: parent.width
                height: 38

                Row {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 10

                    Text {
                        text: root.batteryService.icon
                        font.family: Icons.effectiveFont(text)
                        font.pixelSize: 30
                        color: {
                            if (root.batteryService.isCharging || root.batteryService.isPluggedIn)
                                return Theme.accent;

                            if (root.batteryService.capacity <= 20)
                                return Theme.red;

                            if (root.batteryService.capacity <= 40)
                                return Theme.yellow;

                            return Theme.bright_foreground;
                        }
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2

                        Text {
                            text: "Battery"
                            font.family: Fonts.uiFont
                            font.pixelSize: Fonts.sizeLarge
                            font.bold: true
                            color: Theme.bright_foreground
                        }

                        Text {
                            text: root.batteryService.statusDisplay
                            font.family: Fonts.uiFont
                            font.pixelSize: 10
                            font.bold: true
                            color: (root.batteryService.isCharging || root.batteryService.isPluggedIn) ? Theme.accent : Theme.withAlpha(Theme.foreground, 0.75)
                        }

                    }

                }

                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.batteryService.capacity + "%"
                    font.family: Fonts.uiFont
                    font.pixelSize: 28
                    font.weight: Font.Bold
                    color: Theme.bright_foreground
                }

            }

            // Wide Battery Progress Bar (Capsule)
            Rectangle {
                width: parent.width
                height: 8
                radius: Appearance.radiusSmall
                color: Qt.rgba(0, 0, 0, 0.35)
                border.color: Qt.rgba(1, 1, 1, 0.1)
                border.width: 1

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.margins: 1
                    width: Math.max(8, Math.min(parent.width - 2, (parent.width - 2) * (root.batteryService.capacity / 100)))
                    radius: 3
                    color: {
                        if (root.batteryService.capacity <= 20)
                            return Theme.red;

                        if (root.batteryService.capacity <= 40)
                            return Theme.yellow;

                        if (root.batteryService.isCharging || root.batteryService.isPluggedIn)
                            return Theme.accent;

                        return Theme.bright_foreground;
                    }
                }

            }

            // Stats Inset Well Container
            Rectangle {
                width: parent.width
                height: statsGrid.implicitHeight + 16
                radius: 10
                color: Qt.rgba(0, 0, 0, 0.22)
                border.color: Qt.rgba(255, 255, 255, 0.08)
                border.width: 1

                Row {
                    id: statsGrid

                    readonly property real colWidth: (width - spacing) / 2

                    anchors.centerIn: parent
                    width: parent.width - 20
                    spacing: 16

                    // Left Column
                    Column {
                        width: parent.colWidth
                        spacing: 6

                        // Battery size
                        Item {
                            width: parent.width
                            height: 18

                            Text {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Battery size"
                                font.family: Fonts.uiFont
                                font.pixelSize: Fonts.sizeSmall
                                color: Theme.withAlpha(Theme.foreground, 0.72)
                            }

                            Text {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.batteryService.batterySize
                                font.family: Fonts.uiFont
                                font.pixelSize: Fonts.sizeSmall
                                font.weight: Font.DemiBold
                                color: Theme.bright_foreground
                            }

                        }

                        // Battery health (if enabled)
                        Item {
                            visible: root.showHealth
                            width: parent.width
                            height: visible ? 18 : 0

                            Text {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Battery health"
                                font.family: Fonts.uiFont
                                font.pixelSize: Fonts.sizeSmall
                                color: Theme.withAlpha(Theme.foreground, 0.72)
                            }

                            Text {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.batteryService.batteryHealth
                                font.family: Fonts.uiFont
                                font.pixelSize: Fonts.sizeSmall
                                font.weight: Font.DemiBold
                                color: Theme.bright_foreground
                            }

                        }

                        // Charge cycles (if enabled)
                        Item {
                            visible: root.showCycles
                            width: parent.width
                            height: visible ? 18 : 0

                            Text {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Charge cycles"
                                font.family: Fonts.uiFont
                                font.pixelSize: Fonts.sizeSmall
                                color: Theme.withAlpha(Theme.foreground, 0.72)
                            }

                            Text {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: (root.cycleOverride > 0) ? String(root.cycleOverride) : root.batteryService.cycleCount
                                font.family: Fonts.uiFont
                                font.pixelSize: Fonts.sizeSmall
                                font.weight: Font.DemiBold
                                color: Theme.bright_foreground
                            }

                        }

                    }

                    // Right Column
                    Column {
                        width: parent.colWidth
                        spacing: 6

                        // Time to full (or Time to empty)
                        Item {
                            width: parent.width
                            height: 18

                            Text {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.batteryService.timeLabel
                                font.family: Fonts.uiFont
                                font.pixelSize: Fonts.sizeSmall
                                color: Theme.withAlpha(Theme.foreground, 0.72)
                            }

                            Text {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: (root.batteryService.timeToFull === "-" || !root.batteryService.timeToFull) ? "Idle" : root.batteryService.timeToFull
                                font.family: Fonts.uiFont
                                font.pixelSize: Fonts.sizeSmall
                                font.weight: Font.DemiBold
                                color: Theme.bright_foreground
                            }

                        }

                        // Power source
                        Item {
                            visible: root.showCycles && root.showHealth
                            width: parent.width
                            height: visible ? 18 : 0

                            Text {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Power source"
                                font.family: Fonts.uiFont
                                font.pixelSize: Fonts.sizeSmall
                                color: Theme.withAlpha(Theme.foreground, 0.72)
                            }

                            Text {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.batteryService.powerSource
                                font.family: Fonts.uiFont
                                font.pixelSize: Fonts.sizeSmall
                                font.weight: Font.DemiBold
                                color: Theme.bright_foreground
                            }

                        }

                        // Charging rate
                        Item {
                            width: parent.width
                            height: 18

                            Text {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: (root.showCycles && root.showHealth) ? root.batteryService.rateLabel : (root.batteryService.rateLabel || "Charging")
                                font.family: Fonts.uiFont
                                font.pixelSize: Fonts.sizeSmall
                                color: Theme.withAlpha(Theme.foreground, 0.72)
                            }

                            Text {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: (root.batteryService.chargingRate === "-" || !root.batteryService.chargingRate) ? "Idle" : root.batteryService.chargingRate
                                font.family: Fonts.uiFont
                                font.pixelSize: Fonts.sizeSmall
                                font.weight: Font.DemiBold
                                color: Theme.bright_foreground
                            }

                        }

                    }

                }

            }

            // Power Profile Section Header
            Text {
                text: "POWER PROFILE"
                font.family: Fonts.uiFont
                font.pixelSize: 10
                font.bold: true
                font.letterSpacing: 1
                color: Theme.withAlpha(Theme.foreground, 0.65)
            }

            // Power Profiles Row (Power-saver, Balanced, Performance)
            Row {
                readonly property var profiles: [{
                    "id": "power-saver",
                    "label": "Power-saver",
                    "icon": "󰌪"
                }, {
                    "id": "balanced",
                    "label": "Balanced",
                    "icon": "󰾆"
                }, {
                    "id": "performance",
                    "label": "Performance",
                    "icon": "󰓅"
                }]

                width: parent.width
                spacing: 8

                Repeater {
                    model: parent.profiles

                    Rectangle {
                        id: profBtn

                        required property var modelData
                        readonly property bool isActive: root.powerService.activeProfile === modelData.id

                        width: (parent.width - 16) / 3
                        height: 38
                        radius: Appearance.radiusSmall
                        color: {
                            if (isActive)
                                return Theme.withAlpha(Theme.accent, 0.25);

                            if (profMouse.containsMouse)
                                return Qt.rgba(255, 255, 255, 0.1);

                            return Qt.rgba(0, 0, 0, 0.22);
                        }
                        border.color: isActive ? Theme.accent : Qt.rgba(255, 255, 255, 0.08)
                        border.width: 1

                        Row {
                            anchors.centerIn: parent
                            spacing: 6

                            Text {
                                text: profBtn.modelData.icon
                                font.family: Icons.effectiveFont(profBtn.modelData.icon)
                                font.pixelSize: Fonts.sizeRegular
                                color: profBtn.isActive ? Theme.accent : Theme.withAlpha(Theme.foreground, 0.7)
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Text {
                                text: profBtn.modelData.label
                                font.family: Fonts.uiFont
                                font.pixelSize: 11
                                font.bold: profBtn.isActive
                                color: profBtn.isActive ? Theme.accent : Theme.bright_foreground
                                anchors.verticalCenter: parent.verticalCenter
                            }

                        }

                        MouseArea {
                            id: profMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.powerService.setProfile(profBtn.modelData.id)
                        }

                    }

                }

            }

        }

    }

}
