import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    // Live Resource Telemetry
    property bool menuOpen: false
    property real cpuPercent: 0
    readonly property alias cpuUsage: root.cpuPercent
    property var cpuHistory: []
    readonly property int maxCpuHistory: 24
    property real ramPercent: 0
    property string ramUsedGb: "0.0"
    property string ramTotalGb: "0.0"
    property int tempCelsius: 40
    // System Optimization Profile (powerprofilesctl)
    property string powerProfile: "balanced"
    // Top CPU consumer telemetry
    property string topProcess: ""
    property string topProcessCpu: ""
    // Internal delta tracking for CPU calculation
    property real _lastIdle: 0
    property real _lastTotal: 0
    property bool _hasFirstCpuSample: false
    property Process cpuProc
    property Process profileProc
    property Process telemetryProc
    property Timer refreshTimer
    property Timer pollTimer

    function parseCpuLine(cpuLine) {
        var cpuParts = String(cpuLine || "").trim().split(/\s+/);
        if (cpuParts[0] === "cpu" && cpuParts.length >= 5) {
            var user = parseFloat(cpuParts[1]) || 0;
            var nice = parseFloat(cpuParts[2]) || 0;
            var sys = parseFloat(cpuParts[3]) || 0;
            var idle = parseFloat(cpuParts[4]) || 0;
            var iowait = parseFloat(cpuParts[5]) || 0;
            var irq = parseFloat(cpuParts[6]) || 0;
            var softirq = parseFloat(cpuParts[7]) || 0;
            var steal = parseFloat(cpuParts[8]) || 0;
            var total = user + nice + sys + idle + iowait + irq + softirq + steal;
            var idleTime = idle + iowait;
            if (root._hasFirstCpuSample) {
                var deltaTotal = total - root._lastTotal;
                var deltaIdle = idleTime - root._lastIdle;
                if (deltaTotal > 0) {
                    var usage = Math.max(0, Math.min(100, Math.round(100 * (1 - (deltaIdle / deltaTotal)))));
                    root.cpuPercent = usage;
                    var hist = (root.cpuHistory || []).slice();
                    hist.push(usage);
                    if (hist.length > root.maxCpuHistory)
                        hist = hist.slice(hist.length - root.maxCpuHistory);
                    root.cpuHistory = hist;
                }
            } else {
                root._hasFirstCpuSample = true;
                refreshTimer.restart();
            }
            root._lastTotal = total;
            root._lastIdle = idleTime;
        }
    }

    function refresh() {
        if (root.menuOpen) {
            if (!telemetryProc.running)
                telemetryProc.running = true;

        } else {
            if (!cpuProc.running)
                cpuProc.running = true;

        }
    }

    function setPowerProfile(profile) {
        root.powerProfile = profile;
        Quickshell.execDetached(["powerprofilesctl", "set", profile]);
        refreshTimer.restart();
    }

    function cyclePowerProfile() {
        var next = "balanced";
        if (root.powerProfile === "balanced")
            next = "performance";
        else if (root.powerProfile === "performance")
            next = "power-saver";
        else
            next = "balanced";
        root.setPowerProfile(next);
    }

    onMenuOpenChanged: {
        if (root.menuOpen)
            root.refresh();

    }
    Component.onCompleted: {
        if (!profileProc.running)
            profileProc.running = true;

        root.refresh();
    }

    cpuProc: Process {
        id: cpuProc

        command: ["head", "-n", "1", "/proc/stat"]

        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                var firstLine = String(text || "").trim().split("\n")[0];
                if (firstLine)
                    root.parseCpuLine(firstLine);

            }
        }

    }

    profileProc: Process {
        id: profileProc

        command: ["powerprofilesctl", "get"]

        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                var prof = String(text || "").trim();
                if (prof)
                    root.powerProfile = prof;

            }
        }

    }

    telemetryProc: Process {
        id: telemetryProc

        command: ["sh", "-c", "head -n 1 /proc/stat; " + "grep -E 'MemTotal|MemAvailable' /proc/meminfo; " + "cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null || echo 0; " + "powerprofilesctl get 2>/dev/null || echo 'balanced'; " + "ps -eo comm,%cpu --sort=-%cpu --no-headers 2>/dev/null | head -n 1 || echo ''"]

        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                var lines = text.trim().split("\n");
                if (lines.length < 3)
                    return ;

                // 1. CPU line
                root.parseCpuLine(lines[0]);
                // 2. RAM line
                var memTotalKb = 0;
                var memAvailableKb = 0;
                var nextIdx = 1;
                while (nextIdx < lines.length && (lines[nextIdx].indexOf("MemTotal:") !== -1 || lines[nextIdx].indexOf("MemAvailable:") !== -1)) {
                    var l = lines[nextIdx];
                    if (l.indexOf("MemTotal:") !== -1)
                        memTotalKb = parseFloat(l.replace(/[^0-9]/g, "")) || 0;
                    else if (l.indexOf("MemAvailable:") !== -1)
                        memAvailableKb = parseFloat(l.replace(/[^0-9]/g, "")) || 0;
                    nextIdx++;
                }
                if (memTotalKb > 0 && memAvailableKb > 0) {
                    var usedKb = Math.max(0, memTotalKb - memAvailableKb);
                    root.ramPercent = Math.max(0, Math.min(100, Math.round((usedKb / memTotalKb) * 100)));
                    root.ramUsedGb = (usedKb / 1.04858e+06).toFixed(1);
                    root.ramTotalGb = (memTotalKb / 1.04858e+06).toFixed(1);
                }
                // 3. Temperature line
                if (nextIdx < lines.length) {
                    var rawTemp = parseInt(lines[nextIdx].trim(), 10) || 0;
                    root.tempCelsius = rawTemp > 1000 ? Math.round(rawTemp / 1000) : rawTemp;
                    nextIdx++;
                }
                // 4. Power profile line
                if (nextIdx < lines.length) {
                    var prof = lines[nextIdx].trim();
                    if (prof)
                        root.powerProfile = prof;

                    nextIdx++;
                }
                // 5. Top CPU consumer line
                if (nextIdx < lines.length) {
                    var topParts = lines[nextIdx].trim().split(/\s+/);
                    if (topParts.length >= 2) {
                        root.topProcess = topParts[0];
                        root.topProcessCpu = topParts[1] + "%";
                    }
                }
            }
        }

    }

    refreshTimer: Timer {
        id: refreshTimer

        interval: 350
        repeat: false
        onTriggered: root.refresh()
    }

    pollTimer: Timer {
        interval: root.menuOpen ? 2000 : 4000
        repeat: true
        running: true
        onTriggered: root.refresh()
    }

}
