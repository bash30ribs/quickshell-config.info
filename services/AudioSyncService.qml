import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    property bool active: false
    property real level: 0
    property real bass: 0
    property real mid: 0
    property real treble: 0
    property real beat: 0
    property real speed: 1.15
    property real bpm: 0
    property real confidence: 0
    property bool tempoLocked: false
    property bool hasSignal: false

    function resetState() {
        root.level = 0;
        root.bass = 0;
        root.mid = 0;
        root.treble = 0;
        root.beat = 0;
        root.speed = 1.15;
        root.bpm = 0;
        root.confidence = 0;
        root.tempoLocked = false;
        root.hasSignal = false;
    }

    function resetTempo() {
        root.bpm = 0;
        root.confidence = 0;
        root.tempoLocked = false;
        root.speed = 1.15;
        if (root.active) {
            if (syncProc.running)
                syncProc.running = false;
            restartTimer.interval = 45;
            restartTimer.restart();
        }
    }

    visible: false
    onActiveChanged: {
        if (!root.active) {
            restartTimer.stop();
            root.resetState();
        } else {
            restartTimer.interval = 45;
        }
    }

    Timer {
        id: restartTimer

        interval: 450
        repeat: false
        onTriggered: {
            if (root.active && !syncProc.running)
                syncProc.running = true;

        }
    }

    Process {
        id: syncProc

        command: ["qdeck-audio-sync"]
        running: root.active
        onExited: function(code, status) {
            if (root.active) {
                if (restartTimer.interval > 450)
                    restartTimer.interval = 450;
                restartTimer.restart();
            }
        }

        stdout: SplitParser {
            onRead: function(line) {
                var parts = String(line || "").trim().split(/\s+/);
                if (parts.length < 4)
                    return ;

                var lv = parseFloat(parts[0]);
                var bs = parseFloat(parts[1]);
                var bt = parseFloat(parts[2]);
                var sp = parseFloat(parts[3]);
                if (isNaN(lv) || isNaN(bs) || isNaN(bt) || isNaN(sp))
                    return ;

                var parsedBpm = (parts.length >= 5) ? parseFloat(parts[4]) : (sp * 60);
                var parsedConf = (parts.length >= 6) ? parseFloat(parts[5]) : 0;
                var parsedMid = (parts.length >= 7) ? parseFloat(parts[6]) : lv;
                var parsedTreble = (parts.length >= 8) ? parseFloat(parts[7]) : lv * 0.7;

                root.level = Math.max(0, Math.min(1, lv));
                root.bass = Math.max(0, Math.min(1, bs));
                root.beat = Math.max(0, Math.min(1, bt));
                root.mid = isNaN(parsedMid) ? root.level : Math.max(0, Math.min(1, parsedMid));
                root.treble = isNaN(parsedTreble) ? (root.level * 0.7) : Math.max(0, Math.min(1, parsedTreble));
                root.confidence = isNaN(parsedConf) ? 0 : Math.max(0, Math.min(1, parsedConf));
                root.tempoLocked = (root.confidence >= 0.20) && (parsedBpm >= 52);
                root.bpm = !isNaN(parsedBpm) ? Math.round(Math.max(0, Math.min(220, parsedBpm))) : Math.round(sp * 60);
                root.speed = root.tempoLocked ? Math.max(0.85, Math.min(3.1, sp)) : 1.12;
                root.hasSignal = (root.level > 0.005 || root.bass > 0.005 || root.beat > 0.005);
            }
        }

    }

}
