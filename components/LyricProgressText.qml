import "../theme"
import QtQuick
import QtQuick.Effects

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
    property real glowStrength: 0.68
    // Smoothly track 500ms MPRIS progress ticks while snapping immediately on seeks or track changes
    property real smoothProgress: 0
    readonly property real activeFraction: root.playing ? Math.max(0.08, Math.min(1, root.smoothProgress)) : 0
    readonly property real textPixelWidth: Math.min(root.width, Math.max(0, baseText.paintedWidth))
    readonly property real sweepPx: root.playing ? (root.textPixelWidth * root.activeFraction) : 0
    // Keep poster highlight vivid & readable against dark glass
    readonly property color luminousPoster: {
        var c = Qt.color(root.hasPosterColor ? root.posterColor : root.themeColor);
        var th = Qt.color(root.themeColor);
        // Ensure dark album accents remain legible while preserving their hue
        var lum = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b;
        var boost = lum < 0.36 ? Qt.lighter(c, 1.38) : Qt.lighter(c, 1.12);
        return Qt.rgba(Math.min(1, boost.r * 0.84 + th.r * 0.16), Math.min(1, boost.g * 0.84 + th.g * 0.16), Math.min(1, boost.b * 0.84 + th.b * 0.16), 1);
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
    implicitHeight: baseText.implicitHeight
    implicitWidth: baseText.implicitWidth

    NumberAnimation {
        id: progressSweepAnim

        target: root
        property: "smoothProgress"
        duration: 500
        easing.type: Easing.Linear
    }

    // Hidden glyph shape mask matching exact rendered layout
    Text {
        id: glyphMask

        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        text: root.text
        font.family: root.fontFamily
        font.pixelSize: root.pixelSize
        font.weight: root.fontWeight
        font.letterSpacing: root.letterSpacing
        color: "white"
        elide: Text.ElideRight
        maximumLineCount: 1
        layer.enabled: true
        visible: false
    }

    // Soft progressive glow behind the played portion of the title
    Item {
        x: -6
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: Math.max(0, Math.min(root.width + 6, root.sweepPx + 6))
        clip: true
        opacity: root.playing ? root.glowStrength : 0
        visible: opacity > 0.01

        Text {
            x: 6
            anchors.verticalCenter: parent.verticalCenter
            width: root.width
            text: root.text
            font.family: root.fontFamily
            font.pixelSize: root.pixelSize
            font.weight: root.fontWeight
            font.letterSpacing: root.letterSpacing
            color: root.glowTint
            elide: Text.ElideRight
            maximumLineCount: 1
            layer.enabled: root.playing

            layer.effect: MultiEffect {
                blurEnabled: true
                blur: 0.65
                blurMax: 12
            }

        }

        Behavior on opacity {
            NumberAnimation {
                duration: 280
                easing.type: Easing.OutCubic
            }

        }

    }

    // Base text (calm bar text when paused, soft unplayed tone while playing)
    Text {
        id: baseText

        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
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
                duration: 260
                easing.type: Easing.OutCubic
            }

        }

    }

    // Dual-hue Theme + Poster gradient sweep across played portion of letters
    Item {
        id: sweepMaskClip

        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: Math.max(0, Math.min(root.width, root.sweepPx))
        clip: true
        opacity: root.playing ? 1 : 0
        visible: opacity > 0.01 && width > 0

        Item {
            width: root.width
            height: root.height
            layer.enabled: root.playing && sweepMaskClip.width > 0

            Rectangle {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(1, root.textPixelWidth)
                height: Math.max(1, baseText.height + 6)

                gradient: Gradient {
                    orientation: Gradient.Horizontal

                    GradientStop {
                        position: 0
                        color: Qt.lighter(root.themeColor, 1.08)
                    }

                    GradientStop {
                        position: 0.52
                        color: root.hasPosterColor ? Qt.tint(root.luminousPoster, Theme.withAlpha(root.themeColor, 0.25)) : Qt.lighter(root.themeColor, 1.15)
                    }

                    GradientStop {
                        position: 1
                        color: root.luminousPoster
                    }

                }

            }

            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: glyphMask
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
