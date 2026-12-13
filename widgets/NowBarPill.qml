import "../components"
import "../services"
import "../theme"
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io

Item {
    id: root

    property MediaController controller: null
    property AudioService audioService: null
    property AudioSyncService audioSync: null
    property alias popup: mediaPopup
    readonly property MediaController effectiveController: root.controller ? root.controller : fallbackCtrlLoader.item
    readonly property bool hasMedia: effectiveController ? effectiveController.hasMedia : false
    readonly property bool isPlaying: effectiveController ? effectiveController.isPlaying : false
    property bool graceActive: false
    readonly property bool pillActive: (root.effectiveController && root.effectiveController.hasMedia) && (root.isPlaying || root.graceActive || mediaPopup.open)
    readonly property string rawTitle: root.effectiveController ? String(root.effectiveController.title || "").trim() : ""
    readonly property string rawArtist: {
        if (!root.effectiveController)
            return "";

        var a = String(root.effectiveController.artist || "").trim();
        return (a === "Unknown Artist") ? "" : a;
    }
    readonly property string songTitle: (rawTitle && rawTitle !== "Unknown Title") ? rawTitle : (rawArtist || "Music")
    readonly property real trackProgress: root.effectiveController ? Math.max(0, Math.min(1, root.effectiveController.progress || 0)) : 0
    readonly property bool isVertical: Appearance.barIsVertical
    readonly property bool isBarHovered: pillHover.hovered || artMouse.containsMouse
    readonly property real desiredTextWidth: Math.min(210, Math.max(36, Math.ceil(songMeasure.implicitWidth) + 4))
    readonly property int artSize: root.isVertical ? 20 : 18
    readonly property int baseHorizWidth: Math.round(6 + artSize + 6 + desiredTextWidth + 6)
    property color mediaAccent: (root.effectiveController && root.effectiveController.hasAlbumColors) ? root.effectiveController.albumAccent : Theme.accent
    property color mediaSecondary: (root.effectiveController && root.effectiveController.hasAlbumColors) ? root.effectiveController.albumSecondary : Theme.foreground
    property color mediaDominant: (root.effectiveController && root.effectiveController.hasAlbumColors) ? root.effectiveController.albumDominant : Theme.barDominant

    function syncHoverState() {
        var hoveringBar = root.isBarHovered;
        var hoveringPopup = mediaPopup.popupHovered || mediaPopup.isDraggingSeek;
        if (hoveringBar || hoveringPopup) {
            hoverCloseTimer.stop();
            if (hoveringBar && root.pillActive && !mediaPopup.open) {
                if (!hoverOpenTimer.running)
                    hoverOpenTimer.restart();

            }
        } else {
            hoverOpenTimer.stop();
            if (mediaPopup.open && mediaPopup.hoverOpened)
                hoverCloseTimer.restart();

        }
    }

    onIsBarHoveredChanged: root.syncHoverState()
    onIsPlayingChanged: {
        if (root.isPlaying) {
            pauseGraceTimer.stop();
            root.graceActive = false;
        } else if (root.effectiveController && root.effectiveController.hasMedia) {
            root.graceActive = true;
            pauseGraceTimer.restart();
        } else {
            pauseGraceTimer.stop();
            root.graceActive = false;
        }
    }
    // 24px inside 30px bar gives clean 3px breathing space top/bottom so pill never touches bar edges
    implicitHeight: root.isVertical ? (pillActive ? Math.max(28, Appearance.barThickness - 10) : 0) : (pillActive ? Appearance.barButtonHeight : 0)
    implicitWidth: root.isVertical ? (pillActive ? Math.max(28, Appearance.barThickness - 10) : 0) : (pillActive ? Math.min(264, baseHorizWidth) : 0)
    height: implicitHeight
    width: implicitWidth
    visible: (width > 0 && height > 0) || opacity > 0
    opacity: pillActive ? 1 : 0
    scale: pillActive ? 1 : 0.88

    Timer {
        id: hoverOpenTimer

        interval: (Date.now() - Appearance.lastBarPopupAt < 450) ? 25 : 80
        repeat: false
        onTriggered: {
            if (root.isBarHovered && root.pillActive && !mediaPopup.open) {
                mediaPopup.hoverOpened = true;
                mediaPopup.open = true;
            }
        }
    }

    Timer {
        id: hoverCloseTimer

        interval: 1300
        repeat: false
        onTriggered: {
            if (mediaPopup.open && mediaPopup.hoverOpened && !root.isBarHovered && !mediaPopup.popupHovered && !mediaPopup.isDraggingSeek)
                mediaPopup.open = false;

        }
    }

    Timer {
        id: pauseGraceTimer

        interval: 6000
        repeat: false
        onTriggered: {
            if (!root.isPlaying && !mediaPopup.open)
                root.graceActive = false;

        }
    }

    Connections {
        function onOpenChanged() {
            if (!mediaPopup.open) {
                hoverCloseTimer.stop();
                if (!root.isPlaying)
                    root.graceActive = false;

            }
        }

        function onPopupHoveredChanged() {
            root.syncHoverState();
        }

        function onIsDraggingSeekChanged() {
            root.syncHoverState();
        }

        target: mediaPopup
    }

    Text {
        id: songMeasure

        visible: false
        text: root.songTitle
        font.family: Fonts.uiFont
        font.pixelSize: Fonts.sizeRegular
        font.weight: Font.Medium
        font.letterSpacing: 0.15
    }

    // Borderless seamless bar media slot matching native BarButton geometry
    Rectangle {
        id: pillBg

        readonly property int pillRadius: Appearance.buttonRadius > 0 ? (root.isVertical ? Appearance.radiusSmall : Appearance.buttonRadius) : 8

        anchors.fill: parent
        radius: pillRadius
        clip: false
        antialiasing: true
        scale: 1
        transformOrigin: Item.Center
        color: "transparent"
        border.color: "transparent"
        border.width: 0

        HoverHandler {
            id: pillHover
        }

        // Content Layer
        Item {
            anchors.fill: parent
            opacity: root.isVertical ? (root.height > 20 ? 1 : 0) : Math.max(0, Math.min(1, (root.width - 32) / 24))

            // 1. Borderless Rounded Album Art Thumbnail
            Item {
                id: miniArtBox

                width: root.artSize
                height: root.artSize
                x: root.isVertical ? Math.round((parent.width - width) / 2) : 6
                y: Math.round((parent.height - height) / 2)

                Rectangle {
                    id: miniArtBg

                    anchors.fill: parent
                    radius: 5
                    color: "transparent"
                    border.width: 0
                    border.color: "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "󰝚"
                        font.family: Icons.effectiveFont("󰝚")
                        font.pixelSize: Fonts.scale(11)
                        color: root.isPlaying ? Theme.bright_foreground : Theme.foreground
                        opacity: root.isPlaying ? 1 : 0.72
                        visible: !miniArt.visible
                    }

                    Rectangle {
                        id: miniArtMask

                        anchors.fill: parent
                        radius: miniArtBg.radius
                        color: "black"
                        layer.enabled: true
                        visible: false
                    }

                    Image {
                        id: miniArt

                        anchors.fill: parent
                        source: root.effectiveController ? root.effectiveController.artUrl : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        visible: status === Image.Ready
                        sourceSize.width: 40
                        sourceSize.height: 40
                        mipmap: true
                        smooth: true
                        opacity: root.isPlaying ? 1 : 0.58
                        layer.enabled: true

                        Behavior on opacity {
                            NumberAnimation {
                                duration: 260
                                easing.type: Easing.OutCubic
                            }

                        }

                        layer.effect: MultiEffect {
                            maskEnabled: true
                            maskSource: miniArtMask
                        }

                    }

                    MouseArea {
                        id: artMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.effectiveController)
                                root.effectiveController.togglePlay();

                        }
                    }

                }

            }

            // 2. Crisp Song Title Only (Soft glyph glow when playing, normal calm bar text when paused)
            Item {
                id: textStage

                visible: !root.isVertical
                x: miniArtBox.x + miniArtBox.width + 6
                width: Math.max(0, parent.width - x - 6)
                height: parent.height

                // Pure glyph-shaped luminous aura when song is playing (zero background box)
                Text {
                    id: songGlow

                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    text: root.songTitle
                    font.family: Fonts.uiFont
                    font.pixelSize: Fonts.sizeRegular
                    font.weight: Font.Medium
                    font.letterSpacing: 0.15
                    color: Theme.accent
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    opacity: root.isPlaying ? (root.isBarHovered || mediaPopup.open ? 0.92 : 0.65) : 0
                    visible: opacity > 0.01
                    layer.enabled: true

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 280
                            easing.type: Easing.OutCubic
                        }

                    }

                    layer.effect: MultiEffect {
                        blurEnabled: true
                        blur: 0.65
                        blurMax: 12
                    }

                }

                Text {
                    id: songText

                    width: parent.width
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.songTitle
                    font.family: Fonts.uiFont
                    font.pixelSize: Fonts.sizeRegular
                    font.weight: Font.Medium
                    font.letterSpacing: 0.15
                    color: root.isPlaying ? Theme.bright_foreground : Theme.foreground
                    opacity: root.isPlaying ? 1 : 0.78
                    elide: Text.ElideRight
                    maximumLineCount: 1

                    Behavior on color {
                        ColorAnimation {
                            duration: 240
                            easing.type: Easing.OutCubic
                        }

                    }

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 260
                            easing.type: Easing.OutCubic
                        }

                    }

                }

            }

        }

        // Bottom live track progress hairline (only when actively playing)
        Rectangle {
            visible: !root.isVertical && root.trackProgress > 0.005 && parent.width > 40 && opacity > 0.01
            opacity: root.isPlaying ? 1 : 0
            x: 6
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 2
            height: 1.5
            radius: 0.75
            width: Math.max(0, (parent.width - 12) * root.trackProgress)
            color: Theme.withAlpha(Theme.accent, 0.72)

            Behavior on opacity {
                NumberAnimation {
                    duration: 240
                    easing.type: Easing.OutCubic
                }

            }

            Behavior on width {
                NumberAnimation {
                    duration: 500
                    easing.type: Easing.Linear
                }

            }

        }

        MouseArea {
            id: pillMouse

            z: -1
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: function(mouse) {
                if (mouse.button === Qt.LeftButton) {
                    hoverOpenTimer.stop();
                    hoverCloseTimer.stop();
                    mediaPopup.toggle();
                } else if (mouse.button === Qt.MiddleButton) {
                    if (root.effectiveController)
                        root.effectiveController.togglePlay();

                } else if (mouse.button === Qt.RightButton) {
                    if (root.effectiveController)
                        root.effectiveController.next();

                }
            }
            onWheel: function(event) {
                if (!root.effectiveController)
                    return ;

                if (event.angleDelta.y > 0)
                    root.effectiveController.next();
                else if (event.angleDelta.y < 0)
                    root.effectiveController.previous();
            }
        }

        Behavior on color {
            ColorAnimation {
                duration: 240
                easing.type: Easing.OutCubic
            }

        }

        Behavior on scale {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }

        }

    }

    // IPC Interface for toggling media island popup
    IpcHandler {
        function toggle() : string {
            mediaPopup.toggle();
            return "ok";
        }

        function open() : string {
            mediaPopup.open = true;
            return "ok";
        }

        function close() : string {
            mediaPopup.open = false;
            return "ok";
        }

        target: "media"
    }

    // Expanded Aqua Dynamics / Dynamic Island Media Card
    MediaIslandPopup {
        id: mediaPopup

        anchorItem: root
        anchorWindow: root.QsWindow ? root.QsWindow.window : null
        controller: root.effectiveController
        audioService: root.audioService
        audioSync: root.audioSync
    }

    Loader {
        id: fallbackCtrlLoader

        active: root.controller === null

        sourceComponent: MediaController {
        }

    }

    Behavior on mediaAccent {
        ColorAnimation {
            duration: 360
        }

    }

    Behavior on mediaSecondary {
        ColorAnimation {
            duration: 360
        }

    }

    Behavior on mediaDominant {
        ColorAnimation {
            duration: 360
        }

    }

    Behavior on implicitWidth {
        enabled: !Appearance.barTransitioning

        NumberAnimation {
            duration: 280
            easing.type: Easing.OutCubic
        }

    }

    Behavior on implicitHeight {
        enabled: !Appearance.barTransitioning

        NumberAnimation {
            duration: 280
            easing.type: Easing.OutCubic
        }

    }

    Behavior on opacity {
        NumberAnimation {
            duration: 220
            easing.type: Easing.OutCubic
        }

    }

    Behavior on scale {
        NumberAnimation {
            duration: 260
            easing.type: Easing.OutBack
            easing.overshoot: 1.12
        }

    }

}
