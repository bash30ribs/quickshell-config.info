import "../components"
import "../services"
import "../theme"
import "../widgets"
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: root

    required property WorkspacesService workspacesService
    required property AudioService audioService
    required property BrightnessService brightnessService
    required property BatteryService batteryService
    required property NetworkService networkService
    required property BluetoothService bluetoothService
    required property PowerService powerService
    required property HardwareService hardwareService
    property MediaController mediaController: null
    property AudioSyncService audioSync: null
    property QtObject clipboardDrawer: null
    property real glideAccum: 0
    property real glideCooldownUntil: 0
    // Bar layout mode configuration (floating, islands, wide, compact)
    property string barMode: "floating"
    // Configuration file watcher for dynamic mode changes
    property FileView barStyleFile
    // Configuration file watcher for bar visibility
    property FileView barVisibilityFile
    // Configuration file watcher for bar screen edge (top, bottom, left, right)
    property FileView barEdgeFile
    readonly property bool isCompact: barMode === "compact"
    readonly property bool isWide: barMode === "wide"
    readonly property bool isIslands: barMode === "islands"
    readonly property bool isFloating: barMode === "floating"
    readonly property bool hasSideAnchors: isFloating || isIslands
    readonly property bool isVertical: Appearance.barIsVertical
    readonly property bool isHorizontal: !root.isVertical
    readonly property real screenWidth: root.screen ? root.screen.width : 1920
    readonly property real screenHeight: root.screen ? root.screen.height : 1200
    property bool barExpanded: false
    readonly property bool isNotchCollapsed: root.isCompact && root.isHorizontal && !root.barExpanded && !Appearance.activeBarPopup
    readonly property int notchEarSize: (root.isCompact && root.isHorizontal) ? 14 : 0
    readonly property int compactLeftGap: (root.isCompact && root.isHorizontal && !nowBarPill.pillActive) ? 10 : Appearance.barSectionSpacing
    readonly property real totalContentWidth: root.isVertical ? (leftSection.height + clockWidget.height + rightSection.height + (Appearance.barSectionSpacing * 4)) : (leftSection.width + compactDayItem.implicitWidth + clockWidget.width + rightSection.width + root.compactLeftGap + Appearance.barSectionSpacing + 10)
    readonly property real targetCompactBarWidth: root.isNotchCollapsed ? Math.round(clockWidget.width + (Appearance.barMarginHorizontal * 2)) : Math.min(Math.round(root.screenWidth - (Appearance.barMarginHorizontal * 2) - (root.notchEarSize * 2)), Math.max(Appearance.barThickness, Math.round(root.totalContentWidth + (Appearance.barMarginHorizontal * 2))))
    readonly property real notchCenterX: Math.round(edgeSurface.width / 2)
    readonly property real notchCollapsedHalf: Math.round(clockWidget.width / 2) + Appearance.barMarginHorizontal + 2
    readonly property real expandedLeftExtent: Math.min(root.notchCenterX - root.notchEarSize, Math.round((clockWidget.width / 2) + 6 + compactDayItem.implicitWidth + root.compactLeftGap + leftSection.width + Appearance.barMarginHorizontal))
    readonly property real expandedRightExtent: Math.min(edgeSurface.width - root.notchCenterX - root.notchEarSize, Math.round((clockWidget.width / 2) + Appearance.barSectionSpacing + 4 + rightSection.width + Appearance.barMarginHorizontal))
    property real notchExpandProgress: root.isNotchCollapsed ? 0 : 1
    readonly property real currentLeftExtent: root.notchCollapsedHalf + ((root.expandedLeftExtent - root.notchCollapsedHalf) * root.notchExpandProgress)
    readonly property real currentRightExtent: root.notchCollapsedHalf + ((root.expandedRightExtent - root.notchCollapsedHalf) * root.notchExpandProgress)
    readonly property real notchWingOpacity: (root.isCompact && root.isHorizontal) ? Math.max(0, Math.min(1, (root.notchExpandProgress - 0.62) / 0.36)) : 1
    readonly property real notchWingSlide: (root.isCompact && root.isHorizontal) ? (1 - Math.min(1, root.notchExpandProgress)) * 10 : 0
    property real compactBarWidth: root.targetCompactBarWidth
    property string pendingEdge: Appearance.barEdge
    property real edgeProgress: 1
    property real showProgress: Appearance.barVisible ? 1 : 0
    property bool isVisibleSurface: Appearance.barVisible
    property bool _edgeInitialized: false
    readonly property bool isEdgeTransitioning: edgeRetractAnim.running || edgeSwapTimer.running || edgeAppearDelayTimer.running || edgeDropAnim.running || Appearance.barTransitioning
    readonly property string barLightEdge: Appearance.barIsLeft ? "right" : (Appearance.barIsRight ? "left" : "top")

    function normalizeEdge(rawEdge) {
        var e = String(rawEdge || "").trim().toLowerCase();
        if (e === "up" || e === "top")
            return "top";

        if (e === "down" || e === "bottom")
            return "bottom";

        if (e === "left")
            return "left";

        if (e === "right")
            return "right";

        return "";
    }

    function applyEdge(rawEdge, persist) {
        var normalized = root.normalizeEdge(rawEdge);
        if (!normalized)
            return "";

        if (persist) {
            var cmd = "mkdir -p \"$HOME/.config/quickshell\" && printf '%s\\n' \"" + normalized + "\" > \"$HOME/.config/quickshell/bar-edge\"";
            Quickshell.execDetached(["sh", "-c", cmd]);
        }
        if (!root._edgeInitialized) {
            root._edgeInitialized = true;
            root.pendingEdge = normalized;
            if (Appearance.barEdge !== normalized) {
                Appearance.barTransitioning = true;
                Appearance.barEdge = normalized;
            }
            if (Appearance.barVisible) {
                root.edgeProgress = 0;
                edgeAppearDelayTimer.restart();
            } else {
                Appearance.barTransitioning = false;
            }
            return normalized;
        }
        var activeTarget = (edgeRetractAnim.running || edgeSwapTimer.running || edgeAppearDelayTimer.running) ? root.pendingEdge : Appearance.barEdge;
        if (normalized === activeTarget)
            return normalized;

        if (root.clipboardDrawer && root.clipboardDrawer.isOpen)
            root.clipboardDrawer.close();

        Appearance.closeBarPopups();
        root.pendingEdge = normalized;
        if (!Appearance.barVisible) {
            Appearance.barTransitioning = true;
            Appearance.barEdge = normalized;
            Appearance.barTransitioning = false;
            return normalized;
        }
        if (edgeRetractAnim.running || edgeSwapTimer.running || edgeAppearDelayTimer.running)
            return normalized;

        edgeDropAnim.stop();
        Appearance.barTransitioning = true;
        edgeRetractAnim.restart();
        return normalized;
    }

    function handleBarWheel(event) {
        if (!root.clipboardDrawer) {
            event.accepted = false;
            return ;
        }
        var dy = Theme.wheelDeltaY(event);
        var dx = Theme.wheelDeltaX(event);
        // Natural scroll inward axis relative to docked edge:
        // top: dy > 0, bottom: dy < 0, left: dx > 0, right: dx < 0
        var inwardDelta = Appearance.barIsTop ? dy : (Appearance.barIsBottom ? -dy : (Appearance.barIsLeft ? dx : -dx));
        var crossDelta = root.isVertical ? dy : dx;
        if (inwardDelta === 0 || Math.abs(inwardDelta) < Math.abs(crossDelta) * 0.5) {
            event.accepted = false;
            return ;
        }
        if (!root.clipboardDrawer.isOpen && inwardDelta < 0) {
            // Eat tiny initial contact jitter over WorkspacesWidget; allow deliberate scroll-through
            event.accepted = Math.abs(inwardDelta) < 12;
            return ;
        }
        if (Date.now() < root.glideCooldownUntil) {
            event.accepted = true;
            return ;
        }
        if (root.clipboardDrawer.isOpen && inwardDelta < 0 && (Date.now() - root.clipboardDrawer.openedAtMs) < 320) {
            event.accepted = true;
            return ;
        }
        if ((inwardDelta > 0 && root.glideAccum < 0) || (inwardDelta < 0 && root.glideAccum > 0))
            root.glideAccum = 0;

        root.glideAccum += inwardDelta;
        glideResetTimer.restart();
        if (!root.clipboardDrawer.isOpen && root.glideAccum >= 4) {
            root.glideAccum = 0;
            root.glideCooldownUntil = Date.now() + 380;
            root.clipboardDrawer.open();
        } else if (root.clipboardDrawer.isOpen && root.clipboardDrawer.stage === 1 && root.glideAccum >= 8) {
            if ((Date.now() - root.clipboardDrawer.stageChangedAtMs) >= 300) {
                root.glideAccum = 0;
                root.glideCooldownUntil = Date.now() + 380;
                root.clipboardDrawer.showTextStage();
            }
        } else if (root.clipboardDrawer.isOpen && root.clipboardDrawer.stage === 2 && root.glideAccum >= 8) {
            if ((Date.now() - root.clipboardDrawer.stageChangedAtMs) >= 300) {
                root.glideAccum = 0;
                root.glideCooldownUntil = Date.now() + 380;
                root.clipboardDrawer.showFilesStage();
            }
        } else if (root.clipboardDrawer.isOpen && root.glideAccum <= -4) {
            root.glideAccum = 0;
            root.glideCooldownUntil = Date.now() + 380;
            root.clipboardDrawer.stepBackOrClose();
        }
        event.accepted = true;
    }

    visible: root.isVisibleSurface
    implicitHeight: root.isHorizontal ? Appearance.barHeight : root.screenHeight
    implicitWidth: root.isVertical ? Appearance.barThickness : (root.isCompact ? Math.round(root.screenWidth - (Appearance.barMarginHorizontal * 2)) : (root.isWide ? Math.round(root.screenWidth * 0.72) : Math.round(root.screenWidth - (Appearance.barMarginHorizontal * 2))))
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "quickshell-bar"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Auto

    IdleInhibitor {
        enabled: !!(root.powerService && root.powerService.keepAwake)
        window: root
    }

    // Panel anchors adapt cleanly across top, bottom, left, and right screen edges
    anchors {
        top: root.isHorizontal ? Appearance.barIsTop : true
        bottom: root.isHorizontal ? Appearance.barIsBottom : true
        left: root.isVertical ? Appearance.barIsLeft : (root.isCompact ? false : root.hasSideAnchors)
        right: root.isVertical ? Appearance.barIsRight : (root.isCompact ? false : root.hasSideAnchors)
    }

    // Outer screen margins for floating appearance (docked and inward edges sit flush at 0)
    margins {
        left: 0
        right: 0
        top: 0
        bottom: 0
    }

    Connections {
        function onBarVisibleChanged() {
            if (Appearance.barVisible) {
                root.isVisibleSurface = true;
                hideAnim.stop();
                showAnim.restart();
            } else {
                if (root.clipboardDrawer && root.clipboardDrawer.isOpen)
                    root.clipboardDrawer.close();

                Appearance.closeBarPopups();
                showAnim.stop();
                hideAnim.restart();
            }
        }

        target: Appearance
    }

    NumberAnimation {
        id: edgeRetractAnim

        target: root
        property: "edgeProgress"
        from: root.edgeProgress
        to: 0
        duration: Math.max(20, Math.round(50 * root.edgeProgress))
        easing.type: Easing.OutQuad
        onFinished: {
            if (root.edgeProgress <= 0.001)
                edgeSwapTimer.restart();

        }
    }

    Timer {
        id: edgeSwapTimer

        interval: 10
        repeat: false
        onTriggered: {
            Appearance.barEdge = root.pendingEdge;
            edgeAppearDelayTimer.restart();
        }
    }

    Timer {
        id: edgeAppearDelayTimer

        interval: 45
        repeat: false
        onTriggered: {
            if (Appearance.barVisible) {
                edgeDropAnim.restart();
            } else {
                Appearance.barTransitioning = false;
                root.edgeProgress = 1;
            }
        }
    }

    NumberAnimation {
        id: edgeDropAnim

        target: root
        property: "edgeProgress"
        from: 0
        to: 1
        duration: 140
        easing.type: Easing.OutCubic
        onFinished: {
            Appearance.barTransitioning = false;
        }
    }

    NumberAnimation {
        id: showAnim

        target: root
        property: "showProgress"
        from: root.showProgress
        to: 1
        duration: 140
        easing.type: Easing.OutQuart
    }

    NumberAnimation {
        id: hideAnim

        target: root
        property: "showProgress"
        from: root.showProgress
        to: 0
        duration: 115
        easing.type: Easing.InCubic
        onFinished: {
            if (!Appearance.barVisible && root.showProgress <= 0.001)
                root.isVisibleSurface = false;

        }
    }

    Timer {
        id: glideResetTimer

        interval: 320
        repeat: false
        onTriggered: {
            root.glideAccum = 0;
        }
    }

    Timer {
        id: notchCollapseTimer

        interval: 380
        repeat: false
        onTriggered: {
            if (!notchHover.hovered && !Appearance.activeBarPopup)
                root.barExpanded = false;

        }
    }

    Connections {
        function onActiveBarPopupChanged() {
            if (Appearance.activeBarPopup) {
                notchCollapseTimer.stop();
                root.barExpanded = true;
            } else if (!notchHover.hovered) {
                notchCollapseTimer.restart();
            }
        }

        target: Appearance
    }

    // Animated edge container carrying glass backgrounds and widgets synchronously
    Item {
        id: edgeSurface

        readonly property real reveal: root.edgeProgress * root.showProgress
        readonly property bool isVertCompact: root.isVertical && root.isCompact
        readonly property bool isVertFloating: root.isVertical && !root.isCompact

        anchors.fill: isVertCompact ? undefined : (isVertFloating ? undefined : parent)
        anchors.horizontalCenter: (isVertCompact || isVertFloating) ? parent.horizontalCenter : undefined
        x: 0
        y: isVertCompact ? Math.round((parent.height - height) / 2) : (isVertFloating ? Appearance.barMarginHorizontal : 0)
        width: (isVertCompact || isVertFloating) ? Appearance.barThickness : parent.width
        height: isVertCompact ? Math.min(parent.height - 32, Math.round(root.totalContentWidth + 24)) : (isVertFloating ? Math.round(parent.height - (Appearance.barMarginHorizontal * 2)) : parent.height)
        opacity: Math.max(0, Math.min(1, reveal))
        scale: 0.96 + (0.04 * reveal)
        transformOrigin: Appearance.barIsBottom ? Item.Bottom : (Appearance.barIsLeft ? Item.Left : (Appearance.barIsRight ? Item.Right : Item.Top))

        Item {
            id: notchHitMask

            x: (root.isCompact && root.isHorizontal) ? Math.round(barBackground.x - root.notchEarSize) : 0
            y: 0
            width: (root.isCompact && root.isHorizontal) ? Math.round(barBackground.width + (root.notchEarSize * 2)) : parent.width
            height: parent.height
        }

        // Unified background surface (solid #000000 droplet expanding from fixed center)
        GlassPanel {
            id: barBackground

            readonly property int cornerRadius: root.isCompact ? 14 : (Appearance.barRadius > 0 ? Appearance.barRadius : 16)

            visible: !root.isIslands
            x: (root.isCompact && root.isHorizontal) ? (root.notchCenterX - root.currentLeftExtent) : root.notchEarSize
            y: 0
            width: (root.isCompact && root.isHorizontal) ? (root.currentLeftExtent + root.currentRightExtent) : (parent.width - (root.notchEarSize * 2))
            height: parent.height
            radius: 0
            topLeftRadius: (Appearance.barIsTop || Appearance.barIsLeft) ? 0 : cornerRadius
            topRightRadius: (Appearance.barIsTop || Appearance.barIsRight) ? 0 : cornerRadius
            bottomLeftRadius: (Appearance.barIsBottom || Appearance.barIsLeft) ? 0 : cornerRadius
            bottomRightRadius: (Appearance.barIsBottom || Appearance.barIsRight) ? 0 : cornerRadius
            lightEdge: root.barLightEdge
            pitchBlack: true
            baseColor: Theme.barBackground
            accentTint: Theme.accent
        }

        // Concave outward notch fillets connecting the black bar seamlessly into the screen bezel
        Canvas {
            id: leftNotchEar

            readonly property bool isBottom: Appearance.barIsBottom

            visible: root.isCompact && root.isHorizontal
            x: barBackground.x - width + 0.5
            y: isBottom ? (parent.height - height) : 0
            width: root.notchEarSize
            height: root.notchEarSize
            onIsBottomChanged: requestPaint()
            onVisibleChanged: {
                if (visible)
                    requestPaint();

            }
            onPaint: {
                var ctx = getContext("2d");
                var w = width;
                var h = height;
                ctx.reset();
                ctx.beginPath();
                if (isBottom) {
                    ctx.moveTo(0, h);
                    ctx.lineTo(w, h);
                    ctx.lineTo(w, 0);
                    ctx.arc(0, 0, w, 0, Math.PI / 2, false);
                } else {
                    ctx.moveTo(0, 0);
                    ctx.lineTo(w, 0);
                    ctx.lineTo(w, h);
                    ctx.arc(0, h, w, 0, -Math.PI / 2, true);
                }
                ctx.closePath();
                ctx.fillStyle = "#000000";
                ctx.fill();
            }
        }

        Canvas {
            id: rightNotchEar

            readonly property bool isBottom: Appearance.barIsBottom

            visible: root.isCompact && root.isHorizontal
            x: barBackground.x + barBackground.width - 0.5
            y: isBottom ? (parent.height - height) : 0
            width: root.notchEarSize
            height: root.notchEarSize
            onIsBottomChanged: requestPaint()
            onVisibleChanged: {
                if (visible)
                    requestPaint();

            }
            onPaint: {
                var ctx = getContext("2d");
                var w = width;
                var h = height;
                ctx.reset();
                ctx.beginPath();
                if (isBottom) {
                    ctx.moveTo(w, h);
                    ctx.lineTo(0, h);
                    ctx.lineTo(0, 0);
                    ctx.arc(w, 0, w, Math.PI, Math.PI / 2, true);
                } else {
                    ctx.moveTo(w, 0);
                    ctx.lineTo(0, 0);
                    ctx.lineTo(0, h);
                    ctx.arc(w, h, w, Math.PI, -Math.PI / 2, false);
                }
                ctx.closePath();
                ctx.fillStyle = "#000000";
                ctx.fill();
            }
        }

        // Subtle audio-reactive rim shimmer along the bar edge when music plays (disabled on minimal compact notch)
        Rectangle {
            id: barAudioRim

            readonly property bool playingBeat: !!(root.mediaController && root.mediaController.isPlaying && root.audioSync && root.audioSync.hasSignal && !root.isIslands)
            property color beatAccent: (root.mediaController && root.mediaController.hasAlbumColors) ? root.mediaController.albumAccent : Theme.accent
            readonly property real beatEnergy: playingBeat ? Math.min(1, 0.25 + (root.audioSync.bass * 0.55) + (root.audioSync.beat * 0.35)) : 0

            visible: !root.isCompact && playingBeat && opacity > 0.01
            opacity: beatEnergy * 0.72
            x: root.isVertical ? (Appearance.barIsLeft ? parent.width - 2 : 0) : 18
            y: root.isVertical ? 18 : (Appearance.barIsBottom ? 0 : parent.height - 2)
            width: root.isVertical ? 2 : Math.max(0, parent.width - 36)
            height: root.isVertical ? Math.max(0, parent.height - 36) : 2
            radius: 1

            gradient: Gradient {
                orientation: root.isVertical ? Gradient.Vertical : Gradient.Horizontal

                GradientStop {
                    position: 0
                    color: "transparent"
                }

                GradientStop {
                    position: 0.25
                    color: Theme.withAlpha(barAudioRim.beatAccent, 0.55)
                }

                GradientStop {
                    position: 0.5
                    color: Theme.withAlpha(barAudioRim.beatAccent, 0.95)
                }

                GradientStop {
                    position: 0.75
                    color: Theme.withAlpha(barAudioRim.beatAccent, 0.55)
                }

                GradientStop {
                    position: 1
                    color: "transparent"
                }

            }

            Behavior on opacity {
                NumberAnimation {
                    duration: 90
                }

            }

            Behavior on beatAccent {
                ColorAnimation {
                    duration: 280
                }

            }

        }

        // Left/Top island capsule (islands mode)
        GlassPanel {
            id: leftIslandBg

            visible: root.isIslands
            x: root.isVertical ? 0 : (leftSection.x - 6)
            y: root.isVertical ? (leftSection.y - 6) : Math.round((parent.height - height) / 2)
            width: root.isVertical ? barContainer.width : (leftSection.width + 12)
            height: root.isVertical ? (leftSection.height + 12) : (Appearance.barButtonHeight + 4)
            radius: Appearance.barRadius > 0 ? Appearance.barRadius : 14
            lightEdge: root.barLightEdge
            pitchBlack: true
            baseColor: Theme.barBackground
            accentTint: Theme.accent
        }

        // Center island capsule (islands mode)
        GlassPanel {
            id: centerIslandBg

            visible: root.isIslands
            x: root.isVertical ? 0 : (clockWidget.x - 8)
            y: root.isVertical ? (clockWidget.y - 8) : Math.round((parent.height - height) / 2)
            width: root.isVertical ? barContainer.width : (clockWidget.width + 16)
            height: root.isVertical ? (clockWidget.height + 16) : (Appearance.barButtonHeight + 4)
            radius: Appearance.barRadius > 0 ? Appearance.barRadius : 14
            lightEdge: root.barLightEdge
            pitchBlack: true
            baseColor: Theme.barBackground
            accentTint: Theme.accent
        }

        // Right/Bottom island capsule (islands mode)
        GlassPanel {
            id: rightIslandBg

            visible: root.isIslands
            x: root.isVertical ? 0 : (rightSection.x - 6)
            y: root.isVertical ? (rightSection.y - 6) : Math.round((parent.height - height) / 2)
            width: root.isVertical ? barContainer.width : (rightSection.width + 12)
            height: root.isVertical ? (rightSection.height + 12) : (Appearance.barButtonHeight + 4)
            radius: Appearance.barRadius > 0 ? Appearance.barRadius : 14
            lightEdge: root.barLightEdge
            pitchBlack: true
            baseColor: Theme.barBackground
            accentTint: Theme.accent
        }

        // Widget content container (matches animated droplet bounds in compact horizontal mode)
        Item {
            id: barContainer

            x: (root.isCompact && root.isHorizontal) ? barBackground.x : root.notchEarSize
            y: 0
            width: (root.isCompact && root.isHorizontal) ? barBackground.width : (parent.width - (root.notchEarSize * 2))
            height: parent.height
            clip: root.isCompact && root.isHorizontal

            HoverHandler {
                id: notchHover

                onHoveredChanged: {
                    if (hovered) {
                        notchCollapseTimer.stop();
                        root.barExpanded = true;
                    } else if (!Appearance.activeBarPopup) {
                        notchCollapseTimer.restart();
                    }
                }
            }

            HoverHandler {
                id: barHover
            }

            // Topmost wheel, touchpad scroll-gesture, and touchscreen overlay across the whole bar
            Item {
                anchors.fill: parent
                z: 100

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.NoButton
                    hoverEnabled: false
                    scrollGestureEnabled: true
                    onWheel: function(event) {
                        event.accepted = true;
                        root.handleBarWheel(event);
                    }
                }

                DragHandler {
                    id: twoFingerBarDrag

                    acceptedDevices: PointerDevice.TouchScreen
                    minimumPointCount: 2
                    maximumPointCount: 2
                    target: null
                    xAxis.enabled: root.isVertical
                    yAxis.enabled: root.isHorizontal
                    onTranslationChanged: {
                        if (!root.clipboardDrawer || Date.now() < root.glideCooldownUntil)
                            return ;

                        var inward = Appearance.barIsTop ? translation.y : (Appearance.barIsBottom ? -translation.y : (Appearance.barIsLeft ? translation.x : -translation.x));
                        if (!root.clipboardDrawer.isOpen && inward >= 16) {
                            root.glideCooldownUntil = Date.now() + 280;
                            root.clipboardDrawer.open();
                        } else if (root.clipboardDrawer.isOpen && root.clipboardDrawer.stage === 1 && inward >= 16) {
                            root.glideCooldownUntil = Date.now() + 280;
                            root.clipboardDrawer.showTextStage();
                        } else if (root.clipboardDrawer.isOpen && root.clipboardDrawer.stage === 2 && inward >= 16) {
                            root.glideCooldownUntil = Date.now() + 280;
                            root.clipboardDrawer.showFilesStage();
                        } else if (root.clipboardDrawer.isOpen && inward <= -16) {
                            root.glideCooldownUntil = Date.now() + 280;
                            root.clipboardDrawer.stepBackOrClose();
                        }
                    }
                }

                DragHandler {
                    id: threeFingerBarDrag

                    acceptedDevices: PointerDevice.TouchScreen | PointerDevice.TouchPad
                    minimumPointCount: 3
                    maximumPointCount: 3
                    target: null
                    xAxis.enabled: root.isVertical
                    yAxis.enabled: root.isHorizontal
                    onTranslationChanged: {
                        if (!root.clipboardDrawer || !root.clipboardDrawer.isOpen)
                            return ;

                        var inward = Appearance.barIsTop ? translation.y : (Appearance.barIsBottom ? -translation.y : (Appearance.barIsLeft ? translation.x : -translation.x));
                        if (inward <= -10)
                            root.clipboardDrawer.close();

                    }
                }

            }

            // Subtle pull-inward indicator along inner edge of bar (fixed geometry + centered Scale)
            Rectangle {
                id: pullHint

                readonly property real activeScale: (root.clipboardDrawer && root.clipboardDrawer.isOpen) ? 1 : (barHover.hovered ? 0.75 : 0.375)

                x: root.isVertical ? (Appearance.barIsLeft ? (parent.width - 3) : 1) : Math.round((parent.width - width) / 2)
                y: root.isHorizontal ? (Appearance.barIsTop ? (parent.height - 3) : 1) : Math.round((parent.height - height) / 2)
                width: root.isVertical ? 2 : 32
                height: root.isVertical ? 32 : 2
                radius: 1
                color: (root.clipboardDrawer && root.clipboardDrawer.isOpen) ? Qt.rgba(1, 1, 1, 0.72) : Qt.rgba(1, 1, 1, 0.35)
                opacity: (root.clipboardDrawer && root.clipboardDrawer.isOpen) ? 0.8 : (barHover.hovered ? 0.5 : 0)
                visible: !root.isIslands
                z: 20

                transform: Scale {
                    origin.x: root.isVertical ? 1 : 16
                    origin.y: root.isVertical ? 16 : 1
                    xScale: root.isHorizontal ? pullHint.activeScale : 1
                    yScale: root.isVertical ? pullHint.activeScale : 1

                    Behavior on xScale {
                        enabled: !root.isEdgeTransitioning

                        NumberAnimation {
                            duration: 160
                            easing.type: Easing.OutCubic
                        }

                    }

                    Behavior on yScale {
                        enabled: !root.isEdgeTransitioning

                        NumberAnimation {
                            duration: 160
                            easing.type: Easing.OutCubic
                        }

                    }

                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: 150
                    }

                }

                Behavior on color {
                    ColorAnimation {
                        duration: 160
                    }

                }

            }

            // Left / Top section: workspace switcher and media pill
            Grid {
                id: leftSection

                columns: root.isVertical ? 1 : 4
                columnSpacing: Appearance.barSectionSpacing
                rowSpacing: Appearance.barSectionSpacing
                horizontalItemAlignment: Grid.AlignHCenter
                verticalItemAlignment: Grid.AlignVCenter
                width: implicitWidth
                height: implicitHeight
                x: root.isVertical ? Math.round((barContainer.width - width) / 2) : ((root.isCompact && root.isHorizontal) ? (compactDayItem.x - root.compactLeftGap - width) : Appearance.barMarginHorizontal)
                y: root.isVertical ? (root.isCompact ? Math.round((barContainer.height - root.totalContentWidth) / 2) : Appearance.barMarginHorizontal) : Math.round((barContainer.height - height) / 2)
                opacity: root.notchWingOpacity
                enabled: (root.isCompact && root.isHorizontal) ? (root.notchExpandProgress > 0.25) : true

                WorkspacesWidget {
                    id: workspacesWidget

                    service: root.workspacesService
                }

                NowBarPill {
                    id: nowBarPill

                    controller: root.mediaController
                    audioService: root.audioService
                    audioSync: root.audioSync
                    maxAllowedWidth: root.isVertical ? Math.max(28, Appearance.barThickness - 10) : (root.isCompact ? Math.min(200, Math.max(44, Math.floor(root.notchCenterX - root.notchEarSize - (clockWidget.width / 2) - 6 - compactDayItem.implicitWidth - root.compactLeftGap - workspacesWidget.width - Appearance.barSectionSpacing - Appearance.barMarginHorizontal - 8))) : Math.max(44, clockWidget.x - leftSection.x - workspacesWidget.width - Appearance.barSectionSpacing - 14))
                }

                transform: Translate {
                    x: root.notchWingSlide
                }

            }

            // Weekday label expanding smoothly to the left of the fixed-center time (compact horizontal mode)
            Item {
                id: compactDayItem

                readonly property bool isHovered: compactDayHover.hovered && root.notchExpandProgress > 0.7

                visible: root.isCompact && root.isHorizontal
                implicitWidth: compactDayText.implicitWidth
                width: implicitWidth
                height: clockWidget.height
                x: clockWidget.x - 6 - width
                y: Math.round((barContainer.height - height) / 2)
                opacity: root.notchWingOpacity
                enabled: root.notchExpandProgress > 0.25

                HoverHandler {
                    id: compactDayHover
                }

                Text {
                    id: compactDayText

                    anchors.verticalCenter: parent.verticalCenter
                    text: Qt.formatDate(clockWidget.now, "dddd")
                    color: Qt.rgba(1, 1, 1, 0.9)
                    font.family: Fonts.uiFont
                    font.pixelSize: Fonts.sizeRegular
                    font.weight: Font.Medium
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: clockWidget.toggle()
                }

                transform: Translate {
                    x: root.notchWingSlide * 0.6
                }

            }

            // Center section: time stays pinned at exact screen center in compact notch mode
            ClockWidget {
                id: clockWidget

                timeOnly: root.isCompact && root.isHorizontal
                dayHoverTarget: (root.isCompact && root.isHorizontal) ? compactDayItem : null
                x: root.isVertical ? Math.round((barContainer.width - width) / 2) : ((root.isCompact && root.isHorizontal) ? (root.notchCenterX - barContainer.x - Math.round(width / 2)) : Math.round((barContainer.width - width) / 2))
                y: root.isVertical ? (root.isCompact ? (leftSection.y + leftSection.height + (Appearance.barSectionSpacing * 2)) : Math.round((barContainer.height - height) / 2)) : Math.round((barContainer.height - height) / 2)
                powerService: root.powerService
            }

            // Right / Bottom section: evenly spaced fixed-width status & system controls
            Grid {
                id: rightSection

                columns: root.isVertical ? 1 : 6
                columnSpacing: root.isVertical ? Appearance.barSpacing : 11
                rowSpacing: root.isVertical ? (Appearance.barSpacing + 2) : Appearance.barSpacing
                horizontalItemAlignment: Grid.AlignHCenter
                verticalItemAlignment: Grid.AlignVCenter
                width: implicitWidth
                height: implicitHeight
                x: root.isVertical ? Math.round((barContainer.width - width) / 2) : ((root.isCompact && root.isHorizontal) ? (clockWidget.x + clockWidget.width + Appearance.barSectionSpacing + 4) : Math.round(barContainer.width - width - Appearance.barMarginHorizontal))
                y: root.isVertical ? (root.isCompact ? (clockWidget.y + clockWidget.height + (Appearance.barSectionSpacing * 2)) : Math.round(barContainer.height - height - Appearance.barMarginHorizontal)) : Math.round((barContainer.height - height) / 2)
                opacity: root.notchWingOpacity
                enabled: (root.isCompact && root.isHorizontal) ? (root.notchExpandProgress > 0.25) : true

                BluetoothWidget {
                    id: bluetoothWidget

                    service: root.bluetoothService
                }

                NetworkWidget {
                    id: networkWidget

                    service: root.networkService
                }

                AudioWidget {
                    id: audioWidget

                    service: root.audioService
                }

                MonitorWidget {
                    id: monitorWidget

                    service: root.brightnessService
                }

                BatteryWidget {
                    id: batteryWidget

                    batteryService: root.batteryService
                }

                ControlCenterWidget {
                    id: controlCenterWidget

                    hardwareService: root.hardwareService
                    powerService: root.powerService
                }

                transform: Translate {
                    x: -root.notchWingSlide
                }

            }

        }

    }

    // IPC handler for external popup toggles and bar mode/edge control
    IpcHandler {
        function toggle(name: string) : string {
            if (name === "clock")
                clockWidget.toggle();
            else if (name === "monitor")
                monitorWidget.toggle();
            else if (name === "battery")
                batteryWidget.toggle();
            else if (name === "hardware" || name === "controlcenter" || name === "perf" || name === "performance")
                controlCenterWidget.toggle();
            else if (name === "network")
                networkWidget.toggle();
            else if (name === "audio")
                audioWidget.toggle();
            else if (name === "bluetooth")
                bluetoothWidget.toggle();
            else if ((name === "clipbar" || name === "clipboard") && root.clipboardDrawer)
                root.clipboardDrawer.toggle();
            return "ok";
        }

        function setMode(newMode: string) : string {
            if (newMode === "hidden" || newMode === "closed")
                return hideBar();

            if (newMode === "compact" || newMode === "floating" || newMode === "islands" || newMode === "wide") {
                root.barMode = newMode;
                Appearance.barVisible = true;
                var cmd = "mkdir -p \"$HOME/.config/quickshell\" && printf '%s\\n' \"" + newMode + "\" > \"$HOME/.config/quickshell/bar-style\"";
                Quickshell.execDetached(["sh", "-c", cmd]);
                var cmdVis = "mkdir -p \"$HOME/.config/quickshell\" && printf '%s\\n' \"visible\" > \"$HOME/.config/quickshell/bar-visibility\"";
                Quickshell.execDetached(["sh", "-c", cmdVis]);
                return "ok: " + newMode;
            }
            return "error: unknown mode";
        }

        function nextMode() : string {
            // 5-state cycle: floating -> islands -> wide -> compact (short bar) -> hidden (closed) -> floating ...
            if (!Appearance.barVisible) {
                Appearance.barVisible = true;
                root.barMode = "floating";
                var cmdVis = "mkdir -p \"$HOME/.config/quickshell\" && printf '%s\\n' \"visible\" > \"$HOME/.config/quickshell/bar-visibility\"";
                Quickshell.execDetached(["sh", "-c", cmdVis]);
                var cmdStyle = "mkdir -p \"$HOME/.config/quickshell\" && printf '%s\\n' \"floating\" > \"$HOME/.config/quickshell/bar-style\"";
                Quickshell.execDetached(["sh", "-c", cmdStyle]);
                return "floating";
            }
            var visibleModes = ["floating", "islands", "wide", "compact"];
            var idx = visibleModes.indexOf(root.barMode);
            if (idx === -1 || idx === visibleModes.length - 1) {
                // Closed state: Close the bar completely so nothing is there
                Appearance.barVisible = false;
                var cmdHide = "mkdir -p \"$HOME/.config/quickshell\" && printf '%s\\n' \"hidden\" > \"$HOME/.config/quickshell/bar-visibility\"";
                Quickshell.execDetached(["sh", "-c", cmdHide]);
                return "hidden";
            }
            var nextTarget = visibleModes[idx + 1];
            root.barMode = nextTarget;
            Appearance.barVisible = true;
            var cmdNext = "mkdir -p \"$HOME/.config/quickshell\" && printf '%s\\n' \"" + nextTarget + "\" > \"$HOME/.config/quickshell/bar-style\"";
            Quickshell.execDetached(["sh", "-c", cmdNext]);
            return nextTarget;
        }

        function prevMode() : string {
            if (!Appearance.barVisible) {
                Appearance.barVisible = true;
                root.barMode = "compact";
                var cmdVis = "mkdir -p \"$HOME/.config/quickshell\" && printf '%s\\n' \"visible\" > \"$HOME/.config/quickshell/bar-visibility\"";
                Quickshell.execDetached(["sh", "-c", cmdVis]);
                var cmdStyle = "mkdir -p \"$HOME/.config/quickshell\" && printf '%s\\n' \"compact\" > \"$HOME/.config/quickshell/bar-style\"";
                Quickshell.execDetached(["sh", "-c", cmdStyle]);
                return "compact";
            }
            var visibleModes = ["floating", "islands", "wide", "compact"];
            var idx = visibleModes.indexOf(root.barMode);
            if (idx <= 0) {
                Appearance.barVisible = false;
                var cmdHide = "mkdir -p \"$HOME/.config/quickshell\" && printf '%s\\n' \"hidden\" > \"$HOME/.config/quickshell/bar-visibility\"";
                Quickshell.execDetached(["sh", "-c", cmdHide]);
                return "hidden";
            }
            var prevTarget = visibleModes[idx - 1];
            root.barMode = prevTarget;
            Appearance.barVisible = true;
            var cmdPrev = "mkdir -p \"$HOME/.config/quickshell\" && printf '%s\\n' \"" + prevTarget + "\" > \"$HOME/.config/quickshell/bar-style\"";
            Quickshell.execDetached(["sh", "-c", cmdPrev]);
            return prevTarget;
        }

        function cycleMode() : string {
            return nextMode();
        }

        function getMode() : string {
            if (!Appearance.barVisible)
                return "hidden";

            return root.barMode;
        }

        function setEdge(newEdge: string) : string {
            Appearance.barVisible = true;
            var applied = root.applyEdge(newEdge, true);
            if (applied)
                return "ok: " + applied;

            return "error: unknown edge";
        }

        function getEdge() : string {
            return Appearance.barEdge;
        }

        function toggleBar() : string {
            Appearance.barVisible = !Appearance.barVisible;
            var cmd = "mkdir -p \"$HOME/.config/quickshell\" && printf '%s\\n' \"" + (Appearance.barVisible ? "visible" : "hidden") + "\" > \"$HOME/.config/quickshell/bar-visibility\"";
            Quickshell.execDetached(["sh", "-c", cmd]);
            return Appearance.barVisible ? "visible" : "hidden";
        }

        function hideBar() : string {
            Appearance.barVisible = false;
            var cmd = "mkdir -p \"$HOME/.config/quickshell\" && printf '%s\\n' \"hidden\" > \"$HOME/.config/quickshell/bar-visibility\"";
            Quickshell.execDetached(["sh", "-c", cmd]);
            return "hidden";
        }

        function showBar() : string {
            Appearance.barVisible = true;
            var cmd = "mkdir -p \"$HOME/.config/quickshell\" && printf '%s\\n' \"visible\" > \"$HOME/.config/quickshell/bar-visibility\"";
            Quickshell.execDetached(["sh", "-c", cmd]);
            return "visible";
        }

        function isBarVisible() : string {
            return Appearance.barVisible ? "true" : "false";
        }

        function toggleControlCenter() : string {
            if (controlCenterWidget) {
                controlCenterWidget.toggle();
                return "ok";
            }
            return "none";
        }

        target: "barpopups"
    }

    mask: Region {
        item: (root.isCompact && root.isHorizontal) ? notchHitMask : edgeSurface
    }

    Behavior on notchExpandProgress {
        enabled: root._edgeInitialized

        NumberAnimation {
            duration: root.isNotchCollapsed ? 240 : 320
            easing.type: root.isNotchCollapsed ? Easing.InOutCubic : Easing.OutBack
            easing.overshoot: 0.28
        }

    }

    Behavior on compactBarWidth {
        enabled: root._edgeInitialized

        NumberAnimation {
            duration: 220
            easing.type: Easing.OutQuint
        }

    }
    // Synchronized 2-phase edge-drop & show/hide choreography state

    barStyleFile: FileView {
        path: Quickshell.env("HOME") + "/.config/quickshell/bar-style"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            var raw = String(text() || "").trim().toLowerCase();
            if (raw === "compact" || raw === "floating" || raw === "islands" || raw === "wide")
                root.barMode = raw;
            else
                root.barMode = "floating";
        }
    }

    barVisibilityFile: FileView {
        path: Quickshell.env("HOME") + "/.config/quickshell/bar-visibility"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            var raw = String(text() || "").trim().toLowerCase();
            if (raw === "hidden" || raw === "false" || raw === "hide" || raw === "off")
                Appearance.barVisible = false;
            else if (raw === "visible" || raw === "true" || raw === "show" || raw === "on")
                Appearance.barVisible = true;
        }
    }

    barEdgeFile: FileView {
        path: Quickshell.env("HOME") + "/.config/quickshell/bar-edge"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoadFailed: {
            root._edgeInitialized = true;
        }
        onLoaded: {
            var normalized = root.normalizeEdge(text());
            if (normalized)
                root.applyEdge(normalized, false);
            else
                root.applyEdge("top", false);
        }
    }

}
