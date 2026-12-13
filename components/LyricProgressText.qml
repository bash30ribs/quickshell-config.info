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
    property real glowStrength: 0
    // Smoothly track 500ms MPRIS progress ticks while snapping immediately on seeks or track changes
    property real smoothProgress: 0
    readonly property real activeFraction: root.playing ? Math.max(0.08, Math.min(1, root.smoothProgress)) : 0
    readonly property real textPixelWidth: Math.min(root.width, Math.max(0, baseMeasure.paintedWidth))
    readonly property real splitX: root.playing ? (root.textPixelWidth * root.activeFraction) : 0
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

    // Hidden metrics & mask text aligned 1:1 with root bounds
    Text {
        id: baseMeasure

        anchors.fill: parent
        verticalAlignment: Text.AlignVCenter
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

    // Unified single-mask composition: zero pixels outside glyphs, soft 8px feathered color sweep inside letters
    Item {
        anchors.fill: parent
        opacity: root.playing ? 1 : 0.78
        layer.enabled: true

        // 1. Base unplayed/paused text fill
        Rectangle {
            anchors.fill: parent
            color: root.playing ? root.unplayedColor : root.baseColor

            Behavior on color {
                ColorAnimation {
                    duration: 240
                    easing.type: Easing.OutCubic
                }

            }

        }

        // 2. Played region clipped to splitX with Theme + Poster gradient + subtle inner specular crest
        Item {
            id: playedSlice

            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: Math.max(0, Math.min(root.width, root.splitX))
            clip: true
            visible: root.playing && width > 0

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: Math.max(1, root.textPixelWidth)

                gradient: Gradient {
                    orientation: Gradient.Horizontal

                    GradientStop {
                        position: 0
                        color: Qt.lighter(root.themeColor, 1.14)
                    }

                    GradientStop {
                        position: 0.52
                        color: root.hasPosterColor ? Qt.tint(root.luminousPoster, Theme.withAlpha(root.themeColor, 0.25)) : Qt.lighter(root.themeColor, 1.2)
                    }

                    GradientStop {
                        position: 1
                        color: root.luminousPoster
                    }

                }

            }

            // Subtle crisp inner vertical highlight confined strictly inside glyphs
            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: Math.max(1, root.textPixelWidth)

                gradient: Gradient {
                    orientation: Gradient.Vertical

                    GradientStop {
                        position: 0.28
                        color: Qt.rgba(1, 1, 1, 0.16)
                    }

                    GradientStop {
                        position: 0.58
                        color: "transparent"
                    }

                }

            }

            // 8px feathered leading blend into unplayedColor inside glyph strokes (zero harsh mid-letter cut)
            Rectangle {
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: 8
                visible: root.splitX > 4 && root.splitX < (root.textPixelWidth - 1)

                gradient: Gradient {
                    orientation: Gradient.Horizontal

                    GradientStop {
                        position: 0
                        color: Qt.rgba(root.unplayedColor.r, root.unplayedColor.g, root.unplayedColor.b, 0)
                    }

                    GradientStop {
                        position: 1
                        color: root.unplayedColor
                    }

                }

            }

        }

        Behavior on opacity {
            NumberAnimation {
                duration: 240
                easing.type: Easing.OutCubic
            }

        }

        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: baseMeasure
        }

    }

}
