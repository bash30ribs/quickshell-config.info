import "../components"
import "../theme"
import QtQuick
import Quickshell
import Quickshell.Hyprland

Item {
    id: root

    readonly property var activeWin: Hyprland.activeToplevel
    readonly property var ipc: (activeWin && activeWin.lastIpcObject) ? activeWin.lastIpcObject : ({})
    readonly property string winClass: String(ipc.class || ipc.initialClass || "").trim()
    readonly property string rawTitle: String((activeWin && activeWin.title) || ipc.title || "").trim()
    readonly property bool hasActive: winClass.length > 0 || rawTitle.length > 0
    readonly property bool isFloating: !!ipc.floating
    readonly property bool isVertical: Appearance.barIsVertical
    readonly property string displayLabel: {
        if (!hasActive)
            return "";

        var de = winClass.length > 0 ? (DesktopEntries.byId(winClass) || DesktopEntries.heuristicLookup(winClass)) : null;
        var appName = (de && de.name) ? String(de.name).trim() : "";
        if (!appName && winClass.length > 0) {
            var base = winClass.split(".").pop();
            appName = base.charAt(0).toUpperCase() + base.slice(1);
        }
        return appName || rawTitle;
    }
    readonly property string appIconSource: {
        if (winClass.length === 0)
            return "";

        var de = DesktopEntries.byId(winClass) || DesktopEntries.heuristicLookup(winClass);
        if (de && de.icon) {
            var resolved = Quickshell.iconPath(de.icon, true);
            if (resolved)
                return resolved;
        }
        var lower = winClass.toLowerCase();
        var bare = lower.replace(/-browser$/, "");
        return Quickshell.iconPath(winClass, true) || Quickshell.iconPath(lower, true) || Quickshell.iconPath(bare, true) || "";
    }

    implicitHeight: root.isVertical ? (hasActive ? 28 : 0) : (hasActive ? Appearance.mediaPillHeight : 0)
    implicitWidth: root.isVertical ? (hasActive ? Math.max(28, Appearance.barThickness - 10) : 0) : (hasActive ? Math.min(182, Math.max(64, labelMeasure.implicitWidth + 42)) : 0)
    height: implicitHeight
    width: implicitWidth
    visible: (width > 0 && height > 0) || opacity > 0
    opacity: hasActive ? 1 : 0
    scale: hasActive ? 1 : 0.9

    onWinClassChanged: pulseAnim.restart()

    Text {
        id: labelMeasure

        visible: false
        text: root.displayLabel
        font.family: Fonts.uiFont
        font.pixelSize: Fonts.scale(10.5)
        font.weight: Fonts.weightMedium
    }

    Rectangle {
        id: pillFrame

        anchors.fill: parent
        radius: Math.min(width, height) / 2
        clip: true
        antialiasing: true
        color: winMouse.containsMouse ? Theme.withAlpha(Theme.accent, 0.14) : Qt.rgba(1, 1, 1, 0.045)
        border.width: 1
        border.color: root.isFloating ? Theme.withAlpha(Theme.accent, 0.45) : (winMouse.containsMouse ? Theme.withAlpha(Theme.accent, 0.36) : Theme.withAlpha(Theme.glassBorderColor, 0.16))
        scale: winMouse.pressed ? 0.96 : (winMouse.containsMouse ? 1.025 : 1)

        // App-switch crest shimmer pulse
        Rectangle {
            id: pulseSweep

            anchors.fill: parent
            radius: parent.radius
            color: Theme.withAlpha(Theme.accent, 0.22)
            opacity: 0

            SequentialAnimation {
                id: pulseAnim

                NumberAnimation {
                    target: pulseSweep
                    property: "opacity"
                    from: 0.45
                    to: 0
                    duration: 380
                    easing.type: Easing.OutCubic
                }
            }
        }

        Item {
            anchors.fill: parent
            opacity: root.isVertical ? 1 : Math.max(0, Math.min(1, (root.width - 28) / 28))

            Item {
                id: iconBox

                width: 16
                height: 16
                x: root.isVertical ? Math.round((parent.width - width) / 2) : 8
                y: Math.round((parent.height - height) / 2)

                Image {
                    id: iconImg

                    anchors.fill: parent
                    source: root.appIconSource
                    sourceSize.width: 32
                    sourceSize.height: 32
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    smooth: true
                    visible: root.appIconSource.length > 0 && status === Image.Ready
                }

                Text {
                    anchors.centerIn: parent
                    visible: !iconImg.visible
                    text: Icons.appGlyph(root.winClass, root.rawTitle)
                    font.family: Icons.effectiveFont(text)
                    font.pixelSize: Fonts.scale(11)
                    color: Theme.accent
                }
            }

            Text {
                visible: !root.isVertical
                anchors.left: iconBox.right
                anchors.leftMargin: 6
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                text: root.displayLabel
                font.family: Fonts.uiFont
                font.pixelSize: Fonts.scale(10.5)
                font.weight: Fonts.weightMedium
                color: Theme.bright_foreground
                elide: Text.ElideRight
                maximumLineCount: 1
            }
        }

        MouseArea {
            id: winMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: function(mouse) {
                if (mouse.button === Qt.RightButton) {
                    if (Hyprland.usingLua)
                        Hyprland.dispatch("hl.dsp.window.float({ action = \"toggle\" })");
                    else
                        Hyprland.dispatch("togglefloating");
                } else {
                    Quickshell.execDetached(["qs", "ipc", "call", "launcher", "toggle"]);
                }
            }
        }

        Behavior on scale {
            NumberAnimation {
                duration: 120
                easing.type: Easing.OutQuad
            }
        }

        Behavior on color {
            ColorAnimation {
                duration: 150
            }
        }
    }

    Behavior on implicitWidth {
        NumberAnimation {
            duration: 220
            easing.type: Easing.OutCubic
        }
    }

    Behavior on opacity {
        NumberAnimation {
            duration: 180
        }
    }
}
