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
    readonly property bool hasDistinctArtist: rawArtist.length > 0 && songTitle !== rawArtist
    readonly property real trackProgress: root.effectiveController ? Math.max(0, Math.min(1, root.effectiveController.progress || 0)) : 0
    readonly property bool isVertical: Appearance.barIsVertical
    readonly property bool hoverExpanded: !root.isVertical && root.pillActive && pillHover.hovered
    readonly property real rawBeatBoost: (root.isPlaying && root.audioSync && root.audioSync.hasSignal) ? Math.min(1, root.audioSync.bass * 0.65 + root.audioSync.beat * 0.35) : 0
    property real beatBoost: rawBeatBoost
    readonly property real desiredTextWidth: {
        var sW = songMeasure.implicitWidth;
        var aW = hasDistinctArtist ? (artistMeasure.implicitWidth + 5) : 0;
        var total = sW + aW;
        return Math.min(200, Math.max(44, total));
    }
    readonly property int artSize: root.isVertical ? 20 : 18
    readonly property int controlsW: hoverExpanded ? 60 : 0
    readonly property int baseHorizWidth: Math.round(4 + artSize + 7 + desiredTextWidth + 8)
    property color mediaAccent: (root.effectiveController && root.effectiveController.hasAlbumColors) ? root.effectiveController.albumAccent : Theme.accent
    property color mediaSecondary: (root.effectiveController && root.effectiveController.hasAlbumColors) ? root.effectiveController.albumSecondary : Theme.foreground
    property color mediaDominant: (root.effectiveController && root.effectiveController.hasAlbumColors) ? root.effectiveController.albumDominant : Theme.barDominant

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
    implicitHeight: root.isVertical ? (pillActive ? Math.max(28, Appearance.barThickness - 10) : 0) : (pillActive ? Math.max(22, Appearance.mediaPillHeight - 4) : 0)
    implicitWidth: root.isVertical ? (pillActive ? Math.max(28, Appearance.barThickness - 10) : 0) : (pillActive ? Math.min(310, baseHorizWidth + controlsW) : 0)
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

    Text {
        id: songMeasure

        visible: false
        text: root.songTitle
        font.family: Fonts.uiFont
        font.pixelSize: Fonts.scale(10)
        font.weight: Fonts.weightDemiBold
    }

    Text {
        id: artistMeasure

        visible: false
        text: root.hasDistinctArtist ? ("· " + root.rawArtist) : ""
        font.family: Fonts.uiFont
        font.pixelSize: Fonts.scale(9.5)
        font.weight: Fonts.weightNormal
    }

    // Outer Sculpted Squircle Dynamic Island Capsule
    Rectangle {
        id: pillBg

        readonly property int pillRadius: root.isVertical ? 9 : 9

        anchors.fill: parent
        radius: pillRadius
        clip: true
        antialiasing: true
        scale: pillMouse.pressed ? 0.97 : 1
        transformOrigin: Item.Center
        border.color: mediaPopup.open ? Qt.tint(Qt.rgba(1, 1, 1, 0.28), Theme.withAlpha(root.mediaAccent, 0.42)) : (root.hoverExpanded ? Qt.tint(Qt.rgba(1, 1, 1, 0.24), Theme.withAlpha(root.mediaAccent, 0.34)) : (root.isPlaying ? Qt.tint(Qt.rgba(1, 1, 1, 0.2), Theme.withAlpha(root.mediaAccent, 0.26)) : Theme.withAlpha(Theme.glassBorderColor, 0.22)))
        border.width: 1

        HoverHandler {
            id: pillHover
        }

        // Ambient album aura bleeding softly from behind artwork (GPU opacity only — zero gradient rebuilds)
        Rectangle {
            visible: !root.isVertical && root.isPlaying
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: Math.min(parent.width * 0.45, 76)
            radius: pillBg.pillRadius
            opacity: 0.62 + root.beatBoost * 0.38

            gradient: Gradient {
                orientation: Gradient.Horizontal

                GradientStop {
                    position: 0
                    color: Theme.withAlpha(root.mediaAccent, 0.28)
                }

                GradientStop {
                    position: 1
                    color: "transparent"
                }

            }

        }

        // Top specular rim highlight
        Rectangle {
            visible: parent.width > 24
            x: 8
            y: 1
            width: Math.max(0, parent.width - 16)
            height: 1

            gradient: Gradient {
                orientation: Gradient.Horizontal

                GradientStop {
                    position: 0
                    color: "transparent"
                }

                GradientStop {
                    position: 0.25
                    color: Qt.rgba(1, 1, 1, 0.26)
                }

                GradientStop {
                    position: 0.5
                    color: Qt.rgba(1, 1, 1, 0.45)
                }

                GradientStop {
                    position: 0.75
                    color: Qt.rgba(1, 1, 1, 0.26)
                }

                GradientStop {
                    position: 1
                    color: "transparent"
                }

            }

        }

        // Content Layer
        Item {
            anchors.fill: parent
            opacity: root.isVertical ? (root.height > 20 ? 1 : 0) : Math.max(0, Math.min(1, (root.width - 40) / 30))

            // 1. Squircle Album Art Thumbnail
            Item {
                id: miniArtBox

                width: root.artSize
                height: root.artSize
                x: root.isVertical ? Math.round((parent.width - width) / 2) : 4
                y: Math.round((parent.height - height) / 2)

                Rectangle {
                    id: miniArtBg

                    anchors.fill: parent
                    radius: 6
                    color: Theme.dark_background
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, root.isPlaying ? 0.22 : 0.14)

                    Text {
                        anchors.centerIn: parent
                        text: "󰝚"
                        font.family: Icons.effectiveFont("󰝚")
                        font.pixelSize: Fonts.scale(10)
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
                        sourceSize.width: 40
                        sourceSize.height: 40
                        mipmap: true
                        smooth: true
                        opacity: root.isPlaying ? 1 : 0.72
                        layer.enabled: true

                        layer.effect: MultiEffect {
                            maskEnabled: true
                            maskSource: miniArtMask
                        }

                    }

                    // Hover play/pause overlay on art thumbnail
                    Rectangle {
                        anchors.fill: parent
                        radius: miniArtBg.radius
                        color: Qt.rgba(0, 0, 0, 0.58)
                        visible: artMouse.containsMouse
                        z: 3

                        Text {
                            anchors.centerIn: parent
                            text: root.isPlaying ? "󰏤" : "󰐊"
                            font.family: Icons.effectiveFont(text)
                            font.pixelSize: Fonts.scale(10)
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

            // 2. Crisp Song + Artist Title (Tightly sized — zero dead space)
            Item {
                id: textStage

                visible: !root.isVertical
                x: miniArtBox.x + miniArtBox.width + 7
                width: Math.max(0, (hoverControlsRow.visible ? hoverControlsRow.x : (parent.width - 2)) - x - 6)
                height: parent.height

                Row {
                    readonly property bool showArtistInline: root.hasDistinctArtist && (width - Math.min(songMeasure.implicitWidth, Math.max(88, width * 0.72))) > 30

                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    spacing: 4
                    clip: true

                    Text {
                        id: songText

                        readonly property real maxSongW: parent.showArtistInline ? Math.min(implicitWidth, Math.max(88, parent.width * 0.72)) : parent.width

                        width: maxSongW
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.songTitle
                        font.family: Fonts.uiFont
                        font.pixelSize: Fonts.scale(10)
                        font.weight: Fonts.weightDemiBold
                        color: root.isPlaying ? Theme.bright_foreground : Theme.foreground
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }

                    Text {
                        id: artistText

                        visible: parent.showArtistInline
                        width: Math.max(0, parent.width - songText.width - 4)
                        anchors.verticalCenter: parent.verticalCenter
                        text: "· " + root.rawArtist
                        font.family: Fonts.uiFont
                        font.pixelSize: Fonts.scale(9.5)
                        font.weight: Fonts.weightNormal
                        color: Theme.withAlpha(Theme.bright_foreground, root.isPlaying ? 0.6 : 0.42)
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }

                }

            }

            // 3. Dynamic Island Hover Micro Transport Strip (Prev | Play/Pause | Next)
            Row {
                id: hoverControlsRow

                visible: !root.isVertical && width > 8
                width: root.hoverExpanded ? 54 : 0
                height: parent.height
                x: parent.width - width - 6
                spacing: 2
                clip: true
                opacity: root.hoverExpanded ? 1 : 0

                MiniTransportBtn {
                    glyph: "󰒮"
                    accentColor: root.mediaAccent
                    onClicked: {
                        if (root.effectiveController)
                            root.effectiveController.previous();

                    }
                }

                MiniTransportBtn {
                    glyph: root.isPlaying ? "󰏤" : "󰐊"
                    accentColor: root.mediaAccent
                    highlighted: true
                    onClicked: {
                        if (root.effectiveController)
                            root.effectiveController.togglePlay();

                    }
                }

                MiniTransportBtn {
                    glyph: "󰒭"
                    accentColor: root.mediaAccent
                    onClicked: {
                        if (root.effectiveController)
                            root.effectiveController.next();

                    }
                }

                Behavior on width {
                    NumberAnimation {
                        duration: 210
                        easing.type: Easing.OutCubic
                    }

                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: 160
                    }

                }

            }

        }

        // Bottom live track progress hairline
        Rectangle {
            visible: !root.isVertical && root.trackProgress > 0.005 && parent.width > 40
            x: 10
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 1.5
            height: 1.5
            radius: 0.75
            width: Math.max(0, (parent.width - 20) * root.trackProgress)
            color: Theme.withAlpha(root.mediaAccent, root.isPlaying ? 0.78 : 0.36)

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

        gradient: Gradient {
            GradientStop {
                position: 0
                color: Qt.tint(Qt.rgba(1, 1, 1, mediaPopup.open ? 0.18 : (root.hoverExpanded ? 0.14 : 0.1)), Theme.withAlpha(root.mediaAccent, root.isPlaying ? 0.22 : 0.1))
            }

            GradientStop {
                position: 0.48
                color: Qt.tint(Qt.rgba(0.05, 0.07, 0.11, mediaPopup.open ? 0.8 : 0.66), Theme.withAlpha(root.mediaDominant, (root.effectiveController && root.effectiveController.hasAlbumColors) ? 0.28 : 0.1))
            }

            GradientStop {
                position: 1
                color: Qt.tint(Qt.rgba(0.03, 0.05, 0.08, 0.74), Theme.withAlpha(root.mediaAccent, root.isPlaying ? 0.18 : 0.08))
            }

        }

        Behavior on border.color {
            ColorAnimation {
                duration: Appearance.animDurationNormal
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

    Behavior on beatBoost {
        SmoothedAnimation {
            velocity: 0.7
            maximumEasingTime: 280
            reversingMode: SmoothedAnimation.Immediate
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

    component MiniTransportBtn: Rectangle {
        id: mbtn

        property string glyph: ""
        property color accentColor: Theme.accent
        property bool highlighted: false

        signal clicked()

        width: 17
        height: 17
        radius: 5
        anchors.verticalCenter: parent.verticalCenter
        color: mbtnMouse.containsMouse ? Theme.withAlpha(mbtn.accentColor, 0.34) : (mbtn.highlighted ? Theme.withAlpha(mbtn.accentColor, 0.16) : "transparent")
        scale: mbtnMouse.pressed ? 0.88 : 1

        Text {
            anchors.centerIn: parent
            text: mbtn.glyph
            font.family: Icons.effectiveFont(text)
            font.pixelSize: Fonts.scale(9.5)
            color: mbtnMouse.containsMouse ? Theme.bright_foreground : (mbtn.highlighted ? mbtn.accentColor : Theme.foreground)
        }

        MouseArea {
            id: mbtnMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: mbtn.clicked()
        }

    }

}
