import "../theme"
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

Item {
    id: root
    visible: false

    readonly property string paletteScript: (Quickshell.env("QS_CONFIG_PATH") || (Quickshell.env("HOME") + "/.config/quickshell")) + "/src/qdeck-wallpaper-palette.py"

    // Extracted Album Artwork Dynamic Palette (falls back cleanly to Theme)
    property color albumAccent: Theme.accent
    property color albumSecondary: Theme.barSecondaryAccent
    property color albumDominant: Theme.barDominant
    property color albumGlassTint: Theme.glassTint
    property color albumBorder: Theme.glassBorderColor
    property bool hasAlbumColors: false
    property string _lastRequestedArtUrl: ""
    property string _pendingArtUrl: ""
    property bool _hasPendingArt: false

    // List of connected MPRIS players
    readonly property var players: Mpris.players ? Mpris.players.values : []
    property int stateRevision: 0

    function scorePlayer(p) {
        if (!p)
            return -1000;

        var dbus = String(p.dbusName || "").toLowerCase();
        var ident = String(p.identity || "").toLowerCase();
        var score = 0;

        if (p.isPlaying)
            score += 100;
        else if (p.playbackState === MprisPlaybackState.Paused && (p.trackTitle || p.trackArtist))
            score += 30;
        else
            return -100;

        if (dbus.indexOf("playerctld") !== -1)
            score -= 20;

        if (p.trackArtUrl && String(p.trackArtUrl).trim() !== "")
            score += 12;
        if (p.trackArtist && String(p.trackArtist).trim() !== "")
            score += 6;
        if (p.trackAlbum && String(p.trackAlbum).trim() !== "")
            score += 4;
        if (p.length > 0)
            score += 2;
        if (dbus.indexOf("plasma-browser-integration") !== -1 || ident.indexOf("plasma") !== -1)
            score += 3;

        return score;
    }

    Item {
        visible: false
        Repeater {
            model: Mpris.players
            Item {
                Connections {
                    target: modelData
                    function onPlaybackStateChanged() { root.stateRevision++ }
                    function onTrackChanged() { root.stateRevision++ }
                    function onPostTrackChanged() { root.stateRevision++ }
                    function onTrackArtUrlChanged() { root.stateRevision++ }
                    function onTrackTitleChanged() { root.stateRevision++ }
                    function onTrackArtistChanged() { root.stateRevision++ }
                }
            }
        }
    }

    // Actively selected player scored by playback state and metadata completeness
    readonly property MprisPlayer activePlayer: {
        var _rev = root.stateRevision
        var list = root.players
        if (!list || list.length === 0) return null

        var best = null
        var bestScore = -999
        for (var i = 0; i < list.length; i++) {
            var p = list[i]
            var sc = root.scorePlayer(p)
            if (sc > bestScore) {
                bestScore = sc
                best = p
            }
        }
        return best || list[0] || null
    }

    readonly property bool hasMedia: !!(activePlayer && (activePlayer.playbackState === MprisPlaybackState.Playing || activePlayer.playbackState === MprisPlaybackState.Paused) && (activePlayer.trackTitle || activePlayer.trackArtist))
    readonly property bool isPlaying: !!(activePlayer && activePlayer.isPlaying)

    readonly property string title: activePlayer && activePlayer.trackTitle ? activePlayer.trackTitle : "Unknown Title"
    readonly property string artist: activePlayer && activePlayer.trackArtist ? activePlayer.trackArtist : "Unknown Artist"
    readonly property string album: activePlayer && activePlayer.trackAlbum ? activePlayer.trackAlbum : ""
    readonly property string artUrl: activePlayer && activePlayer.trackArtUrl ? activePlayer.trackArtUrl : ""
    readonly property string trackKey: root.hasMedia ? (root.title + "|" + root.artist + "|" + root.album) : ""
    readonly property string identity: activePlayer && activePlayer.identity ? activePlayer.identity : "Media Player"

    function resetAlbumColors() {
        root.hasAlbumColors = false;
        root.albumAccent = Qt.binding(function() { return Theme.accent; });
        root.albumSecondary = Qt.binding(function() { return Theme.barSecondaryAccent; });
        root.albumDominant = Qt.binding(function() { return Theme.barDominant; });
        root.albumGlassTint = Qt.binding(function() { return Theme.glassTint; });
        root.albumBorder = Qt.binding(function() { return Theme.glassBorderColor; });
    }

    function requestAlbumPalette(urlStr) {
        var u = String(urlStr || "").trim();
        if (!u || !root.hasMedia) {
            root._lastRequestedArtUrl = "";
            root._hasPendingArt = false;
            root.resetAlbumColors();
            return ;
        }
        if (u === root._lastRequestedArtUrl && root.hasAlbumColors)
            return ;

        root._lastRequestedArtUrl = u;
        if (albumPaletteProc.running) {
            root._hasPendingArt = true;
            root._pendingArtUrl = u;
            return ;
        }
        root._hasPendingArt = false;
        albumPaletteProc.exec(["python3", root.paletteScript, "--album", u]);
    }

    onArtUrlChanged: root.requestAlbumPalette(root.artUrl)
    onHasMediaChanged: {
        if (!root.hasMedia)
            root.resetAlbumColors();
        else if (root.artUrl)
            root.requestAlbumPalette(root.artUrl);
    }
    Component.onCompleted: {
        if (root.hasMedia && root.artUrl)
            root.requestAlbumPalette(root.artUrl);
    }

    Process {
        id: albumPaletteProc

        onExited: function(exitCode, exitStatus) {
            if (root._hasPendingArt) {
                var nextUrl = root._pendingArtUrl;
                root._hasPendingArt = false;
                root._pendingArtUrl = "";
                root.requestAlbumPalette(nextUrl);
            }
        }

        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                var raw = String(text || "").trim();
                if (!raw)
                    return ;

                try {
                    var parsed = JSON.parse(raw);
                    if (parsed && parsed.valid && parsed.accent && parsed.artUrl === root.artUrl) {
                        root.albumAccent = parsed.accent;
                        root.albumSecondary = parsed.secondary || parsed.accent;
                        root.albumDominant = parsed.dominant || Theme.barDominant;
                        root.albumGlassTint = parsed.glass_tint || parsed.accent;
                        root.albumBorder = parsed.glass_border || parsed.accent;
                        root.hasAlbumColors = true;
                    } else if (!root.artUrl || (parsed && parsed.artUrl === root.artUrl && !parsed.valid)) {
                        root.resetAlbumColors();
                    }
                } catch (e) {
                }
            }
        }
    }

    readonly property real length: (activePlayer && activePlayer.length > 0) ? activePlayer.length : 0
    property real position: (activePlayer && activePlayer.position > 0) ? activePlayer.position : 0

    readonly property real progress: (length > 0) ? Math.max(0, Math.min(1.0, position / length)) : 0

    readonly property bool canGoNext: !!(activePlayer && activePlayer.canGoNext)
    readonly property bool canGoPrevious: !!(activePlayer && activePlayer.canGoPrevious)
    readonly property bool canSeek: !!(activePlayer && activePlayer.canSeek)
    readonly property bool canControl: !!(activePlayer && activePlayer.canControl)
    readonly property bool canTogglePlaying: !!(activePlayer && activePlayer.canTogglePlaying)

    readonly property bool shuffleSupported: !!(activePlayer && activePlayer.shuffleSupported)
    readonly property bool shuffle: !!(activePlayer && activePlayer.shuffle)

    readonly property bool loopSupported: !!(activePlayer && activePlayer.loopSupported)
    readonly property int loopState: activePlayer ? activePlayer.loopState : MprisLoopState.None

    // Sync position on track change
    Connections {
        target: root.activePlayer
        ignoreUnknownSignals: true
        function onTrackChanged() {
            if (root.activePlayer) {
                root.position = root.activePlayer.position
            }
        }
        function onPostTrackChanged() {
            if (root.activePlayer) {
                root.position = root.activePlayer.position
            }
        }
        function onPlaybackStateChanged() {
            if (root.activePlayer) {
                root.position = root.activePlayer.position
            }
        }
    }

    // High performance position timer (updates position every 500ms when playing)
    Timer {
        id: posTimer
        interval: 500
        repeat: true
        running: root.isPlaying
        onTriggered: {
            if (root.activePlayer) {
                root.activePlayer.positionChanged()
                root.position = root.activePlayer.position
            }
        }
    }

    function togglePlay() {
        if (!activePlayer) return
        if (activePlayer.canTogglePlaying) {
            activePlayer.togglePlaying()
        } else if (activePlayer.isPlaying && activePlayer.canPause) {
            activePlayer.pause()
        } else if (!activePlayer.isPlaying && activePlayer.canPlay) {
            activePlayer.play()
        }
    }

    function next() {
        if (activePlayer && activePlayer.canGoNext) activePlayer.next()
    }

    function previous() {
        if (activePlayer && activePlayer.canGoPrevious) activePlayer.previous()
    }

    function seekTo(targetSec) {
        if (!activePlayer) return
        var target = Math.max(0, Math.min(length, targetSec))
        root.position = target
        if (activePlayer.canSeek) {
            if (activePlayer.positionSupported) {
                activePlayer.position = target
            } else {
                var diff = target - activePlayer.position
                activePlayer.seek(diff)
            }
        }
    }

    function toggleShuffle() {
        if (activePlayer && activePlayer.shuffleSupported && activePlayer.canControl) {
            activePlayer.shuffle = !activePlayer.shuffle
        }
    }

    function cycleLoop() {
        if (!activePlayer) return
        if (activePlayer.loopState === MprisLoopState.None) {
            activePlayer.loopState = MprisLoopState.Playlist
        } else if (activePlayer.loopState === MprisLoopState.Playlist) {
            activePlayer.loopState = MprisLoopState.Track
        } else {
            activePlayer.loopState = MprisLoopState.None
        }
    }

    function formatTime(sec) {
        if (isNaN(sec) || sec < 0) return "00:00"
        var s = Math.floor(sec)
        var m = Math.floor(s / 60)
        var remS = s % 60
        var mm = m < 10 ? "0" + m : "" + m
        var ss = remS < 10 ? "0" + remS : "" + remS
        return mm + ":" + ss
    }
}
