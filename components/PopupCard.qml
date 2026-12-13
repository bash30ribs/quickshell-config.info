import "../theme"
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

PanelWindow {
    id: root

    required property Item anchorItem
    property string title: ""
    property string icon: ""
    property bool open: false
    property real animProgress: 0
    property int contentWidth: 320
    property int contentHeight: 280
    property bool showDefaultHeader: true
    property double lastClearedTime: 0
    property int keyboardFocus: WlrKeyboardFocus.None
    property bool hoverEnabledOpen: true
    property bool preventAutoClose: false
    property bool hoverOpened: false
    readonly property bool anchorHovered: !!(root.anchorItem && root.anchorItem.isHovered)
    readonly property bool popupHovered: cardHover.hovered
    readonly property bool isCardActive: root.open
    default property alias content: bodyContainer.data
    // Calculate card position relative to anchorItem across all 4 bar edges
    readonly property point popupPos: {
        var _ = root.open;
        var _e = Appearance.barEdge;
        return Appearance.computeBarPopupPos(root.anchorItem, root.contentWidth, root.contentHeight, Appearance.popupMargin, root.width, root.height);
    }
    readonly property real cardX: popupPos.x
    readonly property real cardY: popupPos.y

    function syncHoverState() {
        if (!root.hoverEnabledOpen)
            return ;

        var hoveringBar = root.anchorHovered;
        var hoveringPopup = root.popupHovered || root.preventAutoClose;
        if (hoveringBar || hoveringPopup) {
            hoverCloseTimer.stop();
            if (hoveringBar && !root.open) {
                if (!hoverOpenTimer.running)
                    hoverOpenTimer.restart();

            }
        } else {
            hoverOpenTimer.stop();
            if (root.open && root.hoverOpened)
                hoverCloseTimer.restart();

        }
    }

    function toggle() {
        hoverOpenTimer.stop();
        hoverCloseTimer.stop();
        if (Date.now() - root.lastClearedTime < 250) {
            root.closeAnimated();
            return ;
        }
        root.hoverOpened = false;
        if (root.open)
            root.closeAnimated();
        else
            root.open = true;
    }

    function closeAnimated() {
        hoverOpenTimer.stop();
        hoverCloseTimer.stop();
        if (!root.open && root.animProgress <= 0.001)
            return ;

        root.open = false;
    }

    onAnchorHoveredChanged: root.syncHoverState()
    onPopupHoveredChanged: root.syncHoverState()
    onPreventAutoCloseChanged: root.syncHoverState()
    onOpenChanged: {
        if (root.open) {
            hoverCloseTimer.stop();
            Appearance.closeOtherBarPopups(root);
            closeAnim.stop();
            openAnim.restart();
        } else {
            openAnim.stop();
            closeAnim.restart();
        }
    }
    onAnimProgressChanged: {
        if (!root.open && root.animProgress <= 0.001 && root.hoverOpened)
            root.hoverOpened = false;

    }
    visible: root.open || animProgress > 0.001
    color: "transparent"
    screen: (root.anchorItem && root.anchorItem.QsWindow && root.anchorItem.QsWindow.window) ? root.anchorItem.QsWindow.window.screen : null
    WlrLayershell.namespace: "quickshell-surface"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: root.open ? root.keyboardFocus : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    Timer {
        id: hoverOpenTimer

        interval: 75
        repeat: false
        onTriggered: {
            if (root.hoverEnabledOpen && root.anchorHovered && !root.open) {
                root.hoverOpened = true;
                root.open = true;
            }
        }
    }

    Timer {
        id: hoverCloseTimer

        interval: 1300
        repeat: false
        onTriggered: {
            if (root.open && root.hoverOpened && !root.anchorHovered && !root.popupHovered && !root.preventAutoClose)
                root.open = false;

        }
    }

    SequentialAnimation {
        id: openAnim

        PauseAnimation {
            duration: root.animProgress <= 0.001 ? 18 : 0
        }

        NumberAnimation {
            target: root
            property: "animProgress"
            from: root.animProgress
            to: 1
            duration: 360
            easing.type: Easing.OutQuart
        }

    }

    NumberAnimation {
        id: closeAnim

        target: root
        property: "animProgress"
        from: root.animProgress
        to: 0
        duration: 280
        easing.type: Easing.InOutCubic
    }

    Connections {
        function onCloseBarPopups() {
            if (root.open) {
                root.hoverOpened = false;
                root.closeAnimated();
            }
        }

        function onCloseOtherBarPopups(source) {
            if (source !== root && root.open) {
                hoverCloseTimer.stop();
                root.closeAnimated();
            }
        }

        target: Appearance
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    Item {
        id: outsideMaskItem

        anchors.fill: parent
    }

    HyprlandFocusGrab {
        active: false
        windows: [root]
        onCleared: {
            root.lastClearedTime = Date.now();
            root.closeAnimated();
        }
    }

    // Dismiss when clicking outside the card
    MouseArea {
        anchors.fill: parent
        onClicked: {
            root.lastClearedTime = Date.now();
            root.closeAnimated();
        }
    }

    // Dismiss when pressing Escape key
    Shortcut {
        enabled: root.open
        sequence: "Escape"
        onActivated: {
            root.lastClearedTime = Date.now();
            root.closeAnimated();
        }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Card Container with Mornye Liquid Glass Material Surface
    // (Compositor blur handles native background frosting without stacked layers)
    // ─────────────────────────────────────────────────────────────────────────
    GlassPanel {
        id: cardRect

        x: Math.round(root.cardX)
        y: Math.round(root.cardY)
        width: root.contentWidth
        height: root.contentHeight
        radius: Appearance.popupRadius > 0 ? Appearance.popupRadius : 14
        opacity: root.animProgress
        scale: 0.96 + (0.04 * root.animProgress)
        transformOrigin: Appearance.barIsBottom ? Item.Bottom : (Appearance.barIsLeft ? Item.Left : (Appearance.barIsRight ? Item.Right : Item.Top))

        HoverHandler {
            id: cardHover
        }

        // Prevent clicks inside the card from closing the popup
        MouseArea {
            anchors.fill: parent
            propagateComposedEvents: true
            onClicked: function(mouse) {
                mouse.accepted = false;
            }
        }

        // Card Header (Optional, default true)
        Item {
            id: headerRect

            visible: root.showDefaultHeader
            opacity: Math.min(1, Math.max(0, (root.animProgress - 0.14) / 0.86))
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: root.showDefaultHeader ? Appearance.popupHeaderHeight : 0

            // Hairline glass border of header
            Rectangle {
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                height: Appearance.borderWidthThin
                color: Qt.rgba(1, 1, 1, 0.14)
            }

            Row {
                anchors.left: parent.left
                anchors.leftMargin: Appearance.spacingLarge
                anchors.verticalCenter: parent.verticalCenter
                spacing: Appearance.spacingMedium

                Text {
                    visible: root.icon.length > 0
                    text: root.icon
                    font.family: Icons.effectiveFont(root.icon)
                    font.pixelSize: Fonts.sizeMedium
                    color: Theme.accent
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: root.title
                    font.family: Fonts.uiFont
                    font.pixelSize: Fonts.sizeMedium
                    font.weight: Fonts.weightBold
                    color: Theme.foreground
                    anchors.verticalCenter: parent.verticalCenter
                }

            }

        }

        // Body Content Container
        Item {
            id: bodyContainer

            opacity: Math.min(1, Math.max(0, (root.animProgress - 0.14) / 0.86))
            anchors.top: root.showDefaultHeader ? headerRect.bottom : parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: root.showDefaultHeader ? Appearance.paddingMedium : Appearance.popupPadding
        }

        transform: Translate {
            x: (1 - root.animProgress) * (Appearance.barIsLeft ? -20 : (Appearance.barIsRight ? 20 : 0))
            y: (1 - root.animProgress) * (Appearance.barIsTop ? -20 : (Appearance.barIsBottom ? 20 : 0))
        }

    }

    mask: Region {
        item: root.hoverOpened ? cardRect : outsideMaskItem
    }

}
