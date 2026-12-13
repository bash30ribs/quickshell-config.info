import "../theme"
import QtQuick

Item {
    id: root

    property string text: ""
    property string fontFamily: Fonts.uiFont
    property real pixelSize: Fonts.sizeRegular
    property int fontWeight: Font.Medium
    property real letterSpacing: 0.15
    property real progress: 0
    property bool playing: false
    property color baseColor: Theme.foreground
    property color unplayedColor: Qt.rgba(1, 1, 1, 0.72)
    property color themeColor: Theme.accent
    property color posterColor: Theme.accent
    property bool hasPosterColor: false
    property real glowStrength: 0
    // Smoothly track 500ms MPRIS progress ticks while snapping immediately on seeks or track changes
    property real smoothProgress: 0
    readonly property real activeFraction: root.playing ? Math.max(0.08, Math.min(1, root.smoothProgress)) : 0
    readonly property real textPixelWidth: Math.min(root.width, Math.max(0, baseMeasure.paintedWidth))
    readonly property int splitX: root.playing ? Math.round(root.textPixelWidth * root.activeFraction) : 0
    readonly property int themeSplitX: root.playing ? Math.round(root.splitX * 0.45) : 0
    // Keep poster highlight vivid & readable against dark glass (boost Theme blend on monochrome covers)
    readonly property color luminousPoster: {
        var c = Qt.color(root.hasPosterColor ? root.posterColor : root.themeColor);
        var th = Qt.color(root.themeColor);
        var maxCh = Math.max(c.r, Math.max(c.g, c.b));
        var minCh = Math.min(c.r, Math.min(c.g, c.b));
        var sat = maxCh > 0.01 ? (maxCh - minCh) / maxCh : 0;
        var lum = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b;
        var boost = lum < 0.36 ? Qt.lighter(c, 1.38) : Qt.lighter(c, 1.12);
        var thMix = sat < 0.18 ? 0.52 : 0.2;
        var pMix = 1 - thMix;
        return Qt.rgba(Math.min(1, boost.r * pMix + th.r * thMix), Math.min(1, boost.g * pMix + th.g * thMix), Math.min(1, boost.b * pMix + th.b * thMix), 1);
    }
    readonly property color glowTint: root.hasPosterColor ? Qt.tint(root.themeColor, Theme.withAlpha(root.luminousPoster, 0.55)) : root.themeColor

    onProgressChanged: {
        var target = Math.max(0, Math.min(1, root.progress));
        if (Math.abs(target - root.smoothProgress) > 0.08) {
            progressSweepAnim.stop();
            root.smoothProgress = target;
        } else if (root.playing) {
            progressSweepAnim.from = root.smoothProgress;
            progressSweepAnim.to = target;
            progressSweepAnim.restart();
        } else {
            progressSweepAnim.stop();
            root.smoothProgress = target;
        }
    }
    onTextChanged: {
        progressSweepAnim.stop();
        root.smoothProgress = Math.max(0, Math.min(1, root.progress));
    }
    Component.onCompleted: root.smoothProgress = Math.max(0, Math.min(1, root.progress))
    implicitHeight: baseMeasure.implicitHeight
    implicitWidth: baseMeasure.implicitWidth

    NumberAnimation {
        id: progressSweepAnim

        target: root
        property: "smoothProgress"
        duration: 500
        easing.type: Easing.Linear
    }

    // Hidden metrics text (used solely for paintedWidth / implicitSize)
    Text {
        id: baseMeasure

        anchors.fill: parent
        verticalAlignment: Text.AlignVCenter
        text: root.text
        font.family: root.fontFamily
        font.pixelSize: root.pixelSize
        font.weight: root.fontWeight
        font.letterSpacing: root.letterSpacing
        elide: Text.ElideRight
        maximumLineCount: 1
        visible: false
    }

    // Slice 1 [0 .. themeSplitX]: Native crisp Theme accent lead
    Item {
        id: themeSlice

        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: Math.max(0, Math.min(root.width, root.themeSplitX))
        clip: true
        visible: root.playing && width > 0

        Text {
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: root.width
            verticalAlignment: Text.AlignVCenter
            text: root.text
            font.family: root.fontFamily
            font.pixelSize: root.pixelSize
            font.weight: root.fontWeight
            font.letterSpacing: root.letterSpacing
            color: Qt.lighter(root.themeColor, 1.12)
            elide: Text.ElideRight
            maximumLineCount: 1
        }

    }

    // Slice 2 [themeSplitX .. splitX]: Native crisp Thumbnail/Poster harmonized color
    Item {
        id: posterSlice

        x: themeSlice.width
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: Math.max(0, Math.min(root.width, root.splitX) - themeSlice.width)
        clip: true
        visible: root.playing && width > 0

        Text {
            x: -themeSlice.width
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: root.width
            verticalAlignment: Text.AlignVCenter
            text: root.text
            font.family: root.fontFamily
            font.pixelSize: root.pixelSize
            font.weight: root.fontWeight
            font.letterSpacing: root.letterSpacing
            color: root.luminousPoster
            elide: Text.ElideRight
            maximumLineCount: 1
        }

    }

    // Slice 3 [splitX .. width]: Native crisp unplayed / paused text (100% identical to bar typography)
    Item {
        x: themeSlice.width + posterSlice.width
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: Math.max(0, root.width - x)
        clip: true
        visible: width > 0

        Text {
            x: -(themeSlice.width + posterSlice.width)
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: root.width
            verticalAlignment: Text.AlignVCenter
            text: root.text
            font.family: root.fontFamily
            font.pixelSize: root.pixelSize
            font.weight: root.fontWeight
            font.letterSpacing: root.letterSpacing
            color: root.playing ? root.unplayedColor : root.baseColor
            opacity: root.playing ? 1 : 0.78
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
                    duration: 240
                    easing.type: Easing.OutCubic
                }

            }

        }

    }

}
