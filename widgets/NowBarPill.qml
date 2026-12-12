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
    readonly property string trackTitle: (rawArtist.length > 0 && songTitle !== rawArtist) ? (songTitle + "  ·  " + rawArtist) : songTitle
    readonly property real trackProgress: root.effectiveController ? Math.max(0, Math.min(1, root.effectiveController.progress || 0)) : 0
    readonly property bool isVertical: Appearance.barIsVertical
    property color mediaAccent: (root.effectiveController && root.effectiveController.hasAlbumColors) ? root.effectiveController.albumAccent : Theme.accent
    property color mediaSecondary: (root.effectiveController && root.effectiveController.hasAlbumColors) ? root.effectiveController.albumSecondary : Theme.foreground
    property color mediaDominant: (root.effectiveController && root.effectiveController.hasAlbumColors) ? root.effectiveController.albumDominant : Theme.barDominant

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

    implicitHeight: root.isVertical ? (pillActive ? 54 : 0) : (pillActive ? Appearance.mediaPillHeight : 0)
    implicitWidth: root.isVertical ? (pillActive ? Math.max(28, Appearance.barThickness - 10) : 0) : (pillActive ? Math.min(278, Math.max(158, titleMeasure.implicitWidth + 104)) : 0)
    height: implicitHeight
    width: implicitWidth
    visible: (width > 0 && height > 0) || opacity > 0
    opacity: pillActive ? 1 : 0
    scale: pillActive ? 1 : 0.88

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
            if (!mediaPopup.open && !root.isPlaying)
                root.graceActive = false;

        }

        target: mediaPopup
    }

    // Measure preferred text span cleanly for fluid pill width
    Text {
        id: titleMeasure

        text: root.trackTitle
        font.family: Fonts.uiFont
        font.pixelSize: Fonts.scale(10.5)
        font.weight: Fonts.weightDemiBold
        visible: false
    }

    // Outer Sculpted Mornye Liquid Glass Capsule
    Rectangle {
        id: pillBg

        readonly property int pillRadius: root.isVertical ? 10 : Math.round(height / 2)

        readonly property bool isPillHovered: pillMouse.containsMouse || artMouse.containsMouse

        anchors.fill: parent
        radius: pillRadius
        clip: true
        antialiasing: true
        scale: pillMouse.pressed ? 0.965 : (isPillHovered ? 1.025 : 1)
        transformOrigin: Item.Center

        gradient: Gradient {
            GradientStop {
                position: 0
                color: Qt.tint(Qt.rgba(1, 1, 1, mediaPopup.open ? 0.16 : (pillBg.isPillHovered ? 0.13 : 0.09)), Theme.withAlpha(root.mediaAccent, root.isPlaying ? 0.22 : 0.12))
            }

            GradientStop {
                position: 0.45
                color: Qt.tint(Qt.rgba(0.06, 0.08, 0.12, mediaPopup.open ? 0.72 : 0.58), Theme.withAlpha(root.mediaDominant, (root.effectiveController && root.effectiveController.hasAlbumColors) ? 0.24 : 0.10))
            }

            GradientStop {
                position: 1
                color: Qt.tint(Qt.rgba(0.04, 0.06, 0.09, 0.66), Theme.withAlpha(root.mediaAccent, root.isPlaying ? 0.16 : 0.08))
            }
        }

        border.color: mediaPopup.open ? Theme.withAlpha(root.mediaAccent, 0.72) : (pillBg.isPillHovered ? Theme.withAlpha(root.mediaAccent, 0.54) : (root.isPlaying ? Theme.withAlpha(root.mediaAccent, 0.42) : Theme.withAlpha(Theme.glassBorderColor, 0.24)))
        border.width: 1

        // Ambient album aura bleeding softly behind the thumbnail
        Rectangle {
            visible: !root.isVertical && root.isPlaying
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: Math.min(parent.width * 0.55, 110)
            radius: pillBg.pillRadius

            gradient: Gradient {
                orientation: Gradient.Horizontal

                GradientStop {
                    position: 0
                    color: Theme.withAlpha(root.mediaAccent, 0.24)
                }

                GradientStop {
                    position: 1
                    color: "transparent"
                }
            }
        }

        // Feathered top specular rim highlight
        Rectangle {
            visible: parent.width > 24
            x: Math.max(8, Math.round(pillBg.pillRadius * 0.75))
            y: 1
            width: Math.max(0, parent.width - (x * 2))
            height: 1

            gradient: Gradient {
                orientation: Gradient.Horizontal

                GradientStop {
                    position: 0
                    color: "transparent"
                }

                GradientStop {
                    position: 0.25
                    color: Qt.rgba(1, 1, 1, 0.28)
                }

                GradientStop {
                    position: 0.5
                    color: Qt.rgba(1, 1, 1, 0.44)
                }

                GradientStop {
                    position: 0.75
                    color: Qt.rgba(1, 1, 1, 0.28)
                }

                GradientStop {
                    position: 1
                    color: "transparent"
                }
            }
        }

        // Content wrapper with dynamic opacity during pill width collapse
        Item {
            anchors.fill: parent
            opacity: root.isVertical ? (root.height > 20 ? 1 : 0) : Math.max(0, Math.min(1, (root.width - 45) / 35))

            // ── 1. Squircle Album Art Badge + Hover Play/Pause Overlay ────────
            Item {
                id: miniArtBox

                width: root.isVertical ? 20 : 22
                height: root.isVertical ? 20 : 22
                x: root.isVertical ? Math.round((parent.width - width) / 2) : 4
                y: root.isVertical ? 4 : Math.round((parent.height - height) / 2)

                Rectangle {
                    id: miniArtBg

                    anchors.fill: parent
                    radius: root.isVertical ? 6 : Math.round(height / 2)
                    color: Theme.dark_background
                    border.width: 1
                    border.color: Theme.withAlpha(root.mediaAccent, root.isPlaying ? 0.62 : 0.28)

                    Text {
                        anchors.centerIn: parent
                        text: "󰝚"
                        font.family: Icons.effectiveFont("󰝚")
                        font.pixelSize: Fonts.scale(11)
                        color: root.mediaAccent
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
                        anchors.margins: 1
                        source: root.effectiveController ? root.effectiveController.artUrl : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        visible: status === Image.Ready
                        sourceSize.width: 44
                        sourceSize.height: 44
                        mipmap: true
                        smooth: true
                        opacity: root.isPlaying ? 1 : 0.72
                        layer.enabled: true

                        layer.effect: MultiEffect {
                            maskEnabled: true
                            maskSource: miniArtMask
                        }
                    }

                    // Direct hover Play/Pause control right on the artwork badge
                    Rectangle {
                        anchors.fill: parent
                        radius: miniArtBg.radius
                        color: Qt.rgba(0, 0, 0, 0.56)
                        visible: artMouse.containsMouse
                        z: 3

                        Text {
                            anchors.centerIn: parent
                            text: root.isPlaying ? "󰏤" : "󰐊"
                            font.family: Icons.effectiveFont(text)
                            font.pixelSize: Fonts.scale(11)
                            color: Theme.bright_foreground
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

            // ── 2. Song Title First + Dimmed Artist (Never Cramped) ───────────
            Item {
                id: textStage

                visible: !root.isVertical
                x: miniArtBox.x + miniArtBox.width + 8
                width: Math.max(0, visualizerStage.x - x - 6)
                height: parent.height

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    spacing: 5
                    clip: true

                    Text {
                        id: songText

                        readonly property real maxSongW: artistText.visible ? Math.min(implicitWidth, Math.max(76, parent.width * 0.64)) : parent.width

                        width: maxSongW
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.songTitle
                        font.family: Fonts.uiFont
                        font.pixelSize: Fonts.scale(10.5)
                        font.weight: Fonts.weightDemiBold
                        color: root.isPlaying ? Theme.bright_foreground : Theme.foreground
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }

                    Text {
                        id: artistText

                        visible: root.rawArtist.length > 0 && root.songTitle !== root.rawArtist && (parent.width - songText.width) > 36
                        width: Math.max(0, parent.width - songText.width - 5)
                        anchors.verticalCenter: parent.verticalCenter
                        text: "· " + root.rawArtist
                        font.family: Fonts.uiFont
                        font.pixelSize: Fonts.scale(10)
                        font.weight: Fonts.weightNormal
                        color: Theme.withAlpha(Theme.bright_foreground, root.isPlaying ? 0.62 : 0.45)
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }
                }
            }

            // ── 3. Vibing Kitty & Smooth Wave Stage ──────────────────────────
            VibingKittyWave {
                id: visualizerStage

                mode: root.isVertical ? "vertical" : "pill"
                playing: root.isPlaying
                audioSync: root.audioSync
                accentColor: root.mediaAccent
                secondaryColor: root.mediaSecondary
                activeVisible: root.visible && root.pillActive && Appearance.barVisible
                pausedTransition: Appearance.barTransitioning
                width: root.isVertical ? 24 : 50
                height: root.isVertical ? 15 : 22
                x: root.isVertical ? Math.round((parent.width - width) / 2) : Math.round(parent.width - width - 7)
                y: root.isVertical ? Math.round(parent.height - height - 4) : Math.round((parent.height - height) / 2)
                visible: root.pillActive
            }
        }

        // Subtle live track progress hairline along bottom edge of capsule
        Rectangle {
            visible: !root.isVertical && root.trackProgress > 0.005 && parent.width > 40
            x: Math.max(10, Math.round(pillBg.pillRadius * 0.78))
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 1
            height: 1.5
            radius: 0.75
            width: Math.max(0, (parent.width - (x * 2)) * root.trackProgress)
            color: Theme.withAlpha(root.mediaAccent, root.isPlaying ? 0.85 : 0.42)

            Behavior on width {
                NumberAnimation {
                    duration: 240
                    easing.type: Easing.OutCubic
                }
            }
        }

        MouseArea {
            id: pillMouse

            z: -1
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: function(mouse) {
                if (mouse.button === Qt.LeftButton) {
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

        Behavior on border.color {
            ColorAnimation {
                duration: Appearance.animDurationNormal
            }
        }

        Behavior on scale {
            NumberAnimation {
                duration: pillMouse.pressed ? 70 : 180
                easing.type: pillMouse.pressed ? Easing.OutQuad : Easing.OutBack
                easing.overshoot: pillMouse.pressed ? 1 : 1.25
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

    Behavior on implicitWidth {
        enabled: !Appearance.barTransitioning

        NumberAnimation {
            duration: 320
            easing.type: Easing.OutBack
            easing.overshoot: 1.15
        }
    }

    Behavior on implicitHeight {
        enabled: !Appearance.barTransitioning

        NumberAnimation {
            duration: 320
            easing.type: Easing.OutBack
            easing.overshoot: 1.15
        }
    }

    Behavior on opacity {
        NumberAnimation {
            duration: 240
            easing.type: Easing.OutCubic
        }
    }

    Behavior on scale {
        NumberAnimation {
            duration: 300
            easing.type: Easing.OutBack
            easing.overshoot: 1.14
        }
    }
}
