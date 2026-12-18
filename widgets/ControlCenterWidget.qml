import "../components"
import "../services"
import "../theme"
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    required property HardwareService hardwareService
    required property PowerService powerService
    property int iconSize: Appearance.barIconSize
    property bool dndEnabled: false
    readonly property string profile: root.hardwareService.powerProfile
    readonly property bool isPerf: root.profile === "performance"
    readonly property bool isSaver: root.profile === "power-saver"
    readonly property bool isBalanced: root.profile === "balanced"
    readonly property color profileColor: {
        if (root.isPerf)
            return Theme.red;

        if (root.isSaver)
            return Theme.green;

        return Theme.cyan;
    }
    readonly property string profileIcon: {
        if (root.isPerf)
            return Icons.useMaterialSymbols ? "bolt" : "󰓅";

        if (root.isSaver)
            return Icons.useMaterialSymbols ? "eco" : "󰌪";

        return Icons.useMaterialSymbols ? "speed" : "󰓅";
    }
    readonly property string profileLabelText: {
        if (root.isPerf)
            return "TURBO";

        if (root.isSaver)
            return "SAVER";

        return "BALANCED";
    }

    function toggle() {
        usagePopup.toggle();
        if (usagePopup.open) {
            root.hardwareService.refresh();
            root.powerService.refresh();
            dndSettingsFile.reload();
        }
    }

    function cycleProfile() {
        root.hardwareService.cyclePowerProfile();
        showProfileToast();
    }

    function toggleTurbo() {
        if (root.isPerf)
            root.hardwareService.setPowerProfile("balanced");
        else
            root.hardwareService.setPowerProfile("performance");
        showProfileToast();
    }

    function showProfileToast() {
        var icon = root.isPerf ? "⚡" : (root.isSaver ? "🌱" : "⚖️");
        var name = root.isPerf ? "Turbo Performance" : (root.isSaver ? "Power Saver" : "Balanced Profile");
        Quickshell.execDetached(["qs", "ipc", "call", "osd", "trigger", icon, name]);
    }

    implicitWidth: usageButton.implicitWidth
    implicitHeight: usageButton.implicitHeight
    width: implicitWidth
    height: implicitHeight

    FileView {
        id: dndSettingsFile

        path: Quickshell.env("HOME") + "/.local/state/quickshell/notifications.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                var d = JSON.parse(text() || "{}");
                if (typeof d.dnd === "boolean")
                    root.dndEnabled = d.dnd;

            } catch (e) {
            }
        }
    }

    // ── Bar Button with Quick Controls ─────────────────────────────────────────
    BarButton {
        id: usageButton

        icon: Icons.useMaterialSymbols ? "speed" : "󰓅"
        iconSize: root.iconSize
        customPadding: 2
        fixedWidth: Math.max(Appearance.barButtonHeight, Fonts.scale(46))
        showDot: !!(root.powerService && root.powerService.keepAwake)
        dotColor: Qt.rgba(1, 1, 1, 0.9)
        text: Appearance.barIsVertical ? "" : ((root.hardwareService ? root.hardwareService.cpuUsage : 0) + "%")
        active: usagePopup.open
        accentActive: root.isPerf
        customColor: Qt.rgba(1, 1, 1, 0.88)
        onClicked: root.toggle()

        // Right click: instant Turbo toggle
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggleTurbo()
        }

        // Scroll wheel: instant cycle profile
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: function(event) {
                if (event.angleDelta.y !== 0)
                    root.cycleProfile();

            }
        }

    }

    // ── Apple visionOS Mornye Liquid Glass Card ──────────────────────────────
    PopupCard {
        id: usagePopup

        anchorItem: usageButton
        showDefaultHeader: false
        contentWidth: 272
        contentHeight: mainCol.implicitHeight + (Appearance.popupPadding * 2)
        onOpenChanged: {
            if (root.hardwareService)
                root.hardwareService.menuOpen = usagePopup.open;

            if (usagePopup.open) {
                root.hardwareService.refresh();
                root.powerService.refresh();
                dndSettingsFile.reload();
            }
        }

        Column {
            id: mainCol

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: 12

            // 1. Minimal Header: System + Uptime & Subtle Mode Label
            Item {
                width: parent.width
                height: 28

                Column {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1

                    Text {
                        text: "System"
                        font.family: Fonts.uiFont
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        color: Theme.bright_foreground
                    }

                    Text {
                        text: {
                            if (!root.powerService.uptime)
                                return "Performance & Controls";

                            var u = root.powerService.uptime.replace(/^up\s*/i, "").replace(/,\s*/g, " ").replace(/hours?/i, "h").replace(/minutes?/i, "m").replace(/seconds?/i, "s").replace(/days?/i, "d");
                            return "Up " + u.trim();
                        }
                        font.family: Fonts.uiFont
                        font.pixelSize: 10
                        color: Theme.glassSubtext
                    }

                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 5

                    Rectangle {
                        width: 5
                        height: 5
                        radius: 2.5
                        color: Qt.rgba(1, 1, 1, 0.85)
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: root.profileLabelText
                        font.family: Fonts.uiFont
                        font.pixelSize: 9
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.8
                        color: Theme.glassSubtext
                        anchors.verticalCenter: parent.verticalCenter
                    }

                }

            }

            // 2. Borderless Segmented Power Profile Switcher
            Rectangle {
                id: governorTrack

                readonly property real itemWidth: (width - 4) / 3
                readonly property int activeIndex: root.isSaver ? 0 : (root.isPerf ? 2 : 1)

                width: parent.width
                height: 32
                radius: 10
                color: Qt.rgba(1, 1, 1, 0.06)
                border.width: 0
                antialiasing: true

                TapGlide {
                    id: governorGlide

                    targetX: 2 + governorTrack.activeIndex * governorTrack.itemWidth
                    targetWidth: governorTrack.itemWidth
                    animationsEnabled: usagePopup.open
                }

                Rectangle {
                    id: sliderPill

                    x: governorGlide.glideX
                    y: 2
                    width: governorGlide.glideWidth
                    height: governorTrack.height - 4
                    radius: 8
                    color: Qt.rgba(1, 1, 1, 0.16)
                    border.width: 0
                    antialiasing: true
                }

                Row {
                    anchors.fill: parent
                    anchors.margins: 2

                    Item {
                        width: governorTrack.itemWidth
                        height: parent.height

                        Row {
                            anchors.centerIn: parent
                            spacing: 4

                            Text {
                                text: Icons.useMaterialSymbols ? "eco" : "󰌪"
                                font.family: Icons.effectiveFont(text)
                                font.pixelSize: 11
                                color: root.isSaver ? "#ffffff" : Qt.rgba(1, 1, 1, 0.52)
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Text {
                                text: "Saver"
                                font.family: Fonts.uiFont
                                font.pixelSize: 10
                                font.weight: root.isSaver ? Font.DemiBold : Font.Medium
                                color: root.isSaver ? "#ffffff" : (saverHover.hovered ? Qt.rgba(1, 1, 1, 0.9) : Qt.rgba(1, 1, 1, 0.58))
                                anchors.verticalCenter: parent.verticalCenter
                            }

                        }

                        HoverHandler {
                            id: saverHover
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.hardwareService.setPowerProfile("power-saver");
                                root.showProfileToast();
                            }
                        }

                    }

                    Item {
                        width: governorTrack.itemWidth
                        height: parent.height

                        Row {
                            anchors.centerIn: parent
                            spacing: 4

                            Text {
                                text: Icons.useMaterialSymbols ? "balance" : "󰈐"
                                font.family: Icons.effectiveFont(text)
                                font.pixelSize: 11
                                color: root.isBalanced ? "#ffffff" : Qt.rgba(1, 1, 1, 0.52)
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Text {
                                text: "Balanced"
                                font.family: Fonts.uiFont
                                font.pixelSize: 10
                                font.weight: root.isBalanced ? Font.DemiBold : Font.Medium
                                color: root.isBalanced ? "#ffffff" : (balHover.hovered ? Qt.rgba(1, 1, 1, 0.9) : Qt.rgba(1, 1, 1, 0.58))
                                anchors.verticalCenter: parent.verticalCenter
                            }

                        }

                        HoverHandler {
                            id: balHover
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.hardwareService.setPowerProfile("balanced");
                                root.showProfileToast();
                            }
                        }

                    }

                    Item {
                        width: governorTrack.itemWidth
                        height: parent.height

                        Row {
                            anchors.centerIn: parent
                            spacing: 4

                            Text {
                                text: Icons.useMaterialSymbols ? "bolt" : "󰓅"
                                font.family: Icons.effectiveFont(text)
                                font.pixelSize: 11
                                color: root.isPerf ? "#ffffff" : Qt.rgba(1, 1, 1, 0.52)
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Text {
                                text: "Turbo"
                                font.family: Fonts.uiFont
                                font.pixelSize: 10
                                font.weight: root.isPerf ? Font.DemiBold : Font.Medium
                                color: root.isPerf ? "#ffffff" : (perfHover.hovered ? Qt.rgba(1, 1, 1, 0.9) : Qt.rgba(1, 1, 1, 0.58))
                                anchors.verticalCenter: parent.verticalCenter
                            }

                        }

                        HoverHandler {
                            id: perfHover
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.hardwareService.setPowerProfile("performance");
                                root.showProfileToast();
                            }
                        }

                    }

                }

            }

            // 3. Clean Borderless 3-Column Metrics Strip
            Row {
                id: statsRow

                readonly property real colWidth: (width - 2) / 3

                width: parent.width
                height: 52

                // CPU
                Column {
                    width: statsRow.colWidth
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "CPU"
                        font.family: Fonts.uiFont
                        font.pixelSize: 9
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.8
                        color: Theme.glassSubtext
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.hardwareService.cpuPercent + "%"
                        font.family: Fonts.uiFont
                        font.pixelSize: 18
                        font.weight: Font.DemiBold
                        font.features: ({
                            "tnum": 1
                        })
                        color: Theme.bright_foreground
                    }

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 44
                        height: 2
                        radius: 1
                        color: Qt.rgba(1, 1, 1, 0.12)

                        Rectangle {
                            height: parent.height
                            radius: 1
                            width: Math.max(2, Math.min(parent.width, parent.width * (root.hardwareService.cpuPercent / 100)))
                            color: root.hardwareService.cpuPercent >= 85 ? Theme.red : Qt.rgba(1, 1, 1, 0.88)

                            Behavior on width {
                                NumberAnimation {
                                    duration: 240
                                    easing.type: Easing.OutCubic
                                }

                            }

                        }

                    }

                }

                Rectangle {
                    width: 1
                    height: 34
                    anchors.verticalCenter: parent.verticalCenter
                    color: Qt.rgba(1, 1, 1, 0.09)
                }

                // RAM
                Column {
                    width: statsRow.colWidth
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "RAM"
                        font.family: Fonts.uiFont
                        font.pixelSize: 9
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.8
                        color: Theme.glassSubtext
                    }

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 2

                        Text {
                            text: root.hardwareService.ramUsedGb
                            font.family: Fonts.uiFont
                            font.pixelSize: 18
                            font.weight: Font.DemiBold
                            font.features: ({
                                "tnum": 1
                            })
                            color: Theme.bright_foreground
                        }

                        Text {
                            text: "GB"
                            font.family: Fonts.uiFont
                            font.pixelSize: 9
                            font.weight: Font.Medium
                            color: Theme.glassSubtext
                            anchors.baseline: parent.children[0].baseline
                        }

                    }

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 44
                        height: 2
                        radius: 1
                        color: Qt.rgba(1, 1, 1, 0.12)

                        Rectangle {
                            height: parent.height
                            radius: 1
                            width: Math.max(2, Math.min(parent.width, parent.width * (root.hardwareService.ramPercent / 100)))
                            color: root.hardwareService.ramPercent >= 88 ? Theme.red : Qt.rgba(1, 1, 1, 0.88)

                            Behavior on width {
                                NumberAnimation {
                                    duration: 240
                                    easing.type: Easing.OutCubic
                                }

                            }

                        }

                    }

                }

                Rectangle {
                    width: 1
                    height: 34
                    anchors.verticalCenter: parent.verticalCenter
                    color: Qt.rgba(1, 1, 1, 0.09)
                }

                // TEMP
                Column {
                    width: statsRow.colWidth
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "TEMP"
                        font.family: Fonts.uiFont
                        font.pixelSize: 9
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.8
                        color: Theme.glassSubtext
                    }

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 1

                        Text {
                            text: root.hardwareService.tempCelsius
                            font.family: Fonts.uiFont
                            font.pixelSize: 18
                            font.weight: Font.DemiBold
                            font.features: ({
                                "tnum": 1
                            })
                            color: Theme.bright_foreground
                        }

                        Text {
                            text: "°C"
                            font.family: Fonts.uiFont
                            font.pixelSize: 9
                            font.weight: Font.Medium
                            color: Theme.glassSubtext
                            anchors.baseline: parent.children[0].baseline
                        }

                    }

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 44
                        height: 2
                        radius: 1
                        color: Qt.rgba(1, 1, 1, 0.12)

                        Rectangle {
                            height: parent.height
                            radius: 1
                            width: Math.max(2, Math.min(parent.width, parent.width * (root.hardwareService.tempCelsius / 100)))
                            color: root.hardwareService.tempCelsius >= 82 ? Theme.red : Qt.rgba(1, 1, 1, 0.88)

                            Behavior on width {
                                NumberAnimation {
                                    duration: 240
                                    easing.type: Easing.OutCubic
                                }

                            }

                        }

                    }

                }

            }

            // 3b. Borderless CPU Sparkline
            Item {
                id: sparkCard

                readonly property var samples: root.hardwareService ? (root.hardwareService.cpuHistory || []) : []

                width: parent.width
                height: 28
                visible: samples.length >= 2
                onSamplesChanged: {
                    if (usagePopup.open)
                        sparkCanvas.requestPaint();

                }

                Connections {
                    function onOpenChanged() {
                        if (usagePopup.open)
                            sparkCanvas.requestPaint();

                    }

                    target: usagePopup
                }

                Canvas {
                    id: sparkCanvas

                    anchors.fill: parent
                    onPaint: {
                        var ctx = getContext("2d");
                        ctx.clearRect(0, 0, width, height);
                        var pts = sparkCard.samples;
                        if (!pts || pts.length < 2)
                            return ;

                        var stepX = width / Math.max(1, pts.length - 1);
                        var grad = ctx.createLinearGradient(0, 0, 0, height);
                        grad.addColorStop(0, "rgba(255, 255, 255, 0.22)");
                        grad.addColorStop(1, "rgba(255, 255, 255, 0.0)");
                        ctx.beginPath();
                        ctx.moveTo(0, height);
                        for (var i = 0; i < pts.length; i++) {
                            var px = i * stepX;
                            var py = height - Math.max(2, (Math.min(100, pts[i]) / 100) * (height - 4));
                            ctx.lineTo(px, py);
                        }
                        ctx.lineTo((pts.length - 1) * stepX, height);
                        ctx.closePath();
                        ctx.fillStyle = grad;
                        ctx.fill();
                        ctx.beginPath();
                        for (var j = 0; j < pts.length; j++) {
                            var lx = j * stepX;
                            var ly = height - Math.max(2, (Math.min(100, pts[j]) / 100) * (height - 4));
                            if (j === 0)
                                ctx.moveTo(lx, ly);
                            else
                                ctx.lineTo(lx, ly);
                        }
                        ctx.strokeStyle = "rgba(255, 255, 255, 0.72)";
                        ctx.lineWidth = 1.4;
                        ctx.stroke();
                        var lastX = (pts.length - 1) * stepX;
                        var lastY = height - Math.max(2, (Math.min(100, pts[pts.length - 1]) / 100) * (height - 4));
                        ctx.beginPath();
                        ctx.arc(lastX, lastY, 2.2, 0, Math.PI * 2);
                        ctx.fillStyle = "#ffffff";
                        ctx.fill();
                    }
                }

            }

            // 4. Minimal Single-Line Peak Process Readout
            Item {
                width: parent.width
                height: 18
                visible: root.hardwareService.topProcess !== ""

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Peak"
                    font.family: Fonts.uiFont
                    font.pixelSize: 10
                    color: Theme.glassSubtext
                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    Text {
                        text: root.hardwareService.topProcess
                        font.family: Fonts.uiFont
                        font.pixelSize: 10
                        font.weight: Font.Medium
                        color: Theme.glassLabel
                        elide: Text.ElideRight
                        width: Math.min(implicitWidth, 145)
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: root.hardwareService.topProcessCpu
                        font.family: Fonts.monoFont
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                        font.features: ({
                            "tnum": 1
                        })
                        color: Theme.bright_foreground
                        anchors.verticalCenter: parent.verticalCenter
                    }

                }

            }

            Rectangle {
                width: parent.width
                height: 1
                color: Qt.rgba(1, 1, 1, 0.08)
            }

            // 5. Compact 2x2 Quick System Toggles: DND, Blur, Keep Awake & Snip
            Grid {
                width: parent.width
                columns: 2
                columnSpacing: 6
                rowSpacing: 6

                QuickControlChip {
                    width: (parent.width - parent.columnSpacing) / 2
                    isActive: root.dndEnabled
                    icon: root.dndEnabled ? "󰂛" : "󰂚"
                    label: root.dndEnabled ? "DND On" : "Alerts"
                    onClicked: {
                        root.dndEnabled = !root.dndEnabled;
                        Quickshell.execDetached(["qs", "ipc", "call", "notifications", "toggleDnd"]);
                    }
                }

                QuickControlChip {
                    width: (parent.width - parent.columnSpacing) / 2
                    isActive: Theme.blurEnabled
                    icon: "󰂵"
                    label: Theme.blurEnabled ? "Blur On" : "Blur Off"
                    onClicked: Theme.setBlurState(!Theme.blurEnabled)
                }

                QuickControlChip {
                    width: (parent.width - parent.columnSpacing) / 2
                    isActive: !!(root.powerService && root.powerService.keepAwake)
                    icon: (root.powerService && root.powerService.keepAwake) ? "󰅶" : "󰒲"
                    label: (root.powerService && root.powerService.keepAwake) ? "Awake On" : "Keep Awake"
                    onClicked: {
                        if (root.powerService)
                            root.powerService.toggleKeepAwake();

                    }
                }

                QuickControlChip {
                    width: (parent.width - parent.columnSpacing) / 2
                    isActive: false
                    icon: Icons.camera
                    label: "Snip Screen"
                    onClicked: {
                        root.toggle();
                        snipDelayTimer.restart();
                    }
                }

            }

            Timer {
                id: snipDelayTimer

                interval: 180
                repeat: false
                onTriggered: Quickshell.execDetached(["qs", "ipc", "call", "snipping", "open"])
            }

            // 6. Borderless Action Row: Activity Monitor
            Rectangle {
                id: monitorBtn

                width: parent.width
                height: 32
                radius: 10
                color: monitorHover.hovered ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.06)
                border.width: 0
                antialiasing: true
                scale: monitorMouse.pressed ? 0.975 : (monitorHover.hovered ? 1.01 : 1)

                Row {
                    anchors.centerIn: parent
                    spacing: 7

                    Text {
                        text: Icons.useMaterialSymbols ? "terminal" : "󰆍"
                        font.family: Icons.effectiveFont(text)
                        font.pixelSize: 13
                        color: monitorHover.hovered ? "#ffffff" : Theme.glassSubtext
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: "Activity Monitor"
                        font.family: Fonts.uiFont
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                        color: monitorHover.hovered ? "#ffffff" : Theme.glassLabel
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: Icons.useMaterialSymbols ? "chevron_right" : "→"
                        font.family: Icons.effectiveFont(text)
                        font.pixelSize: 10
                        color: monitorHover.hovered ? "#ffffff" : Theme.glassSubtext
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    transform: Translate {
                        x: monitorMag.labelX - monitorMag.containerX
                        y: monitorMag.labelY - monitorMag.containerY
                    }

                }

                MagneticField {
                    id: monitorMag

                    hovered: monitorHover.hovered
                    pressed: monitorMouse.pressed
                    pointerX: monitorHover.point.position.x
                    pointerY: monitorHover.point.position.y
                    targetWidth: monitorBtn.width
                    targetHeight: monitorBtn.height
                    containerShift: 2.5
                    labelShift: 4.5
                }

                HoverHandler {
                    id: monitorHover
                }

                MouseArea {
                    id: monitorMouse

                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Quickshell.execDetached(["qdeck", "terminal", "btop"]);
                        root.toggle();
                    }
                }

                transform: Translate {
                    x: monitorMag.containerX
                    y: monitorMag.containerY
                }

                Behavior on scale {
                    NumberAnimation {
                        duration: 120
                        easing.type: Easing.OutQuad
                    }

                }

                Behavior on color {
                    ColorAnimation {
                        duration: 150
                    }

                }

            }

        }

    }

    component QuickControlChip: Rectangle {
        id: qchip

        property bool isActive: false
        property string icon: ""
        property string label: ""

        signal clicked()

        height: 36
        radius: 10
        color: qchip.isActive ? Qt.rgba(1, 1, 1, 0.92) : (qchipHover.hovered ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.06))
        border.width: 0
        antialiasing: true
        scale: qchipMouse.pressed ? 0.965 : (qchipHover.hovered ? 1.015 : 1)

        Row {
            anchors.centerIn: parent
            spacing: 6

            Text {
                text: qchip.icon
                font.family: Icons.effectiveFont(text)
                font.pixelSize: 13
                color: qchip.isActive ? "#000000" : Theme.glassSubtext
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                text: qchip.label
                font.family: Fonts.uiFont
                font.pixelSize: 10
                font.weight: qchip.isActive ? Font.DemiBold : Font.Medium
                color: qchip.isActive ? "#000000" : Theme.glassLabel
                anchors.verticalCenter: parent.verticalCenter
            }

        }

        HoverHandler {
            id: qchipHover
        }

        MouseArea {
            id: qchipMouse

            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: qchip.clicked()
        }

        Behavior on scale {
            NumberAnimation {
                duration: 120
                easing.type: Easing.OutQuad
            }

        }

        Behavior on color {
            ColorAnimation {
                duration: 140
            }

        }

    }

}
