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
        return Appearance.computeBarPopupPos(root.anchorItem, root.contentWidth, root.contentHeight, Appearance.popupMargin, root.width, root.height);
    }
    readonly property point cardPos: popupPos
    readonly property real cardX: popupPos.x
    readonly property real cardY: popupPos.y
    readonly property point popupOrigin: {
        var _ = root.open;
        var _e = Appearance.barEdge;
        return Appearance.computeBarPopupOrigin(root.anchorItem, root.cardX, root.cardY, root.contentWidth, root.contentHeight, root.width, root.height);
    }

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
        Appearance.lastBarPopupAt = Date.now();
        if (root.open) {
            Appearance.activeBarPopup = root;
            Appearance.closeOtherBarPopups(root);
            closeAnim.stop();
            openAnim.restart();
            grabDelayTimer.restart();
        } else {
            if (Appearance.activeBarPopup === root)
                Appearance.activeBarPopup = null;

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

    NumberAnimation {
        id: openAnim

        target: root
        property: "animProgress"
        from: root.animProgress
        to: 1
        duration: 150
        easing.type: Easing.OutCubic
    }

    NumberAnimation {
        id: closeAnim

        target: root
        property: "animProgress"
        from: root.animProgress
        to: 0
        duration: 110
        easing.type: Easing.OutCubic
    }

    Connections {
        function onCloseBarPopups() {
            root.open = false;
        }

        function onCloseOtherBarPopups(source) {
            if (source !== root && (root.open || root.animProgress > 0.001)) {
                grabDelayTimer.stop();
                focusGrab.active = false;
                openAnim.stop();
                closeAnim.stop();
                root.hoverOpened = false;
                root.animProgress = 0;
                root.open = false;
            }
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

    // Outer Frosted Liquid Glass Container (Matches Control Center GlassPanel)
    GlassPanel {
        id: cardRect

        x: Math.round(root.cardX)
        y: Math.round(root.cardY)
        width: root.contentWidth
        height: root.contentHeight
        radius: Appearance.mediaIslandRadius
        baseColor: Theme.barBackground
        accentTint: Theme.accent
        active: false
        opacity: root.animProgress
        transform: [
            Scale {
                origin.x: root.popupOrigin.x
                origin.y: root.popupOrigin.y
                xScale: 0.9 + (0.1 * root.animProgress)
                yScale: 0.9 + (0.1 * root.animProgress)
            },
            Translate {
                y: Appearance.barIsTop ? (-8 * (1 - root.animProgress)) : (Appearance.barIsBottom ? (8 * (1 - root.animProgress)) : 0)
                x: Appearance.barIsLeft ? (-8 * (1 - root.animProgress)) : (Appearance.barIsRight ? (8 * (1 - root.animProgress)) : 0)
            }
        ]

        HoverHandler {
            id: cardHover
        }

        MouseArea {
            anchors.fill: parent
            propagateComposedEvents: true
            onClicked: function(mouse) {
                mouse.accepted = false;
            }
        }

        // Main Horizontal Layout: Left = Borderless Album Art, Right = Media Column (Tight Control Center Padding)
        Row {
            anchors.fill: parent
            anchors.margins: Appearance.popupPadding
            spacing: Appearance.popupPadding
            z: 2
            opacity: root.animProgress

            // 1. Clean Borderless Album Artwork Thumbnail
            Item {
                id: albumCoverBox

                width: 96
                height: 96
                anchors.verticalCenter: parent.verticalCenter
                scale: coverMouse.pressed ? 0.97 : (coverMouse.containsMouse ? 1.02 : 1)

                // Mask defining crisp rounded corners matching Control Center inner cards
                Rectangle {
                    id: albumCoverMask

                    anchors.fill: parent
                    radius: Appearance.radiusLarge
                    color: "black"
                    layer.enabled: true
                    visible: false
                }

                // Subtle neutral backing when no artwork is available (no border)
                Rectangle {
                    anchors.fill: parent
                    radius: Appearance.radiusLarge
                    color: Qt.rgba(1, 1, 1, 0.05)
                    visible: !coverImg.visible

                    Text {
                        anchors.centerIn: parent
                        text: "󰝚"
                        font.family: Icons.effectiveFont("󰝚")
                        font.pixelSize: Fonts.scale(30)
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

                // Bare source app icon overlay if available (zero bordered box)
                Image {
                    id: appIconImg

                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.rightMargin: 5
                    anchors.bottomMargin: 5
                    width: 16
                    height: 16
                    source: root.appIconSource
                    fillMode: Image.PreserveAspectFit
                    sourceSize.width: 32
                    sourceSize.height: 32
                    mipmap: true
                    smooth: true
                    asynchronous: true
                    visible: root.appIconSource !== "" && status === Image.Ready
                    z: 10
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
                spacing: 7

                // --- TOP ROW: Uncluttered Full-Width Track Metadata ---
                Column {
                    width: parent.width
                    spacing: 2

                    LyricProgressText {
                        width: parent.width
                        height: Fonts.scale(18)
                        text: root.controller && root.controller.title ? root.controller.title : "No Media"
                        fontFamily: Fonts.uiFont
                        pixelSize: Fonts.scale(13.5)
                        fontWeight: Fonts.weightBold
                        letterSpacing: 0.1
                        progress: root.isDraggingSeek ? root.dragProgress : (root.controller ? root.controller.progress : 0)
                        playing: !!(root.controller && root.controller.isPlaying)
                        baseColor: Theme.bright_foreground
                        unplayedColor: Theme.bright_foreground
                        themeColor: Theme.accent
                        posterColor: root.mediaAccent
                        hasPosterColor: !!(root.controller && root.controller.hasAlbumColors)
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

                        // Frosted track groove
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width
                            height: progressGrooveArea.interacting ? 5.5 : 3.5
                            radius: height / 2
                            color: Qt.rgba(1, 1, 1, progressGrooveArea.interacting ? 0.2 : 0.14)
                            clip: true

                            // Harmonized Theme + Poster active fill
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
                                        color: Theme.accent
                                    }

                                    GradientStop {
                                        position: 1
                                        color: (root.controller && root.controller.hasAlbumColors) ? Qt.lighter(root.mediaAccent, 1.15) : Theme.accent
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

                        VelocityDragBubble {
                            active: root.isDraggingSeek
                            anchorCenterX: scrubHead.x + (scrubHead.width / 2)
                            parentWidth: progressGrooveArea.width
                            accentColor: root.mediaAccent
                            text: root.controller ? root.controller.formatTime(root.dragProgress * root.controller.length) : "00:00"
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

                // --- BOTTOM ROW: Clean Borderless Transport Icons (Zero boxes or glowing borders) ---
                Item {
                    width: parent.width
                    height: 28

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 24

                        // 1. Previous Icon
                        Item {
                            width: 30
                            height: 28
                            anchors.verticalCenter: parent.verticalCenter
                            scale: prevMouse.pressed ? 0.88 : (prevMouse.containsMouse ? 1.12 : 1)

                            Text {
                                anchors.centerIn: parent
                                text: "󰒮"
                                font.family: Icons.effectiveFont("󰒮")
                                font.pixelSize: Fonts.scale(17)
                                color: root.controller && root.controller.canGoPrevious ? (prevMouse.containsMouse ? Theme.bright_foreground : Theme.foreground) : Theme.muted

                                Behavior on color {
                                    ColorAnimation {
                                        duration: 140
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
                                    easing.type: Easing.OutCubic
                                }

                            }

                        }

                        // 2. Central Play / Pause Pure Icon (No border, no backing box)
                        Item {
                            width: 34
                            height: 28
                            anchors.verticalCenter: parent.verticalCenter
                            scale: playMouse.pressed ? 0.88 : (playMouse.containsMouse ? 1.14 : 1)

                            Text {
                                anchors.centerIn: parent
                                text: root.controller && root.controller.isPlaying ? "󰏤" : "󰐊"
                                font.family: Icons.effectiveFont(text)
                                font.pixelSize: Fonts.scale(22)
                                color: playMouse.containsMouse ? Theme.bright_foreground : ((root.controller && root.controller.isPlaying) ? Theme.accent : Theme.bright_foreground)

                                Behavior on color {
                                    ColorAnimation {
                                        duration: 140
                                    }

                                }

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
                                    duration: playMouse.pressed ? 70 : 180
                                    easing.type: Easing.OutCubic
                                }

                            }

                        }

                        // 3. Next Icon
                        Item {
                            width: 30
                            height: 28
                            anchors.verticalCenter: parent.verticalCenter
                            scale: nextMouse.pressed ? 0.88 : (nextMouse.containsMouse ? 1.12 : 1)

                            Text {
                                anchors.centerIn: parent
                                text: "󰒭"
                                font.family: Icons.effectiveFont("󰒭")
                                font.pixelSize: Fonts.scale(17)
                                color: root.controller && root.controller.canGoNext ? (nextMouse.containsMouse ? Theme.bright_foreground : Theme.foreground) : Theme.muted

                                Behavior on color {
                                    ColorAnimation {
                                        duration: 140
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
                                    easing.type: Easing.OutCubic
                                }

                            }

                        }

                    }

                }

            }

        }

    }

    mask: Region {
        item: (root.open && !root.hoverOpened) ? outsideMaskItem : cardRect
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
