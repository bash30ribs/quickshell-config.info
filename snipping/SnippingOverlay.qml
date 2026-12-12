import "../components"
import "../theme"
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: root

    readonly property string snipScriptPath: (Quickshell.env("QS_CONFIG_PATH") || (Quickshell.env("HOME") + "/.config/quickshell")) + "/src/qdeck-snip.py"

    property bool isOpen: false
    property bool isCountingDown: false
    property int delaySeconds: 0
    property int countdownRemaining: 0
    property bool includeCursor: false
    property string captureMode: "rect" // "rect" | "window" | "full"
    property string postAction: "save_copy" // "save_copy" | "copy" | "annotate" | "ocr"

    property string backdropPath: ""
    property string targetMonitorName: ""
    property int monWidth: 1920
    property int monHeight: 1200
    property var openWindows: []
    property var hoveredWindow: null

    property real pointerX: monWidth * 0.5
    property real pointerY: monHeight * 0.5
    property bool pointerInsideCanvas: false
    property bool isDragging: false
    property real dragStartX: 0
    property real dragStartY: 0
    property real dragCurX: 0
    property real dragCurY: 0

    readonly property real rectX: Math.min(dragStartX, dragCurX)
    readonly property real rectY: Math.min(dragStartY, dragCurY)
    readonly property real rectW: Math.abs(dragCurX - dragStartX)
    readonly property real rectH: Math.abs(dragCurY - dragStartY)

    readonly property bool hasSelection: {
        if (!root.isOpen)
            return false;
        if (root.captureMode === "rect")
            return root.isDragging && root.rectW >= 4 && root.rectH >= 4;
        if (root.captureMode === "window")
            return root.hoveredWindow !== null;
        if (root.captureMode === "full")
            return true;
        return false;
    }

    readonly property real selX: {
        if (root.captureMode === "rect")
            return root.isDragging ? root.rectX : 0;
        if (root.captureMode === "window" && root.hoveredWindow)
            return Number(root.hoveredWindow.x || 0);
        return 0;
    }

    readonly property real selY: {
        if (root.captureMode === "rect")
            return root.isDragging ? root.rectY : 0;
        if (root.captureMode === "window" && root.hoveredWindow)
            return Number(root.hoveredWindow.y || 0);
        return 0;
    }

    readonly property real selW: {
        if (root.captureMode === "rect")
            return root.isDragging ? root.rectW : 0;
        if (root.captureMode === "window" && root.hoveredWindow)
            return Number(root.hoveredWindow.w || 0);
        if (root.captureMode === "full")
            return root.width;
        return 0;
    }

    readonly property real selH: {
        if (root.captureMode === "rect")
            return root.isDragging ? root.rectH : 0;
        if (root.captureMode === "window" && root.hoveredWindow)
            return Number(root.hoveredWindow.h || 0);
        if (root.captureMode === "full")
            return root.height;
        return 0;
    }

    function open(requestedMode) {
        if (requestedMode && (requestedMode === "rect" || requestedMode === "window" || requestedMode === "full"))
            root.captureMode = requestedMode;

        if (prepareProc.running)
            return;

        if (root.isOpen)
            cleanupBackdrop();

        root.isCountingDown = false;
        countdownTimer.stop();
        resetDragState();

        if (root.delaySeconds > 0 && !root.isOpen) {
            beginDelayedCapture();
            return;
        }

        triggerPrepare();
    }

    function beginDelayedCapture() {
        cleanupBackdrop();
        root.isOpen = false;
        root.countdownRemaining = root.delaySeconds;
        root.isCountingDown = true;
        countdownTimer.restart();
    }

    function triggerPrepare() {
        var cmd = ["python3", root.snipScriptPath, "prepare"];
        if (root.includeCursor)
            cmd.push("--cursor");

        prepareProc.command = cmd;
        prepareProc.running = true;
    }

    function resetDragState() {
        root.isDragging = false;
        root.dragStartX = 0;
        root.dragStartY = 0;
        root.dragCurX = 0;
        root.dragCurY = 0;
        root.hoveredWindow = null;
    }

    function cleanupBackdrop() {
        if (root.backdropPath && root.backdropPath.length > 0) {
            Quickshell.execDetached(["python3", root.snipScriptPath, "cleanup", "--backdrop", root.backdropPath]);
            root.backdropPath = "";
        }
    }

    function close() {
        countdownTimer.stop();
        root.isCountingDown = false;
        root.isOpen = false;
        resetDragState();
        cleanupBackdrop();
    }

    function toggle() {
        if (root.isOpen || root.isCountingDown)
            root.close();
        else
            root.open("");
    }

    function cycleDelay() {
        if (root.delaySeconds === 0)
            root.delaySeconds = 3;
        else if (root.delaySeconds === 3)
            root.delaySeconds = 5;
        else
            root.delaySeconds = 0;
    }

    function updateHoveredWindow(px, py) {
        if (root.captureMode !== "window" || !root.openWindows || root.openWindows.length === 0) {
            root.hoveredWindow = null;
            return;
        }
        for (var i = 0; i < root.openWindows.length; i++) {
            var w = root.openWindows[i];
            if (px >= w.x && px <= (w.x + w.w) && py >= w.y && py <= (w.y + w.h)) {
                root.hoveredWindow = w;
                return;
            }
        }
        root.hoveredWindow = null;
    }

    function commitCapture(x, y, w, h) {
        if (!root.backdropPath || w < 4 || h < 4) {
            root.close();
            return;
        }
        var bpath = root.backdropPath;
        var mw = Math.max(1, root.monWidth);
        var mh = Math.max(1, root.monHeight);
        var mode = root.captureMode;
        var action = root.postAction;

        root.backdropPath = "";
        root.isOpen = false;
        root.isCountingDown = false;
        resetDragState();

        Quickshell.execDetached([
            "python3",
            root.snipScriptPath,
            "finish",
            "--backdrop", bpath,
            "--x", String(Math.round(x)),
            "--y", String(Math.round(y)),
            "--w", String(Math.round(w)),
            "--h", String(Math.round(h)),
            "--mon-w", String(mw),
            "--mon-h", String(mh),
            "--mode", mode,
            "--action", action
        ]);
    }

    function captureFullScreen() {
        root.commitCapture(0, 0, root.monWidth, root.monHeight);
    }

    visible: root.isOpen || root.isCountingDown
    color: "transparent"

    screen: {
        if (!Quickshell.screens || Quickshell.screens.length === 0)
            return null;

        var target = root.targetMonitorName;
        if (!target && Hyprland.focusedMonitor && Hyprland.focusedMonitor.name)
            target = Hyprland.focusedMonitor.name;

        if (target) {
            for (var i = 0; i < Quickshell.screens.length; i++) {
                if (Quickshell.screens[i].name === target)
                    return Quickshell.screens[i];
            }
        }
        return Quickshell.screens[0];
    }

    WlrLayershell.namespace: "quickshell-snipping"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: (root.isOpen || root.isCountingDown) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    // While counting down for delayed capture, only mask the countdown pill so underlying apps stay interactive
    mask: Region {
        item: root.isCountingDown ? countdownPill : fullRegionItem
    }

    Item {
        id: fullRegionItem
        anchors.fill: parent
    }

    Timer {
        id: countdownTimer
        interval: 1000
        repeat: true
        running: false
        onTriggered: {
            if (root.countdownRemaining > 1) {
                root.countdownRemaining -= 1;
            } else {
                countdownTimer.stop();
                root.isCountingDown = false;
                root.triggerPrepare();
            }
        }
    }

    Process {
        id: prepareProc
        running: false
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                var parsed = null;
                try {
                    parsed = JSON.parse(String(text || "{}"));
                } catch (e) {
                    parsed = null;
                }
                if (!parsed || !parsed.ok || !parsed.backdrop) {
                    root.close();
                    return;
                }
                root.backdropPath = String(parsed.backdrop);
                root.targetMonitorName = String(parsed.monitor || "");
                root.monWidth = Number(parsed.monWidth || 1920);
                root.monHeight = Number(parsed.monHeight || 1200);
                root.openWindows = Array.isArray(parsed.windows) ? parsed.windows : [];
                root.isOpen = true;
                Qt.callLater(function() {
                    keyScope.forceActiveFocus();
                });
            }
        }
    }

    IpcHandler {
        target: "snipping"

        function open() : string {
            root.open("");
            return "ok";
        }

        function close() : string {
            root.close();
            return "ok";
        }

        function toggle() : string {
            root.toggle();
            return "ok";
        }

        function mode(m: string) : string {
            root.open(String(m || "rect"));
            return "ok";
        }

        function ping() : string {
            return "ok";
        }
    }

    Item {
        id: keyScope
        anchors.fill: parent
        focus: root.isOpen || root.isCountingDown

        Keys.onEscapePressed: root.close()
        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_1 || event.key === Qt.Key_R) {
                root.captureMode = "rect";
                root.resetDragState();
                event.accepted = true;
            } else if (event.key === Qt.Key_2 || event.key === Qt.Key_W) {
                root.captureMode = "window";
                root.isDragging = false;
                root.updateHoveredWindow(root.pointerX, root.pointerY);
                event.accepted = true;
            } else if (event.key === Qt.Key_3 || event.key === Qt.Key_F) {
                root.captureMode = "full";
                root.isDragging = false;
                event.accepted = true;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                if (root.isOpen) {
                    if (root.captureMode === "full")
                        root.captureFullScreen();
                    else if (root.captureMode === "window" && root.hoveredWindow)
                        root.commitCapture(root.selX, root.selY, root.selW, root.selH);
                    event.accepted = true;
                }
            } else if (event.key === Qt.Key_E || event.key === Qt.Key_A) {
                root.postAction = "annotate";
                event.accepted = true;
            } else if (event.key === Qt.Key_O || event.key === Qt.Key_T) {
                root.postAction = "ocr";
                event.accepted = true;
            } else if (event.key === Qt.Key_C) {
                root.postAction = (event.modifiers & Qt.ShiftModifier) ? "copy" : "save_copy";
                event.accepted = true;
            }
        }
    }

    // Frozen desktop backdrop image
    Image {
        id: backdropImage
        anchors.fill: parent
        visible: root.isOpen && root.backdropPath.length > 0
        source: root.backdropPath.length > 0 ? ("file://" + root.backdropPath) : ""
        cache: false
        asynchronous: false
        fillMode: Image.Stretch
        smooth: false
    }

    // Interactive Snipping Canvas
    Item {
        id: canvasLayer
        anchors.fill: parent
        visible: root.isOpen

        // Dimmed scrim surrounding the active selection (keeps selected region 100% sharp)
        Rectangle {
            visible: !root.hasSelection
            anchors.fill: parent
            color: Qt.rgba(0.03, 0.05, 0.08, 0.48)
        }

        // Top Scrim
        Rectangle {
            visible: root.hasSelection
            x: 0
            y: 0
            width: parent.width
            height: Math.max(0, root.selY)
            color: Qt.rgba(0.03, 0.05, 0.08, 0.56)
        }

        // Bottom Scrim
        Rectangle {
            visible: root.hasSelection
            x: 0
            y: root.selY + root.selH
            width: parent.width
            height: Math.max(0, parent.height - (root.selY + root.selH))
            color: Qt.rgba(0.03, 0.05, 0.08, 0.56)
        }

        // Left Scrim
        Rectangle {
            visible: root.hasSelection
            x: 0
            y: root.selY
            width: Math.max(0, root.selX)
            height: Math.max(0, root.selH)
            color: Qt.rgba(0.03, 0.05, 0.08, 0.56)
        }

        // Right Scrim
        Rectangle {
            visible: root.hasSelection
            x: root.selX + root.selW
            y: root.selY
            width: Math.max(0, parent.width - (root.selX + root.selW))
            height: Math.max(0, root.selH)
            color: Qt.rgba(0.03, 0.05, 0.08, 0.56)
        }

        // Crosshair Guides before dragging in Rect mode
        Rectangle {
            visible: root.captureMode === "rect" && !root.isDragging && root.pointerInsideCanvas
            x: Math.round(root.pointerX)
            y: 0
            width: 1
            height: parent.height
            color: Theme.withAlpha(Theme.bright_foreground, 0.28)
        }

        Rectangle {
            visible: root.captureMode === "rect" && !root.isDragging && root.pointerInsideCanvas
            x: 0
            y: Math.round(root.pointerY)
            width: parent.width
            height: 1
            color: Theme.withAlpha(Theme.bright_foreground, 0.28)
        }

        // Active Selection Frame
        Item {
            id: selectionFrame
            visible: root.hasSelection
            x: root.selX
            y: root.selY
            width: root.selW
            height: root.selH

            Behavior on x {
                enabled: root.captureMode === "window"
                NumberAnimation { duration: 75; easing.type: Easing.OutCubic }
            }
            Behavior on y {
                enabled: root.captureMode === "window"
                NumberAnimation { duration: 75; easing.type: Easing.OutCubic }
            }
            Behavior on width {
                enabled: root.captureMode === "window"
                NumberAnimation { duration: 75; easing.type: Easing.OutCubic }
            }
            Behavior on height {
                enabled: root.captureMode === "window"
                NumberAnimation { duration: 75; easing.type: Easing.OutCubic }
            }

            Rectangle {
                anchors.fill: parent
                color: "transparent"
                border.width: 2
                border.color: Theme.accent
            }

            // Inner hairline contrast ring
            Rectangle {
                anchors.fill: parent
                anchors.margins: 2
                color: "transparent"
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.55)
            }

            // Corner Handles (Rect mode)
            Repeater {
                model: root.captureMode === "rect" ? [
                    { cx: -3, cy: -3 },
                    { cx: 1, cy: -3 },
                    { cx: -3, cy: 1 },
                    { cx: 1, cy: 1 }
                ] : []

                delegate: Rectangle {
                    required property var modelData
                    required property int index

                    width: 8
                    height: 8
                    radius: 4
                    color: Theme.bright_foreground
                    border.width: 2
                    border.color: Theme.accent
                    x: (index === 0 || index === 2) ? -4 : (selectionFrame.width - 4)
                    y: (index < 2) ? -4 : (selectionFrame.height - 4)
                }
            }
        }

        // Live Dimension / Window Title Pill
        GlassPanel {
            id: infoBadge
            visible: root.hasSelection
            mode: "frosted"
            radius: 10
            width: badgeText.implicitWidth + 20
            height: 28
            x: Math.max(12, Math.min(parent.width - width - 12, root.selX + 6))
            y: {
                var aboveY = root.selY - height - 8;
                var minSafeY = toolbarPanel.y + toolbarPanel.height + 10;
                if (aboveY >= minSafeY)
                    return aboveY;
                if (root.selY + root.selH + height + 8 <= parent.height - 12 && root.selY + root.selH + 8 >= minSafeY)
                    return root.selY + root.selH + 8;
                return Math.max(minSafeY, root.selY + 10);
            }

            Text {
                id: badgeText
                anchors.centerIn: parent
                font.family: Fonts.monoFont
                font.pixelSize: Fonts.sizeSmall
                font.weight: Fonts.weightBold
                color: Theme.bright_foreground
                text: {
                    var dims = Math.round(root.selW) + " × " + Math.round(root.selH);
                    if (root.captureMode === "window" && root.hoveredWindow && root.hoveredWindow.title)
                        return root.hoveredWindow.title + "  ·  " + dims;
                    if (root.captureMode === "full")
                        return "Full Screen  ·  " + dims;
                    return dims + " px";
                }
            }
        }

        // Canvas Mouse Handler
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: root.captureMode === "rect" ? Qt.CrossCursor : (root.captureMode === "window" ? Qt.PointingHandCursor : Qt.PointingHandCursor)

            onEntered: root.pointerInsideCanvas = true
            onExited: root.pointerInsideCanvas = false

            onPositionChanged: function(mouse) {
                root.pointerX = mouse.x;
                root.pointerY = mouse.y;
                if (root.isDragging && root.captureMode === "rect") {
                    root.dragCurX = Math.max(0, Math.min(width, mouse.x));
                    root.dragCurY = Math.max(0, Math.min(height, mouse.y));
                } else if (root.captureMode === "window") {
                    root.updateHoveredWindow(mouse.x, mouse.y);
                }
            }

            onPressed: function(mouse) {
                if (mouse.button === Qt.RightButton) {
                    if (root.isDragging)
                        root.resetDragState();
                    else
                        root.close();
                    return;
                }
                if (mouse.button !== Qt.LeftButton)
                    return;

                if (root.captureMode === "rect") {
                    root.isDragging = true;
                    root.dragStartX = mouse.x;
                    root.dragStartY = mouse.y;
                    root.dragCurX = mouse.x;
                    root.dragCurY = mouse.y;
                } else if (root.captureMode === "window") {
                    root.updateHoveredWindow(mouse.x, mouse.y);
                    if (root.hoveredWindow)
                        root.commitCapture(root.selX, root.selY, root.selW, root.selH);
                } else if (root.captureMode === "full") {
                    root.captureFullScreen();
                }
            }

            onReleased: function(mouse) {
                if (mouse.button !== Qt.LeftButton)
                    return;
                if (root.isDragging && root.captureMode === "rect") {
                    root.dragCurX = Math.max(0, Math.min(width, mouse.x));
                    root.dragCurY = Math.max(0, Math.min(height, mouse.y));
                    var rx = root.rectX;
                    var ry = root.rectY;
                    var rw = root.rectW;
                    var rh = root.rectH;
                    if (rw >= 8 && rh >= 8)
                        root.commitCapture(rx, ry, rw, rh);
                    else
                        root.resetDragState();
                }
            }
        }
    }

    // Floating Windows 11-Inspired Liquid Glass Snipping Toolbar
    GlassPanel {
        id: toolbarPanel

        visible: root.isOpen
        z: 20
        mode: "liquid"
        radius: 18
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: Appearance.notificationTopMargin + 4
        width: toolbarRow.implicitWidth + 24
        height: 48

        // Prevent canvas mouse events from passing through the toolbar
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.AllButtons
        }

        RowLayout {
            id: toolbarRow
            anchors.centerIn: parent
            spacing: 6

            // Capture Mode Group: Rect | Window | Full
            SnipToolbarChip {
                label: "Rect"
                active: root.captureMode === "rect"
                customRectIcon: true
                tooltipText: "Rectangle Snip (1)"
                onClicked: {
                    root.captureMode = "rect";
                    root.resetDragState();
                }
            }

            SnipToolbarChip {
                label: "Window"
                glyph: Icons.window
                active: root.captureMode === "window"
                tooltipText: "Window Snip (2)"
                onClicked: {
                    root.captureMode = "window";
                    root.isDragging = false;
                    root.updateHoveredWindow(root.pointerX, root.pointerY);
                }
            }

            SnipToolbarChip {
                label: "Full"
                glyph: Icons.display
                active: root.captureMode === "full"
                tooltipText: "Full Screen (3)"
                onClicked: {
                    root.captureMode = "full";
                    root.isDragging = false;
                }
            }

            // Divider
            Rectangle {
                Layout.preferredWidth: 1
                Layout.preferredHeight: 22
                Layout.leftMargin: 2
                Layout.rightMargin: 2
                color: Theme.withAlpha(Theme.bright_foreground, 0.16)
            }

            // Delay & Cursor Toggles
            SnipToolbarChip {
                label: root.delaySeconds === 0 ? "Now" : (root.delaySeconds + "s")
                glyph: Icons.clock
                active: root.delaySeconds > 0
                onClicked: {
                    root.cycleDelay();
                    if (root.delaySeconds > 0)
                        root.beginDelayedCapture();
                }
            }

            SnipToolbarChip {
                label: "Cursor"
                glyph: Icons.openInNew
                active: root.includeCursor
                onClicked: {
                    root.includeCursor = !root.includeCursor;
                    root.triggerPrepare();
                }
            }

            // Divider
            Rectangle {
                Layout.preferredWidth: 1
                Layout.preferredHeight: 22
                Layout.leftMargin: 2
                Layout.rightMargin: 2
                color: Theme.withAlpha(Theme.bright_foreground, 0.16)
            }

            // Post-Capture Output Action Strip
            SnipToolbarChip {
                label: "Save"
                glyph: Icons.camera
                active: root.postAction === "save_copy"
                accentActive: true
                onClicked: {
                    root.postAction = "save_copy";
                    if (root.captureMode === "full")
                        root.captureFullScreen();
                }
            }

            SnipToolbarChip {
                label: "Copy"
                glyph: Icons.copy
                active: root.postAction === "copy"
                accentActive: true
                onClicked: {
                    root.postAction = "copy";
                    if (root.captureMode === "full")
                        root.captureFullScreen();
                }
            }

            SnipToolbarChip {
                label: "Edit"
                glyph: Icons.editBrush
                active: root.postAction === "annotate"
                accentActive: true
                onClicked: {
                    root.postAction = "annotate";
                    if (root.captureMode === "full")
                        root.captureFullScreen();
                }
            }

            SnipToolbarChip {
                label: "OCR"
                glyph: Icons.textDoc
                active: root.postAction === "ocr"
                accentActive: true
                onClicked: {
                    root.postAction = "ocr";
                    if (root.captureMode === "full")
                        root.captureFullScreen();
                }
            }

            // Divider
            Rectangle {
                Layout.preferredWidth: 1
                Layout.preferredHeight: 22
                Layout.leftMargin: 2
                Layout.rightMargin: 2
                color: Theme.withAlpha(Theme.bright_foreground, 0.16)
            }

            // Close Button
            Rectangle {
                Layout.preferredWidth: 30
                Layout.preferredHeight: 30
                radius: 10
                color: closeMouse.containsMouse ? Theme.withAlpha(Theme.red, 0.25) : "transparent"
                border.width: closeMouse.containsMouse ? 1 : 0
                border.color: Theme.withAlpha(Theme.red, 0.5)

                Text {
                    anchors.centerIn: parent
                    text: Icons.close
                    font.family: Icons.effectiveFont(text)
                    font.pixelSize: 15
                    color: closeMouse.containsMouse ? Theme.red : Theme.glassLabel
                }

                MouseArea {
                    id: closeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.close()
                }
            }
        }
    }

    // Delayed-Capture Countdown Floating Pill
    GlassPanel {
        id: countdownPill

        visible: root.isCountingDown
        z: 25
        mode: "liquid"
        radius: 18
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: Appearance.notificationTopMargin + 4
        width: countdownRow.implicitWidth + 28
        height: 44

        RowLayout {
            id: countdownRow
            anchors.centerIn: parent
            spacing: 10

            Text {
                text: Icons.clock
                font.family: Icons.effectiveFont(text)
                font.pixelSize: 16
                color: Theme.accent
            }

            Text {
                text: "Snipping in " + root.countdownRemaining + "s..."
                font.family: Fonts.uiFont
                font.pixelSize: Fonts.sizeRegular
                font.weight: Fonts.weightBold
                color: Theme.bright_foreground
            }

            Rectangle {
                Layout.preferredWidth: 26
                Layout.preferredHeight: 26
                radius: 8
                color: cancelDelayMouse.containsMouse ? Theme.withAlpha(Theme.red, 0.25) : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: Icons.close
                    font.family: Icons.effectiveFont(text)
                    font.pixelSize: 14
                    color: cancelDelayMouse.containsMouse ? Theme.red : Theme.glassLabel
                }

                MouseArea {
                    id: cancelDelayMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.close()
                }
            }
        }
    }

    component SnipToolbarChip: Rectangle {
        id: chip

        property string label: ""
        property string glyph: ""
        property bool active: false
        property bool accentActive: false
        property bool customRectIcon: false
        property string tooltipText: ""

        signal clicked()

        Layout.preferredHeight: 32
        Layout.preferredWidth: chipContent.implicitWidth + 18
        radius: 10
        color: chip.active
            ? (chip.accentActive ? Theme.withAlpha(Theme.accent, 0.28) : Theme.withAlpha(Theme.bright_foreground, 0.16))
            : (chipMouse.containsMouse ? Theme.withAlpha(Theme.bright_foreground, 0.09) : "transparent")
        border.width: chip.active ? 1 : 0
        border.color: chip.active
            ? (chip.accentActive ? Theme.withAlpha(Theme.accent, 0.72) : Theme.withAlpha(Theme.bright_foreground, 0.34))
            : "transparent"

        Behavior on color {
            ColorAnimation { duration: 120 }
        }

        Row {
            id: chipContent
            anchors.centerIn: parent
            spacing: 6

            // Crisp custom vector crop-frame icon for Rect mode
            Item {
                visible: chip.customRectIcon
                width: 14
                height: 14
                anchors.verticalCenter: parent.verticalCenter

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 1
                    radius: 2
                    color: "transparent"
                    border.width: 1.5
                    border.color: chip.active ? Theme.accent : Theme.glassLabel
                }
            }

            Text {
                visible: !chip.customRectIcon && chip.glyph.length > 0
                anchors.verticalCenter: parent.verticalCenter
                text: chip.glyph
                font.family: Icons.effectiveFont(text)
                font.pixelSize: 15
                color: chip.active ? Theme.accent : Theme.glassLabel
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: chip.label
                font.family: Fonts.uiFont
                font.pixelSize: Fonts.sizeSmall + 1
                font.weight: chip.active ? Fonts.weightBold : Fonts.weightMedium
                color: chip.active ? Theme.bright_foreground : Theme.glassLabel
            }
        }

        MouseArea {
            id: chipMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.clicked()
        }
    }
}
