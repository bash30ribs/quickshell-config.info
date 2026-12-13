import "../components"
import "../services"
import "../theme"
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

PanelWindow {
    id: root

    required property Item anchorItem
    property var anchorWindow: null
    property MediaController controller: null
    property AudioService audioService: null
    property AudioSyncService audioSync: null
    property bool open: false
    property int contentWidth: Appearance.mediaIslandWidth
    property int contentHeight: Appearance.mediaIslandHeight
    property double lastClearedTime: 0
    // High-resolution App icon mapping for whichever app is currently playing audio
    readonly property string appIconSource: {
        if (!root.controller || !root.controller.activePlayer)
            return "";

        var p = root.controller.activePlayer;
        var entry = (p.desktopEntry || "").toLowerCase();
        var ident = (p.identity || "").toLowerCase();
        var dbus = (p.dbusName || "").toLowerCase();
        var all = entry + " " + ident + " " + dbus;
        // 1. Try direct DesktopEntries lookup
        if (p.desktopEntry) {
            var de = DesktopEntries.byId(p.desktopEntry);
            if (de && de.icon) {
                var p1 = Quickshell.iconPath(de.icon, true);
                if (p1 && p1 !== "")
                    return p1;

            }
        }
        var deGuess = DesktopEntries.heuristicLookup(p.desktopEntry || p.identity || "");
        if (deGuess && deGuess.icon) {
            var p2 = Quickshell.iconPath(deGuess.icon, true);
            if (p2 && p2 !== "")
                return p2;

        }
        // 2. Comprehensive player-specific high-res icon search
        var candidates = [];
        if (all.indexOf("spotify") !== -1)
            candidates = ["spotify-launcher", "spotify", "spotify-client"];
        else if (all.indexOf("brave") !== -1)
            candidates = ["brave-origin", "brave-browser", "brave", "brave-bin"];
        else if (all.indexOf("zen") !== -1)
            candidates = ["zen-browser", "zen"];
        else if (all.indexOf("firefox") !== -1)
            candidates = ["firefox", "firefox-developer-edition", "firefox-nightly"];
        else if (all.indexOf("chromium") !== -1)
            candidates = ["chromium", "chromium-browser"];
        else if (all.indexOf("chrome") !== -1)
            candidates = ["google-chrome", "google-chrome-stable", "chrome"];
        else if (all.indexOf("vlc") !== -1)
            candidates = ["vlc"];
        else if (all.indexOf("mpv") !== -1)
            candidates = ["mpv"];
        else if (all.indexOf("cider") !== -1)
            candidates = ["cider"];
        else if (all.indexOf("amberol") !== -1)
            candidates = ["io.bassi.Amberol", "amberol"];
        else if (all.indexOf("youtube") !== -1)
            candidates = ["com.github.th_ch.youtube_music", "youtube-music", "youtubemusic"];
        else if (all.indexOf("discord") !== -1)
            candidates = ["discord"];
        else if (all.indexOf("audacious") !== -1)
            candidates = ["audacious"];
        else if (all.indexOf("rhythmbox") !== -1)
            candidates = ["rhythmbox"];
        else if (all.indexOf("elisa") !== -1)
            candidates = ["elisa"];
        else if (all.indexOf("lastwave") !== -1)
            candidates = ["lastwave"];
        else if (p.desktopEntry)
            candidates = [p.desktopEntry];
        for (var i = 0; i < candidates.length; i++) {
            var path = Quickshell.iconPath(candidates[i], true);
            if (path && path !== "")
                return path;

        }
        return "";
    }
    readonly property string appGlyph: {
        if (!root.controller || !root.controller.activePlayer)
            return "󰝚";

        var p = root.controller.activePlayer;
        var s = ((p.identity || "") + " " + (p.desktopEntry || "") + " " + (p.dbusName || "")).toLowerCase();
        if (s.indexOf("spotify") !== -1)
            return "󰓋";

        if (s.indexOf("brave") !== -1)
            return "󰖠";

        if (s.indexOf("firefox") !== -1)
            return "󰈹";

        if (s.indexOf("chrome") !== -1 || s.indexOf("chromium") !== -1)
            return "󰊹";

        if (s.indexOf("youtube") !== -1)
            return "󰗃";

        if (s.indexOf("vlc") !== -1)
            return "󰖀";

        if (s.indexOf("mpv") !== -1)
            return "󰕼";

        if (s.indexOf("lastwave") !== -1)
            return "󰎈";

        return "󰝚";
    }
    readonly property color appGlyphColor: {
        if (!root.controller || !root.controller.activePlayer)
            return Theme.foreground;

        var p = root.controller.activePlayer;
        var s = ((p.identity || "") + " " + (p.desktopEntry || "") + " " + (p.dbusName || "")).toLowerCase();
        if (s.indexOf("spotify") !== -1)
            return Theme.green;

        if (s.indexOf("brave") !== -1)
            return Theme.orange;

        if (s.indexOf("firefox") !== -1)
            return Theme.bright_yellow;

        if (s.indexOf("chrome") !== -1 || s.indexOf("chromium") !== -1)
            return Theme.blue;

        if (s.indexOf("youtube") !== -1)
            return Theme.red;

        if (s.indexOf("vlc") !== -1)
            return Theme.orange;

        if (s.indexOf("lastwave") !== -1)
            return root.mediaAccent;

        return Theme.foreground;
    }
    readonly property color appBadgeBg: Theme.dark_background
    // Interactive scrubbing state
    property bool isDraggingSeek: false
    property real dragProgress: 0
    // Hover-driven preview state
    property bool hoverOpened: false
    readonly property bool popupHovered: cardHover.hovered
    // Bouncy morph transition (State A -> State B)
    property real animProgress: 0
    property color mediaAccent: (root.controller && root.controller.hasAlbumColors) ? root.controller.albumAccent : Theme.accent
    property color mediaSecondary: (root.controller && root.controller.hasAlbumColors) ? root.controller.albumSecondary : Theme.foreground
    property color mediaDominant: (root.controller && root.controller.hasAlbumColors) ? root.controller.albumDominant : Theme.barDominant
    readonly property point popupPos: {
        var _ = root.open;
        var _e = Appearance.barEdge;
        return Appearance.computeBarPopupPos(root.anchorItem, root.contentWidth, root.contentHeight, 10, root.width, root.height);
    }
    readonly property real cardX: popupPos.x
    readonly property real cardY: popupPos.y

    function toggle() {
        if (Date.now() - root.lastClearedTime < 250) {
            root.hoverOpened = false;
            root.open = false;
            return ;
        }
        root.hoverOpened = false;
        root.open = !root.open;
    }

    function getAnchorWindow() {
        if (root.anchorWindow)
            return root.anchorWindow;

        if (root.anchorItem && root.anchorItem.window)
            return root.anchorItem.window;

        if (root.anchorItem && root.anchorItem.QsWindow && root.anchorItem.QsWindow.window)
            return root.anchorItem.QsWindow.window;

        return null;
    }

    onOpenChanged: {
        if (root.open) {
            closeAnim.stop();
            openAnim.restart();
            grabDelayTimer.restart();
        } else {
            grabDelayTimer.stop();
            focusGrab.active = false;
            openAnim.stop();
            closeAnim.restart();
        }
    }
    onAnimProgressChanged: {
        if (!root.open && root.animProgress <= 0.001 && root.hoverOpened)
            root.hoverOpened = false;

    }
    visible: open || animProgress > 0.001
    color: "transparent"
    screen: (root.anchorItem && root.anchorItem.QsWindow && root.anchorItem.QsWindow.window) ? root.anchorItem.QsWindow.window.screen : null
    WlrLayershell.namespace: "quickshell-surface"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    SequentialAnimation {
        id: openAnim

        PauseAnimation {
            duration: root.animProgress <= 0.001 ? 18 : 0
        }

        NumberAnimation {
            target: root
            property: "animProgress"
            from: root.animProgress
            to: 1
            duration: 360
            easing.type: Easing.OutQuart
        }

    }

    NumberAnimation {
        id: closeAnim

        target: root
        property: "animProgress"
        from: root.animProgress
        to: 0
        duration: 280
        easing.type: Easing.InOutCubic
    }

    Connections {
        function onCloseBarPopups() {
            root.open = false;
        }

        target: Appearance
    }

    Timer {
        id: grabDelayTimer

        interval: 150
        onTriggered: {
            if (root.open && !root.hoverOpened)
                focusGrab.active = true;

        }
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    Item {
        id: outsideMaskItem

        anchors.fill: parent
    }

    HyprlandFocusGrab {
        id: focusGrab

        active: false
        windows: [root]
        onCleared: {
            root.lastClearedTime = Date.now();
            root.open = false;
        }
    }

    // Dismiss when clicking outside the card
    MouseArea {
        anchors.fill: parent
        onClicked: {
            root.lastClearedTime = Date.now();
            root.open = false;
        }
    }

    // Outer Frosted Liquid Glass Container
    GlassPanel {
        id: cardRect

        x: Math.round(root.cardX)
        y: Math.round(root.cardY)
        width: root.contentWidth
        height: root.contentHeight
        radius: Appearance.mediaIslandRadius
        baseColor: Theme.barBackground
        accentTint: root.mediaAccent
        active: false
        transformOrigin: Appearance.barIsBottom ? Item.Bottom : (Appearance.barIsRight ? Item.Right : (Appearance.barIsLeft ? Item.Left : Item.Top))
        scale: 0.92 + (0.08 * root.animProgress)
        opacity: root.animProgress

        HoverHandler {
            id: cardHover
        }

        // Lightweight strictly-rounded atmospheric tint (lets HyprGlass refract cleanly with zero corner bleed or blur lag)
        Rectangle {
            anchors.fill: parent
            radius: cardRect.radius
            z: -1

            gradient: Gradient {
                orientation: Gradient.Horizontal

                GradientStop {
                    position: 0
                    color: Theme.withAlpha(root.mediaAccent, (root.controller && root.controller.hasAlbumColors) ? 0.14 : 0.04)
                }

                GradientStop {
                    position: 0.55
                    color: Qt.tint(Qt.rgba(0.04, 0.06, 0.09, 0.28), Theme.withAlpha(root.mediaDominant, (root.controller && root.controller.hasAlbumColors) ? 0.12 : 0))
                }

                GradientStop {
                    position: 1
                    color: Qt.rgba(0.03, 0.05, 0.08, 0.24)
                }

            }

        }

        MouseArea {
            anchors.fill: parent
            propagateComposedEvents: true
            onClicked: function(mouse) {
                mouse.accepted = false;
            }
        }

        // Main Horizontal Layout: Left = Album Art Thumbnail, Right = Media Column
        Row {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 16
            z: 2
            opacity: Math.min(1, Math.max(0, (root.animProgress - 0.14) / 0.86))

            // 1. Album Artwork Thumbnail (Borderless look with crisp inner glass rim + corner source pip)
            Item {
                id: albumCoverBox

                width: 116
                height: 116
                anchors.verticalCenter: parent.verticalCenter
                scale: coverMouse.pressed ? 0.96 : (coverMouse.containsMouse ? 1.02 : 1)

                // Mask defining sharp rounded corners (Squircle 16px)
                Rectangle {
                    id: albumCoverMask

                    anchors.fill: parent
                    radius: 16
                    color: "black"
                    layer.enabled: true
                    visible: false
                }

                // Underlying fallback when no artwork is available
                Rectangle {
                    anchors.fill: parent
                    radius: 16
                    color: Qt.rgba(0.08, 0.11, 0.16, 0.72)
                    border.color: Qt.rgba(1, 1, 1, 0.16)
                    border.width: 1
                    visible: !coverImg.visible

                    Text {
                        anchors.centerIn: parent
                        text: "󰝚"
                        font.family: Icons.effectiveFont("󰝚")
                        font.pixelSize: Fonts.scale(38)
                        color: Theme.muted
                    }

                }

                // Album Artwork with anti-aliased rounded corner mask
                Image {
                    id: coverImg

                    anchors.fill: parent
                    source: root.controller ? root.controller.artUrl : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    visible: status === Image.Ready
                    layer.enabled: true

                    layer.effect: MultiEffect {
                        maskEnabled: true
                        maskSource: albumCoverMask
                    }

                }

                // Crisp pearlescent inner rim (matches Apple Music cards)
                Rectangle {
                    anchors.fill: parent
                    radius: 16
                    color: "transparent"
                    border.color: coverMouse.containsMouse ? Theme.withAlpha(root.mediaAccent, 0.75) : Qt.rgba(1, 1, 1, 0.18)
                    border.width: 1
                    z: 10
                }

                // Source App Corner Pip (Bottom-right of album cover — frees title column width)
                Rectangle {
                    id: appIconBg

                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.rightMargin: 6
                    anchors.bottomMargin: 6
                    width: 24
                    height: 24
                    radius: 8
                    clip: true
                    z: 14
                    color: Qt.rgba(0.06, 0.08, 0.12, 0.86)
                    border.color: Qt.rgba(1, 1, 1, 0.22)
                    border.width: 1

                    Image {
                        id: appIconImg

                        anchors.fill: parent
                        anchors.margins: 4
                        source: root.appIconSource
                        fillMode: Image.PreserveAspectFit
                        sourceSize.width: 48
                        sourceSize.height: 48
                        mipmap: true
                        smooth: true
                        asynchronous: true
                        visible: root.appIconSource !== "" && status === Image.Ready
                    }

                    Text {
                        anchors.centerIn: parent
                        text: root.appGlyph
                        font.family: Icons.effectiveFont(text)
                        font.pixelSize: Fonts.scale(13)
                        color: root.appGlyphColor
                        visible: !appIconImg.visible
                    }

                }

                // Play / Pause overlay glyph on hover
                Rectangle {
                    anchors.centerIn: parent
                    width: 40
                    height: 40
                    radius: 20
                    color: Qt.rgba(0, 0, 0, 0.56)
                    border.color: Qt.rgba(1, 1, 1, 0.22)
                    border.width: 1
                    visible: coverMouse.containsMouse
                    opacity: coverMouse.containsMouse ? 1 : 0
                    z: 12

                    Text {
                        anchors.centerIn: parent
                        text: root.controller && root.controller.isPlaying ? "󰏤" : "󰐊"
                        font.family: Icons.effectiveFont(text)
                        font.pixelSize: Fonts.scale(18)
                        color: Theme.bright_foreground
                    }

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 120
                        }

                    }

                }

                MouseArea {
                    id: coverMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    z: 15
                    onClicked: {
                        if (root.controller)
                            root.controller.togglePlay();

                    }
                }

                Behavior on scale {
                    NumberAnimation {
                        duration: 150
                        easing.type: Easing.OutCubic
                    }

                }

            }

            // 2. Right Side Column: Full-Width Title/Artist, Expanding Scrubber, Sculpted Transport Deck
            Column {
                id: rightMediaCol

                width: parent.width - albumCoverBox.width - parent.spacing
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10

                // --- TOP ROW: Uncluttered Full-Width Track Metadata ---
                Column {
                    width: parent.width
                    spacing: 2

                    Text {
                        width: parent.width
                        text: root.controller && root.controller.title ? root.controller.title : "No Media"
                        font.family: Fonts.uiFont
                        font.pixelSize: Fonts.scale(13.5)
                        font.weight: Fonts.weightBold
                        color: Theme.bright_foreground
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }

                    Text {
                        width: parent.width
                        text: root.controller && root.controller.artist ? root.controller.artist : "Unknown Artist"
                        font.family: Fonts.uiFont
                        font.pixelSize: Fonts.scale(11)
                        font.weight: Fonts.weightNormal
                        color: Qt.rgba(1, 1, 1, 0.64)
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }

                }

                // --- MIDDLE ROW: Expanding Apple-Style Glass Scrubber & Clean Timestamps ---
                Column {
                    width: parent.width
                    spacing: 4

                    Item {
                        id: progressGrooveArea

                        property real smoothProgress: root.controller ? root.controller.progress : 0
                        readonly property real curProgress: root.isDraggingSeek ? root.dragProgress : smoothProgress
                        readonly property bool interacting: seekMouse.containsMouse || root.isDraggingSeek
                        readonly property real barH: interacting ? 7 : 4.5

                        width: parent.width
                        height: 14

                        // Frosted glass track background
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width
                            height: progressGrooveArea.barH
                            radius: height / 2
                            color: Qt.rgba(1, 1, 1, progressGrooveArea.interacting ? 0.22 : 0.15)
                            clip: true

                            // Active luminous progress fill
                            Rectangle {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                width: Math.max(0, Math.min(parent.width, parent.width * progressGrooveArea.curProgress))
                                radius: height / 2

                                gradient: Gradient {
                                    orientation: Gradient.Horizontal

                                    GradientStop {
                                        position: 0
                                        color: Theme.withAlpha(root.mediaAccent, 0.78)
                                    }

                                    GradientStop {
                                        position: 1
                                        color: Qt.tint(Qt.rgba(1, 1, 1, 0.88), Theme.withAlpha(root.mediaAccent, 0.58))
                                    }

                                }

                            }

                            Behavior on height {
                                NumberAnimation {
                                    duration: 130
                                    easing.type: Easing.OutCubic
                                }

                            }

                        }

                        // Sleek capsule scrubber notch (replaces clunky target circle)
                        Rectangle {
                            id: scrubHead

                            anchors.verticalCenter: parent.verticalCenter
                            x: Math.max(0, Math.min(parent.width - width, parent.width * progressGrooveArea.curProgress - width / 2))
                            width: progressGrooveArea.interacting ? 5 : 3
                            height: progressGrooveArea.interacting ? 13 : 9
                            radius: width / 2
                            color: Qt.rgba(1, 1, 1, progressGrooveArea.interacting ? 0.98 : 0.78)

                            Behavior on width {
                                NumberAnimation {
                                    duration: 130
                                    easing.type: Easing.OutCubic
                                }

                            }

                            Behavior on height {
                                NumberAnimation {
                                    duration: 130
                                    easing.type: Easing.OutCubic
                                }

                            }

                        }

                        MouseArea {
                            id: seekMouse

                            function updateFromMouse(mouseX) {
                                var pct = Math.max(0, Math.min(1, mouseX / width));
                                root.dragProgress = pct;
                            }

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPressed: function(mouse) {
                                root.isDraggingSeek = true;
                                updateFromMouse(mouse.x);
                            }
                            onPositionChanged: function(mouse) {
                                if (root.isDraggingSeek)
                                    updateFromMouse(mouse.x);

                            }
                            onReleased: function(mouse) {
                                if (root.isDraggingSeek) {
                                    updateFromMouse(mouse.x);
                                    if (root.controller && root.controller.length > 0)
                                        root.controller.seekTo(root.dragProgress * root.controller.length);

                                    root.isDraggingSeek = false;
                                }
                            }
                        }

                        Behavior on smoothProgress {
                            enabled: root.open && !root.isDraggingSeek

                            NumberAnimation {
                                duration: 500
                                easing.type: Easing.Linear
                            }

                        }

                    }

                    // Elapsed & Total Timestamps
                    Item {
                        width: parent.width
                        height: 12

                        Text {
                            anchors.left: parent.left
                            text: root.controller ? root.controller.formatTime(root.isDraggingSeek ? (root.dragProgress * root.controller.length) : root.controller.position) : "00:00"
                            font.family: Fonts.monoFont
                            font.pixelSize: Fonts.scale(9.5)
                            color: Qt.rgba(1, 1, 1, 0.56)
                        }

                        Text {
                            anchors.right: parent.right
                            text: root.controller ? root.controller.formatTime(root.controller.length) : "00:00"
                            font.family: Fonts.monoFont
                            font.pixelSize: Fonts.scale(9.5)
                            color: Qt.rgba(1, 1, 1, 0.56)
                        }

                    }

                }

                // --- BOTTOM ROW: Sculpted Frosted Glass Transport Deck (Previous | Play/Pause | Next) ---
                Item {
                    width: parent.width
                    height: 36

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 14

                        // 1. Previous Button (Frosted Squircle Pill)
                        Item {
                            width: 38
                            height: 34
                            anchors.verticalCenter: parent.verticalCenter
                            scale: prevMouse.pressed ? 0.9 : (prevMouse.containsMouse ? 1.05 : 1)

                            Rectangle {
                                anchors.fill: parent
                                radius: 12
                                color: prevMouse.pressed ? Qt.rgba(1, 1, 1, 0.16) : (prevMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(1, 1, 1, 0.03))
                                border.color: prevMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(1, 1, 1, 0.08)
                                border.width: 1

                                Behavior on color {
                                    ColorAnimation {
                                        duration: 120
                                    }

                                }

                            }

                            Text {
                                anchors.centerIn: parent
                                text: "󰒮"
                                font.family: Icons.effectiveFont("󰒮")
                                font.pixelSize: Fonts.scale(16)
                                color: root.controller && root.controller.canGoPrevious ? (prevMouse.containsMouse ? Theme.bright_foreground : Theme.foreground) : Theme.muted

                                Behavior on color {
                                    ColorAnimation {
                                        duration: 120
                                    }

                                }

                            }

                            MouseArea {
                                id: prevMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (root.controller)
                                        root.controller.previous();

                                }
                            }

                            Behavior on scale {
                                NumberAnimation {
                                    duration: prevMouse.pressed ? 70 : 180
                                    easing.type: prevMouse.pressed ? Easing.OutQuad : Easing.OutBack
                                    easing.overshoot: 1.25
                                }

                            }

                        }

                        // 2. Central Play / Pause Sculpted Capsule
                        Item {
                            width: 52
                            height: 36
                            anchors.verticalCenter: parent.verticalCenter
                            scale: playMouse.pressed ? 0.92 : (playMouse.containsMouse ? 1.06 : 1)

                            Rectangle {
                                anchors.fill: parent
                                radius: 14
                                color: playMouse.pressed ? Qt.tint(Qt.rgba(1, 1, 1, 0.22), Theme.withAlpha(root.mediaAccent, 0.42)) : (playMouse.containsMouse ? Qt.tint(Qt.rgba(1, 1, 1, 0.18), Theme.withAlpha(root.mediaAccent, 0.36)) : Qt.tint(Qt.rgba(1, 1, 1, 0.12), Theme.withAlpha(root.mediaAccent, 0.28)))
                                border.color: playMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.34) : Qt.rgba(1, 1, 1, 0.2)
                                border.width: 1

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

                            Text {
                                anchors.centerIn: parent
                                text: root.controller && root.controller.isPlaying ? "󰏤" : "󰐊"
                                font.family: Icons.effectiveFont(text)
                                font.pixelSize: Fonts.scale(18)
                                color: Theme.bright_foreground
                            }

                            MouseArea {
                                id: playMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (root.controller)
                                        root.controller.togglePlay();

                                }
                            }

                            Behavior on scale {
                                NumberAnimation {
                                    duration: playMouse.pressed ? 70 : 200
                                    easing.type: playMouse.pressed ? Easing.OutQuad : Easing.OutBack
                                    easing.overshoot: 1.3
                                }

                            }

                        }

                        // 3. Next Button (Frosted Squircle Pill)
                        Item {
                            width: 38
                            height: 34
                            anchors.verticalCenter: parent.verticalCenter
                            scale: nextMouse.pressed ? 0.9 : (nextMouse.containsMouse ? 1.05 : 1)

                            Rectangle {
                                anchors.fill: parent
                                radius: 12
                                color: nextMouse.pressed ? Qt.rgba(1, 1, 1, 0.16) : (nextMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(1, 1, 1, 0.03))
                                border.color: nextMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(1, 1, 1, 0.08)
                                border.width: 1

                                Behavior on color {
                                    ColorAnimation {
                                        duration: 120
                                    }

                                }

                            }

                            Text {
                                anchors.centerIn: parent
                                text: "󰒭"
                                font.family: Icons.effectiveFont("󰒭")
                                font.pixelSize: Fonts.scale(16)
                                color: root.controller && root.controller.canGoNext ? (nextMouse.containsMouse ? Theme.bright_foreground : Theme.foreground) : Theme.muted

                                Behavior on color {
                                    ColorAnimation {
                                        duration: 120
                                    }

                                }

                            }

                            MouseArea {
                                id: nextMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (root.controller)
                                        root.controller.next();

                                }
                            }

                            Behavior on scale {
                                NumberAnimation {
                                    duration: nextMouse.pressed ? 70 : 180
                                    easing.type: nextMouse.pressed ? Easing.OutQuad : Easing.OutBack
                                    easing.overshoot: 1.25
                                }

                            }

                        }

                    }

                }

            }

        }

        transform: Translate {
            y: Appearance.barIsTop ? (-14 * (1 - root.animProgress)) : (Appearance.barIsBottom ? (14 * (1 - root.animProgress)) : 0)
            x: Appearance.barIsLeft ? (-14 * (1 - root.animProgress)) : (Appearance.barIsRight ? (14 * (1 - root.animProgress)) : 0)
        }

    }

    mask: Region {
        item: root.hoverOpened ? cardRect : outsideMaskItem
    }

    Behavior on mediaAccent {
        ColorAnimation {
            duration: 380
        }

    }

    Behavior on mediaSecondary {
        ColorAnimation {
            duration: 380
        }

    }

    Behavior on mediaDominant {
        ColorAnimation {
            duration: 380
        }

    }

}
