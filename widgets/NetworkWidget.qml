import "../components"
import "../services"
import "../theme"
import QtQuick
import QtQuick.Layouts
import Quickshell.Wayland

Item {
    id: root

    required property NetworkService service
    property string selectedSsid: ""
    property bool showPasswordInput: false
    property bool showQrView: false
    property int iconSize: Appearance.networkIconSize

    function toggle() {
        netPopup.toggle();
        if (netPopup.open) {
            root.service.menuOpen = true;
            root.service.refresh();
            root.service.scanWifi(false);
            root.showPasswordInput = false;
            root.showQrView = false;
        }
    }

    onSelectedSsidChanged: {
        pwInput.text = "";
    }
    onShowPasswordInputChanged: {
        if (root.showPasswordInput)
            Qt.callLater(function() {
            pwInput.forceActiveFocus();
        });

    }
    implicitWidth: netButton.implicitWidth
    implicitHeight: netButton.implicitHeight
    width: implicitWidth
    height: implicitHeight

    BarButton {
        id: netButton

        icon: root.service.icon
        iconSize: root.iconSize
        text: {
            if (root.service.isEthernet)
                return "LAN";

            if (!root.service.wifiEnabled)
                return "Off";

            if (root.service.isConnected && root.service.currentSsid) {
                if (Appearance.barIsVertical)
                    return root.service.signalStrength > 0 ? (root.service.signalStrength + "%") : "On";

                var ssid = root.service.currentSsid;
                if (ssid.length > 12)
                    ssid = ssid.slice(0, 11) + "…";

                return ssid;
            }
            return root.service.wifiEnabled ? (root.service.scanning ? "Scan…" : "No Net") : "Off";
        }
        accentActive: root.service.isConnected
        active: netPopup.open
        onClicked: {
            root.toggle();
        }
    }

    PopupCard {
        id: netPopup

        anchorItem: netButton
        showDefaultHeader: false
        contentWidth: 360
        contentHeight: root.showQrView ? 420 : (root.showPasswordInput ? 525 : (root.service.isEthernet ? 520 : 470))
        keyboardFocus: root.showPasswordInput ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        preventAutoClose: root.showPasswordInput || root.showQrView
        onOpenChanged: {
            root.service.menuOpen = open;
            if (open) {
                root.service.refresh();
                if (Date.now() - root.service.lastFastScanAt > 1500)
                    root.service.scanWifi(false);

                root.showPasswordInput = false;
                root.showQrView = false;
            } else {
                pwInput.focus = false;
                root.showPasswordInput = false;
                pwInput.text = "";
            }
        }

        Binding {
            target: root.service
            property: "menuOpen"
            value: netPopup.open
        }

        Column {
            anchors.fill: parent
            spacing: 12

            // ================= 1. HEADER ROW =================
            Item {
                width: parent.width
                height: 42

                // Left: Wi-Fi Icon + SSID + Phrase
                Row {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 10

                    Text {
                        text: root.service.icon
                        font.family: Icons.effectiveFont(root.service.icon)
                        font.pixelSize: 26
                        color: Theme.foreground
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2

                        Text {
                            text: {
                                if (root.service.isEthernet)
                                    return "Ethernet";

                                if (!root.service.wifiEnabled)
                                    return "Wi-Fi Off";

                                if (root.service.connectingSsid)
                                    return root.service.connectingSsid;

                                return root.service.currentSsid || "Not Connected";
                            }
                            font.family: Fonts.uiFont
                            font.pixelSize: 15
                            font.bold: true
                            color: Theme.foreground
                            elide: Text.ElideRight
                            width: 140
                        }

                        Text {
                            text: {
                                if (root.service.isEthernet)
                                    return "CONNECTED • PRIORITY";

                                if (!root.service.wifiEnabled)
                                    return "DISABLED";

                                if (root.service.connectingSsid)
                                    return "CONNECTING...";

                                if (root.service.currentSsid)
                                    return root.service.connectionPhrase;

                                return "DISCONNECTED";
                            }
                            font.family: Fonts.uiFont
                            font.pixelSize: 10
                            font.bold: true
                            color: root.service.isEthernet ? Theme.accent : (root.service.connectingSsid ? Theme.accent : Theme.muted)
                        }

                    }

                }

                // Right Actions: QR, Quick Disconnect, Toggle Switch
                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    // Quick Disconnect Button (visible when connected)
                    Rectangle {
                        visible: root.service.isConnected
                        width: 28
                        height: 28
                        radius: Appearance.radiusSmall
                        color: topDisMouse.containsMouse ? Qt.rgba(1, 0.3, 0.3, 0.2) : Qt.rgba(1, 1, 1, 0.06)
                        border.color: topDisMouse.containsMouse ? Theme.red : Qt.rgba(1, 1, 1, 0.12)
                        border.width: 1

                        Text {
                            anchors.centerIn: parent
                            text: "󰌙"
                            font.family: Icons.effectiveFont("󰌙")
                            font.pixelSize: 14
                            color: topDisMouse.containsMouse ? Theme.red : Theme.muted
                        }

                        MouseArea {
                            id: topDisMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (root.service.isEthernet && root.service.interfaceName) {
                                    Quickshell.execDetached(["nmcli", "device", "disconnect", root.service.interfaceName]);
                                    root.service.refresh();
                                } else {
                                    root.service.disconnectNetwork(root.service.currentSsid);
                                }
                            }
                        }

                    }

                    // QR Code Button
                    Rectangle {
                        width: 28
                        height: 28
                        radius: Appearance.radiusSmall
                        color: root.showQrView ? Theme.withAlpha(Theme.accent, 0.22) : (qrMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.06))
                        border.color: root.showQrView ? Theme.accent : Qt.rgba(1, 1, 1, 0.12)
                        border.width: 1

                        Text {
                            anchors.centerIn: parent
                            text: "󰐲"
                            font.family: Icons.effectiveFont("󰐲")
                            font.pixelSize: 16
                            color: root.showQrView ? Theme.accent : Theme.foreground
                        }

                        MouseArea {
                            id: qrMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.showQrView = !root.showQrView;
                                if (root.showQrView)
                                    root.service.generateQr();

                            }
                        }

                    }

                    // Wi-Fi On/Off Rectangular Toggle Switch
                    ToggleSwitch {
                        id: wifiToggle

                        checked: root.service.wifiEnabled
                        onToggled: root.service.toggleWifi()
                    }

                }

            }

            // Divider
            Rectangle {
                width: parent.width
                height: 1
                color: Theme.selection
            }

            // ================= QR CODE OVERLAY VIEW =================
            Item {
                visible: root.showQrView
                width: parent.width
                height: root.showQrView ? 340 : 0

                Column {
                    anchors.centerIn: parent
                    spacing: 12

                    Text {
                        text: "Scan to Join Wi-Fi"
                        font.family: Fonts.uiFont
                        font.pixelSize: 13
                        font.bold: true
                        color: Theme.foreground
                        anchors.horizontalCenter: parent.horizontalCenter
                    }

                    // QR Matrix Canvas Container
                    Rectangle {
                        id: qrBox

                        readonly property int size: root.service.qrSize > 0 ? root.service.qrSize : 1
                        readonly property real cellSize: size > 0 ? (width / size) : 0

                        width: 210
                        height: 210
                        color: Theme.bright_foreground
                        radius: Appearance.radiusSmall
                        anchors.horizontalCenter: parent.horizontalCenter

                        Grid {
                            anchors.fill: parent
                            columns: qrBox.size

                            Repeater {
                                model: qrBox.size * qrBox.size

                                Rectangle {
                                    required property int index
                                    readonly property int r: Math.floor(index / qrBox.size)
                                    readonly property int c: index % qrBox.size

                                    width: qrBox.cellSize
                                    height: qrBox.cellSize
                                    color: (root.service.qrMatrix.length > r && root.service.qrMatrix[r].charAt(c) === "1") ? Theme.darker_background : "transparent"
                                }

                            }

                        }

                        Text {
                            anchors.centerIn: parent
                            visible: root.service.qrLoading
                            text: "Generating QR..."
                            font.family: Fonts.uiFont
                            font.pixelSize: 11
                            color: Theme.darker_background
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: !root.service.qrLoading && root.service.qrSize === 0
                            text: root.service.qrError || "No QR available"
                            font.family: Fonts.uiFont
                            font.pixelSize: 10
                            color: Theme.red
                        }

                    }

                    Text {
                        text: "SSID: " + root.service.currentSsid
                        font.family: Fonts.uiFont
                        font.pixelSize: 11
                        color: Theme.muted
                        anchors.horizontalCenter: parent.horizontalCenter
                    }

                    Rectangle {
                        width: 80
                        height: 26
                        radius: Appearance.radiusSmall
                        color: Theme.dark_background
                        anchors.horizontalCenter: parent.horizontalCenter

                        Text {
                            anchors.centerIn: parent
                            text: "Close"
                            font.family: Fonts.uiFont
                            font.pixelSize: 11
                            color: Theme.foreground
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.showQrView = false
                        }

                    }

                }

            }

            // ================= MAIN NETWORK CONTENT =================
            Column {
                visible: !root.showQrView
                width: parent.width
                spacing: 12

                // --- 1.5. ETHERNET PRIORITY CARD (Visible when Ethernet is active) ---
                Rectangle {
                    visible: root.service.isEthernet
                    width: parent.width
                    height: 52
                    radius: Appearance.radiusSmall
                    color: Qt.rgba(0, 0, 0, 0.22)
                    border.color: Theme.withAlpha(Theme.accent, 0.35)
                    border.width: 1

                    Item {
                        anchors.fill: parent
                        anchors.margins: 8

                        // LAN Icon Pill
                        Rectangle {
                            id: lanIconRect

                            width: 36
                            height: 36
                            radius: Appearance.radiusSmall
                            color: Theme.withAlpha(Theme.accent, 0.2)
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter

                            Text {
                                anchors.centerIn: parent
                                text: "󰈀"
                                font.family: Icons.effectiveFont("󰈀")
                                font.pixelSize: 18
                                color: Theme.accent
                            }

                        }

                        // Right: Live Rates & Ping
                        Column {
                            id: liveRatesCol

                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 1

                            Text {
                                text: "↓ " + root.service.formatRate(root.service.downloadRate)
                                font.family: Fonts.monoFont
                                font.pixelSize: 9
                                font.bold: true
                                color: Theme.accent
                                horizontalAlignment: Text.AlignRight
                                anchors.right: parent.right
                            }

                            Text {
                                text: "↑ " + root.service.formatRate(root.service.uploadRate)
                                font.family: Fonts.monoFont
                                font.pixelSize: 9
                                color: Theme.muted
                                horizontalAlignment: Text.AlignRight
                                anchors.right: parent.right
                            }

                        }

                        // Info Column
                        Column {
                            anchors.left: lanIconRect.right
                            anchors.leftMargin: 10
                            anchors.right: liveRatesCol.left
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2

                            Row {
                                spacing: 6

                                Text {
                                    text: "Wired Ethernet"
                                    font.family: Fonts.uiFont
                                    font.pixelSize: 12
                                    font.bold: true
                                    color: Theme.bright_foreground
                                }

                                Rectangle {
                                    width: 52
                                    height: 14
                                    radius: 3
                                    color: Theme.accent
                                    anchors.verticalCenter: parent.verticalCenter

                                    Text {
                                        anchors.centerIn: parent
                                        text: "PRIORITY"
                                        font.family: Fonts.uiFont
                                        font.pixelSize: 8
                                        font.bold: true
                                        color: Theme.darker_background
                                    }

                                }

                            }

                            Text {
                                text: (root.service.interfaceName ? (root.service.interfaceName + " • ") : "") + (root.service.localIp || "Active") + " (Metric 50)"
                                font.family: Fonts.monoFont
                                font.pixelSize: 9
                                color: Theme.glassLabel
                                elide: Text.ElideRight
                                width: parent.width
                            }

                        }

                    }

                }

                // --- 2. DNS PROVIDER Section (Segmented Buttons) ---
                Column {
                    width: parent.width
                    spacing: 8

                    Text {
                        text: "DNS PROVIDER"
                        font.family: Fonts.uiFont
                        font.pixelSize: 11
                        font.bold: true
                        font.letterSpacing: 1
                        color: Theme.glassLabel
                    }

                    Row {
                        id: dnsRow

                        readonly property int count: root.service.dnsProviders.length
                        readonly property real cellWidth: (width - (spacing * (count - 1))) / count

                        width: parent.width
                        spacing: 5

                        Repeater {
                            model: root.service.dnsProviders

                            Rectangle {
                                id: dnsPill

                                required property string modelData
                                required property int index
                                readonly property bool isActive: (root.service.dnsProvider === modelData)

                                width: dnsRow.cellWidth
                                height: 28
                                radius: Appearance.radiusSmall
                                color: isActive ? Theme.withAlpha(Theme.accent, 0.22) : (dnsMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.06))
                                border.color: isActive ? Theme.accent : (dnsMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.2) : Qt.rgba(1, 1, 1, 0.12))
                                border.width: 1

                                Text {
                                    anchors.centerIn: parent
                                    text: dnsPill.modelData
                                    font.family: Fonts.uiFont
                                    font.pixelSize: 11
                                    font.bold: dnsPill.isActive
                                    color: Theme.foreground
                                }

                                MouseArea {
                                    id: dnsMouse

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.service.setDns(dnsPill.modelData)
                                }

                            }

                        }

                    }

                }

                // Divider
                Rectangle {
                    width: parent.width
                    height: 1
                    color: Theme.selection
                }

                // --- Password Input Overlay (if joining a secured network) ---
                Rectangle {
                    visible: root.showPasswordInput
                    width: parent.width
                    height: root.showPasswordInput ? 72 : 0
                    radius: Appearance.radiusSmall
                    color: Theme.lighter_background
                    border.color: Theme.accent
                    border.width: 1

                    Column {
                        anchors.fill: parent
                        anchors.margins: 8
                        spacing: 6

                        Text {
                            text: "Connect to: " + root.selectedSsid
                            font.family: Fonts.uiFont
                            font.pixelSize: 11
                            font.bold: true
                            color: Theme.accent
                            elide: Text.ElideRight
                            width: parent.width
                        }

                        Row {
                            width: parent.width
                            spacing: 8

                            Rectangle {
                                width: parent.width - 130
                                height: 28
                                radius: Appearance.radiusSmall
                                color: Theme.dark_background
                                border.color: pwInput.activeFocus ? Theme.accent : Theme.selection
                                border.width: 1

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.IBeamCursor
                                    onClicked: pwInput.forceActiveFocus()
                                }

                                TextInput {
                                    id: pwInput

                                    anchors.fill: parent
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8
                                    verticalAlignment: TextInput.AlignVCenter
                                    echoMode: TextInput.Password
                                    font.family: Fonts.monoFont
                                    font.pixelSize: 11
                                    color: Theme.foreground
                                    selectionColor: Theme.selection
                                    selectedTextColor: Theme.bright_foreground
                                    cursorVisible: activeFocus
                                    enabled: root.showPasswordInput && netPopup.open
                                    activeFocusOnPress: true
                                    clip: true
                                    onAccepted: joinBtn.join()
                                    Keys.onPressed: function(event) {
                                        if (event.key === Qt.Key_Escape) {
                                            root.showPasswordInput = false;
                                            pwInput.text = "";
                                            event.accepted = true;
                                        }
                                    }
                                }

                            }

                            Rectangle {
                                id: joinBtn

                                readonly property bool isJoining: root.service.connectingSsid === root.selectedSsid

                                function join() {
                                    if (joinBtn.isJoining)
                                        return ;

                                    root.service.connectToNetwork(root.selectedSsid, pwInput.text);
                                    root.showPasswordInput = false;
                                    pwInput.text = "";
                                }

                                width: isJoining ? 70 : 56
                                height: 28
                                radius: Appearance.radiusSmall
                                color: Theme.accent

                                Text {
                                    anchors.centerIn: parent
                                    text: joinBtn.isJoining ? "Joining…" : "Join"
                                    font.family: Fonts.uiFont
                                    font.pixelSize: 11
                                    font.bold: true
                                    color: Theme.bright_foreground
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    enabled: !joinBtn.isJoining
                                    cursorShape: joinBtn.isJoining ? Qt.ArrowCursor : Qt.PointingHandCursor
                                    onClicked: joinBtn.join()
                                }

                            }

                            Rectangle {
                                width: 56
                                height: 28
                                radius: Appearance.radiusSmall
                                color: Theme.dark_background

                                Text {
                                    anchors.centerIn: parent
                                    text: "Cancel"
                                    font.family: Fonts.uiFont
                                    font.pixelSize: 11
                                    color: Theme.muted
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.showPasswordInput = false;
                                        pwInput.text = "";
                                    }
                                }

                            }

                        }

                    }

                }

                // --- 3. KNOWN NETWORKS Section ---
                Column {
                    width: parent.width
                    spacing: 6
                    visible: root.service.knownNetworks.length > 0

                    Text {
                        text: "KNOWN NETWORKS"
                        font.family: Fonts.uiFont
                        font.pixelSize: 11
                        font.bold: true
                        font.letterSpacing: 1
                        color: Theme.glassLabel
                    }

                    Rectangle {
                        width: parent.width
                        height: Math.min(176, root.service.knownNetworks.length * 44)
                        color: "transparent"
                        clip: true

                        ListView {
                            id: knownList

                            anchors.fill: parent
                            spacing: 2
                            model: root.service.knownNetworks
                            boundsBehavior: Flickable.StopAtBounds

                            delegate: Rectangle {
                                id: knownRow

                                required property var modelData
                                required property int index
                                readonly property bool isConnected: modelData.active
                                readonly property bool isSelected: root.selectedSsid === modelData.ssid
                                readonly property bool isConnecting: root.service.connectingSsid === modelData.ssid
                                readonly property bool hasError: root.service.connectionErrorSsid === modelData.ssid

                                width: knownList.width
                                height: 42
                                radius: Appearance.radiusSmall
                                color: isConnected ? Theme.withAlpha(Theme.accent, 0.18) : (isSelected || isConnecting ? Theme.withAlpha(Theme.accent, 0.12) : (kMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent"))
                                border.color: isConnected ? Theme.accent : (isSelected || isConnecting ? Theme.withAlpha(Theme.accent, 0.35) : "transparent")
                                border.width: (isConnected || isSelected || isConnecting) ? 1 : 0

                                Row {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 10

                                    Text {
                                        text: root.service.wifiIconFor(knownRow.modelData.signal)
                                        font.family: Icons.effectiveFont(text)
                                        font.pixelSize: 16
                                        color: (knownRow.isConnected || knownRow.isConnecting) ? Theme.accent : Theme.foreground
                                        anchors.verticalCenter: parent.verticalCenter
                                    }

                                    Column {
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 1

                                        Text {
                                            text: knownRow.modelData.ssid
                                            font.family: Fonts.uiFont
                                            font.pixelSize: 12
                                            font.bold: knownRow.isConnected
                                            color: Theme.foreground
                                            elide: Text.ElideRight
                                            width: 115
                                        }

                                        Text {
                                            text: knownRow.isConnecting ? "Connecting..." : (knownRow.hasError ? root.service.connectionErrorMessage : (knownRow.isConnected ? (root.service.isEthernet ? "Connected (Standby)" : "Connected") : "Saved"))
                                            font.family: Fonts.uiFont
                                            font.pixelSize: 10
                                            color: knownRow.isConnecting ? Theme.accent : (knownRow.hasError ? Theme.red : (knownRow.isConnected ? (root.service.isEthernet ? Theme.muted : Theme.accent) : Theme.muted))
                                        }

                                    }

                                }

                                // Right Actions: Lock Icon + Connect/Disconnect + Forget
                                Row {
                                    anchors.right: parent.right
                                    anchors.rightMargin: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 6

                                    // Lock icon
                                    Text {
                                        visible: knownRow.modelData.isSecured
                                        text: "󰌾"
                                        font.family: Icons.effectiveFont("󰌾")
                                        font.pixelSize: 12
                                        color: Theme.muted
                                        anchors.verticalCenter: parent.verticalCenter
                                    }

                                    // Connect / Disconnect Button
                                    Rectangle {
                                        id: connBtn

                                        width: knownRow.isConnecting ? 76 : (knownRow.isConnected ? 68 : 54)
                                        height: 24
                                        radius: Appearance.radiusSmall
                                        color: knownRow.isConnecting ? Theme.withAlpha(Theme.accent, 0.2) : (knownRow.isConnected ? (connMouse.containsMouse ? Qt.rgba(1, 0.3, 0.3, 0.2) : Qt.rgba(1, 1, 1, 0.06)) : (connMouse.containsMouse ? Theme.withAlpha(Theme.accent, 0.22) : Qt.rgba(1, 1, 1, 0.06)))
                                        border.color: knownRow.isConnecting ? Theme.accent : (knownRow.isConnected ? (connMouse.containsMouse ? Theme.red : Qt.rgba(1, 1, 1, 0.12)) : (connMouse.containsMouse ? Theme.accent : Qt.rgba(1, 1, 1, 0.12)))
                                        border.width: 1
                                        anchors.verticalCenter: parent.verticalCenter

                                        Text {
                                            anchors.centerIn: parent
                                            text: knownRow.isConnecting ? "Connecting…" : (knownRow.isConnected ? "Disconnect" : "Connect")
                                            font.family: Fonts.uiFont
                                            font.pixelSize: 10
                                            font.bold: true
                                            color: knownRow.isConnecting ? Theme.accent : (knownRow.isConnected ? (connMouse.containsMouse ? Theme.red : Theme.foreground) : (connMouse.containsMouse ? Theme.accent : Theme.foreground))
                                        }

                                        MouseArea {
                                            id: connMouse

                                            anchors.fill: parent
                                            enabled: !knownRow.isConnecting
                                            hoverEnabled: true
                                            cursorShape: knownRow.isConnecting ? Qt.ArrowCursor : Qt.PointingHandCursor
                                            onClicked: {
                                                root.selectedSsid = knownRow.modelData.ssid;
                                                if (knownRow.isConnected)
                                                    root.service.disconnectNetwork(knownRow.modelData.ssid);
                                                else
                                                    root.service.connectToNetwork(knownRow.modelData.ssid, "");
                                            }
                                        }

                                    }

                                    // Forget Button
                                    Rectangle {
                                        id: fgtBtn

                                        width: 48
                                        height: 24
                                        radius: Appearance.radiusSmall
                                        color: fgtMouse.containsMouse ? Qt.rgba(1, 0.3, 0.3, 0.2) : Qt.rgba(1, 1, 1, 0.06)
                                        border.color: fgtMouse.containsMouse ? Theme.red : Qt.rgba(1, 1, 1, 0.12)
                                        border.width: 1
                                        anchors.verticalCenter: parent.verticalCenter

                                        Text {
                                            anchors.centerIn: parent
                                            text: "Forget"
                                            font.family: Fonts.uiFont
                                            font.pixelSize: 10
                                            font.bold: true
                                            color: fgtMouse.containsMouse ? Theme.red : Theme.muted
                                        }

                                        MouseArea {
                                            id: fgtMouse

                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                root.selectedSsid = knownRow.modelData.ssid;
                                                root.service.forgetNetwork(knownRow.modelData.ssid);
                                            }
                                        }

                                    }

                                }

                                MouseArea {
                                    id: kMouse

                                    anchors.fill: parent
                                    anchors.rightMargin: knownRow.isConnecting ? 155 : 135
                                    enabled: !knownRow.isConnecting
                                    hoverEnabled: true
                                    cursorShape: knownRow.isConnecting ? Qt.ArrowCursor : Qt.PointingHandCursor
                                    onClicked: {
                                        root.selectedSsid = knownRow.modelData.ssid;
                                        if (!knownRow.isConnected)
                                            root.service.connectToNetwork(knownRow.modelData.ssid, "");

                                    }
                                }

                            }

                        }

                    }

                }

                // --- 4. OTHER NETWORKS Section ---
                Column {
                    width: parent.width
                    spacing: 6
                    visible: root.service.otherNetworks.length > 0

                    Text {
                        text: "OTHER NETWORKS"
                        font.family: Fonts.uiFont
                        font.pixelSize: 11
                        font.bold: true
                        font.letterSpacing: 1
                        color: Theme.glassLabel
                    }

                    // Scrollable list for other networks
                    Rectangle {
                        width: parent.width
                        height: Math.min(140, root.service.otherNetworks.length * 36)
                        color: "transparent"
                        clip: true

                        ListView {
                            id: otherList

                            anchors.fill: parent
                            spacing: 2
                            model: root.service.otherNetworks
                            boundsBehavior: Flickable.StopAtBounds

                            delegate: Rectangle {
                                id: otherRow

                                required property var modelData
                                required property int index
                                readonly property bool isConnecting: root.service.connectingSsid === modelData.ssid
                                readonly property bool hasError: root.service.connectionErrorSsid === modelData.ssid

                                width: otherList.width
                                height: (isConnecting || hasError) ? 40 : 34
                                radius: Appearance.radiusSmall
                                color: isConnecting ? Theme.withAlpha(Theme.accent, 0.18) : (oMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent")
                                border.color: isConnecting ? Theme.accent : "transparent"
                                border.width: isConnecting ? 1 : 0

                                Row {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 10

                                    Text {
                                        text: root.service.wifiIconFor(otherRow.modelData.signal)
                                        font.family: Icons.effectiveFont(text)
                                        font.pixelSize: 16
                                        color: otherRow.isConnecting ? Theme.accent : Theme.foreground
                                        anchors.verticalCenter: parent.verticalCenter
                                    }

                                    Column {
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 1

                                        Text {
                                            text: otherRow.modelData.ssid
                                            font.family: Fonts.uiFont
                                            font.pixelSize: 12
                                            color: Theme.foreground
                                            font.bold: otherRow.modelData.active
                                            elide: Text.ElideRight
                                            width: (otherRow.isConnecting || otherRow.hasError) ? 140 : 170
                                        }

                                        Text {
                                            visible: otherRow.isConnecting || otherRow.hasError
                                            text: otherRow.isConnecting ? "Connecting..." : (otherRow.hasError ? root.service.connectionErrorMessage : "")
                                            font.family: Fonts.uiFont
                                            font.pixelSize: 9
                                            color: otherRow.isConnecting ? Theme.accent : Theme.red
                                        }

                                    }

                                }

                                // Right Actions: Lock Icon + Connect Button
                                Row {
                                    anchors.right: parent.right
                                    anchors.rightMargin: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 6

                                    // Lock icon
                                    Text {
                                        visible: otherRow.modelData.isSecured
                                        text: "󰌾"
                                        font.family: Icons.effectiveFont("󰌾")
                                        font.pixelSize: 12
                                        color: Theme.muted
                                        anchors.verticalCenter: parent.verticalCenter
                                    }

                                    // Connect Button
                                    Rectangle {
                                        width: otherRow.isConnecting ? 76 : 54
                                        height: 24
                                        radius: Appearance.radiusSmall
                                        color: otherRow.isConnecting ? Theme.withAlpha(Theme.accent, 0.2) : (oConnMouse.containsMouse ? Theme.withAlpha(Theme.accent, 0.22) : Qt.rgba(1, 1, 1, 0.06))
                                        border.color: otherRow.isConnecting ? Theme.accent : (oConnMouse.containsMouse ? Theme.accent : Qt.rgba(1, 1, 1, 0.12))
                                        border.width: 1
                                        anchors.verticalCenter: parent.verticalCenter

                                        Text {
                                            anchors.centerIn: parent
                                            text: otherRow.isConnecting ? "Connecting…" : "Connect"
                                            font.family: Fonts.uiFont
                                            font.pixelSize: 10
                                            font.bold: true
                                            color: (otherRow.isConnecting || oConnMouse.containsMouse) ? Theme.accent : Theme.foreground
                                        }

                                        MouseArea {
                                            id: oConnMouse

                                            anchors.fill: parent
                                            enabled: !otherRow.isConnecting
                                            hoverEnabled: true
                                            cursorShape: otherRow.isConnecting ? Qt.ArrowCursor : Qt.PointingHandCursor
                                            onClicked: {
                                                root.selectedSsid = otherRow.modelData.ssid;
                                                if (otherRow.modelData.isSecured)
                                                    root.showPasswordInput = true;
                                                else
                                                    root.service.connectToNetwork(root.selectedSsid, "");
                                            }
                                        }

                                    }

                                }

                                MouseArea {
                                    id: oMouse

                                    anchors.fill: parent
                                    anchors.rightMargin: otherRow.isConnecting ? 88 : 65
                                    enabled: !otherRow.isConnecting
                                    hoverEnabled: true
                                    cursorShape: otherRow.isConnecting ? Qt.ArrowCursor : Qt.PointingHandCursor
                                    onClicked: {
                                        root.selectedSsid = otherRow.modelData.ssid;
                                        if (otherRow.modelData.isSecured)
                                            root.showPasswordInput = true;
                                        else
                                            root.service.connectToNetwork(root.selectedSsid, "");
                                    }
                                }

                            }

                        }

                    }

                }

            }

        }

    }

}
