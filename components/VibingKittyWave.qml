import "../services"
import "../theme"
import QtQuick

Item {
    id: root

    // Visual modes: "pill" (horizontal bar), "vertical" (vertical bar), "island" (media card)
    property string mode: "pill"
    property bool playing: false
    property bool activeVisible: true
    property bool pausedTransition: false
    property AudioSyncService audioSync: null
    property real phase: 0
    property real _animAccum: 0
    property real energy: root.playing ? 1 : 0
    property color accentColor: Theme.accent
    property color secondaryColor: Theme.foreground
    readonly property bool shouldAnimate: root.activeVisible && root.visible && !root.pausedTransition && (root.playing || root.energy > 0.01)
    readonly property bool liveHasSignal: !!(root.audioSync && root.audioSync.hasSignal)
    readonly property bool liveTempoLocked: !!(root.audioSync && root.audioSync.tempoLocked)
    readonly property real liveLevel: liveHasSignal ? root.audioSync.level : 0.14
    readonly property real liveBass: liveHasSignal ? root.audioSync.bass : 0.1
    readonly property real liveMid: liveHasSignal ? root.audioSync.mid : 0.1
    readonly property real liveTreble: liveHasSignal ? root.audioSync.treble : 0.08
    readonly property real liveBeat: liveHasSignal ? root.audioSync.beat : 0
    readonly property real liveSpeed: liveTempoLocked ? root.audioSync.speed : 1.05
    readonly property real waveBoost: 0.34 + 0.56 * root.liveLevel + 0.52 * root.liveBass + 0.38 * root.liveBeat
    readonly property real harmonicBoost: 0.3 + 0.54 * root.liveMid + 0.38 * root.liveTreble + 0.25 * root.liveBeat

    FrameAnimation {
        running: root.shouldAnimate
        onTriggered: {
            root._animAccum += frameTime;
            if (root._animAccum < 0.02)
                return ;

            var dt = root._animAccum;
            root._animAccum = 0;
            // Exact beat-locked cadence: pi * bps advances phase*2 by 2*pi per confirmed beat
            var rate = root.liveTempoLocked ? (Math.PI * root.liveSpeed) : 2.1;
            root.phase = (root.phase + dt * rate) % (Math.PI * 200);
        }
    }

    // Back harmonic wave ribbon (GPU CurveRenderer — static gradient + GPU opacity)
    GlassWaveRibbon {
        anchors.fill: parent
        visible: root.mode !== "vertical"
        phase: -root.phase * 0.85 + 1.4
        leftMargin: root.mode === "island" ? 4 : 2
        rightMargin: root.mode === "island" ? 4 : 2
        baseFraction: root.mode === "island" ? ((root.height - 7) / Math.max(1, root.height)) : 0.76
        frequency: root.mode === "island" ? 10.5 : 8.4
        amplitudePx: (root.mode === "island" ? (0.9 + 3.6 * root.energy * root.harmonicBoost) : (0.5 + 2.6 * root.energy * root.harmonicBoost))
        strokeColor: Theme.withAlpha(root.secondaryColor, 0.58)
        fillColor: root.secondaryColor
        fillAlpha: root.mode === "island" ? 0.16 : 0.12
        opacity: 0.42 + (0.46 + 0.12 * root.liveBeat) * root.energy
        lineWidth: 1.25
    }

    // Primary luminous accent wave ribbon (GPU CurveRenderer — static gradient + GPU opacity)
    GlassWaveRibbon {
        anchors.fill: parent
        phase: root.phase
        leftMargin: root.mode === "island" ? 4 : (root.mode === "vertical" ? 1 : 2)
        rightMargin: root.mode === "island" ? 4 : (root.mode === "vertical" ? 1 : 2)
        baseFraction: root.mode === "island" ? ((root.height - 8) / Math.max(1, root.height)) : (root.mode === "vertical" ? ((root.height - 3) / Math.max(1, root.height)) : 0.72)
        frequency: root.mode === "vertical" ? 6.2 : (root.mode === "island" ? 8.2 : 7.2)
        amplitudePx: (root.mode === "island" ? (1 + 4.4 * root.energy * root.waveBoost) : (root.mode === "vertical" ? (0.5 + 2 * root.energy * root.waveBoost) : (0.6 + 3.8 * root.energy * root.waveBoost)))
        strokeColor: Theme.withAlpha(root.accentColor, 0.92)
        fillColor: root.accentColor
        fillAlpha: root.mode === "vertical" ? 0.18 : 0.28
        opacity: 0.45 + (0.43 + 0.12 * root.liveBeat) * root.energy
        lineWidth: root.mode === "vertical" ? 1.3 : (root.mode === "island" ? 1.75 : 1.65)
    }

    Behavior on accentColor {
        ColorAnimation {
            duration: 360
        }

    }

    Behavior on secondaryColor {
        ColorAnimation {
            duration: 360
        }

    }

    Behavior on energy {
        NumberAnimation {
            duration: 280
            easing.type: Easing.OutCubic
        }

    }

}
