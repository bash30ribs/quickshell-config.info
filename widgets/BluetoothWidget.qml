import "../components"
import "../services"
import "../theme"
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

Item {
    id: root

    required property BluetoothService service
    property int iconSize: Appearance.bluetoothIconSize
    property double lastAutoScanAt: 0

    function toggle() {
        btPopup.toggle();
    }

    implicitWidth: btButton.implicitWidth
    implicitHeight: btButton.implicitHeight
    width: implicitWidth
    height: implicitHeight

    BarButton {
        id: btButton

        icon: root.service.icon
        iconSize: root.iconSize
        text: {
            if (!root.service.bluetoothEnabled)
                return "Off";

            if (root.service.connectedDevices.length > 0) {
                if (Appearance.barIsVertical)
                    return root.service.connectedDevices.length + " dev";

                var dev = root.service.connectedDevices[0];
                var name = (dev && dev.name) ? dev.name : "Device";
                if (name.length > 10)
                    name = name.slice(0, 9) + "…";

                return root.service.connectedDevices.length > 1 ? (name + " (+" + (root.service.connectedDevices.length - 1) + ")") : name;
            }
            return "";
        }
        accentActive: root.service.connectedDevices.length > 0
        customColor: root.service.bluetoothEnabled ? (root.service.connectedDevices.length > 0 ? Theme.accent : Theme.bright_foreground) : Theme.muted
        active: btPopup.open
        onClicked: root.toggle()
    }

    Connections {
        function onRequestToggleMenu() {
            root.toggle();
        }

        target: root.service
    }

    PopupCard {
        id: btPopup

        anchorItem: btButton
        showDefaultHeader: false
        contentWidth: 330
        contentHeight: root.service.bluetoothEnabled ? 340 : 110
        onOpenChanged: {
            if (btPopup.open) {
                root.service.refresh();
                if (root.service.bluetoothEnabled && !root.service.scanning && (Date.now() - root.lastAutoScanAt > 6000)) {
                    root.lastAutoScanAt = Date.now();
                    root.service.scan();
                }
            }
        }

        Binding {
            target: root.service
            property: "menuOpen"
            value: btPopup.open
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 10

            // ── Hero Header ───────────────────────────────────────────
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Text {
                    text: root.service.connectedDevices.length > 0 ? "󰂱" : (root.service.bluetoothEnabled ? "󰂯" : "󰂲")
                    font.family: Icons.effectiveFont(text)
                    font.pixelSize: 22
                    color: root.service.bluetoothEnabled ? Theme.accent : Theme.muted
                    opacity: root.service.bluetoothEnabled ? 1 : 0.6
                    Layout.alignment: Qt.AlignVCenter
                }

                Column {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 2

                    Text {
                        text: "Bluetooth"
                        font.family: Fonts.uiFont
                        font.pixelSize: 14
                        font.bold: true
                        color: Theme.foreground
                    }

                    Text {
                        text: root.service.heroSubtitle
                        font.family: Fonts.uiFont
                        font.pixelSize: 9
                        font.bold: true
                        color: Theme.glassLabel
                    }

                }

                ToggleSwitch {
                    Layout.alignment: Qt.AlignVCenter
                    checked: root.service.bluetoothEnabled
                    onToggled: root.service.togglePower()
                }

            }

            // ── Header Divider ────────────────────────────────────────
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Qt.rgba(1, 1, 1, 0.12)
            }

            // ── Bluetooth Turned Off Message ──────────────────────────
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: !root.service.bluetoothEnabled

                Text {
                    anchors.centerIn: parent
                    text: "Turn Bluetooth on to scan"
                    font.family: Fonts.uiFont
                    font.pixelSize: 11
                    color: Theme.glassLabel
                }

            }

            // ── Enabled Content Container ─────────────────────────────
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: root.service.bluetoothEnabled

                ScrollView {
                    anchors.fill: parent
                    clip: true
                    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                    ScrollBar.vertical.policy: ScrollBar.AsNeeded

                    Column {
                        width: parent.width
                        spacing: 10

                        // ── Connected Devices Section ─────────────────
                        Column {
                            width: parent.width
                            spacing: 6
                            visible: root.service.connectedDevices.length > 0

                            Text {
                                text: "CONNECTED"
                                font.family: Fonts.uiFont
                                font.pixelSize: 10
                                font.bold: true
                                font.letterSpacing: 1
                                color: Theme.glassLabel
                            }

                            Repeater {
                                model: root.service.connectedDevices

                                delegate: Rectangle {
                                    required property var modelData

                                    width: parent.width
                                    height: 44
                                    radius: Appearance.radiusSmall
                                    color: Qt.rgba(1, 1, 1, 0.08)
                                    border.color: Qt.rgba(1, 1, 1, 0.12)
                                    border.width: 1

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 10
                                        anchors.rightMargin: 8
                                        spacing: 10

                                        Text {
                                            text: "󰂱"
                                            font.family: Icons.effectiveFont("󰂱")
                                            font.pixelSize: 16
                                            color: Theme.accent
                                            Layout.alignment: Qt.AlignVCenter
                                        }

                                        Column {
                                            Layout.fillWidth: true
                                            Layout.alignment: Qt.AlignVCenter
                                            spacing: 1

                                            Text {
                                                text: modelData.name || modelData.mac
                                                font.family: Fonts.uiFont
                                                font.pixelSize: 11
                                                font.bold: true
                                                color: Theme.foreground
                                                elide: Text.ElideRight
                                                Layout.fillWidth: true
                                            }

                                            Text {
                                                text: modelData.battery || "Connected"
                                                font.family: Fonts.uiFont
                                                font.pixelSize: 9
                                                color: Theme.muted
                                            }

                                        }

                                        // Disconnect Button
                                        Rectangle {
                                            Layout.preferredWidth: 24
                                            Layout.preferredHeight: 24
                                            Layout.alignment: Qt.AlignVCenter
                                            radius: Appearance.radiusSmall
                                            color: disMouse.containsMouse ? Qt.rgba(1, 0.3, 0.3, 0.2) : Qt.rgba(1, 1, 1, 0.06)
                                            border.color: disMouse.containsMouse ? Theme.red : Qt.rgba(1, 1, 1, 0.12)
                                            border.width: 1

                                            Text {
                                                anchors.centerIn: parent
                                                text: "󰅙"
                                                font.family: Icons.effectiveFont("󰅙")
                                                font.pixelSize: 12
                                                color: disMouse.containsMouse ? Theme.red : Theme.muted
                                            }

                                            MouseArea {
                                                id: disMouse

                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.service.disconnectDevice(modelData.mac)
                                            }

                                        }

                                    }

                                }

                            }

                        }

                        // Divider after Connected
                        Rectangle {
                            width: parent.width
                            height: 1
                            color: Qt.rgba(1, 1, 1, 0.12)
                            visible: root.service.connectedDevices.length > 0 && (root.service.pairedDevices.length > 0 || root.service.availableDevices.length > 0)
                        }

                        // ── Saved Devices Section ────────────────────
                        Column {
                            width: parent.width
                            spacing: 4
                            visible: root.service.pairedDevices.length > 0

                            Text {
                                text: "SAVED DEVICES"
                                font.family: Fonts.uiFont
                                font.pixelSize: 10
                                font.bold: true
                                font.letterSpacing: 1
                                color: Theme.glassLabel
                            }

                            Repeater {
                                model: root.service.pairedDevices

                                delegate: Rectangle {
                                    id: pairedRow

                                    required property var modelData
                                    readonly property bool isConnecting: root.service.connectingMac === modelData.mac
                                    readonly property bool hasError: root.service.actionErrorMac === modelData.mac

                                    width: parent.width
                                    height: 44
                                    radius: Appearance.radiusSmall
                                    color: isConnecting ? Theme.withAlpha(Theme.accent, 0.18) : (pMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.1) : "transparent")
                                    border.color: isConnecting ? Theme.accent : "transparent"
                                    border.width: isConnecting ? 1 : 0

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 10
                                        anchors.rightMargin: 8
                                        spacing: 10

                                        Text {
                                            text: "󰂯"
                                            font.family: Icons.effectiveFont("󰂯")
                                            font.pixelSize: 14
                                            color: isConnecting ? Theme.accent : Theme.muted
                                            Layout.alignment: Qt.AlignVCenter
                                        }

                                        Column {
                                            Layout.fillWidth: true
                                            Layout.alignment: Qt.AlignVCenter
                                            spacing: 1

                                            Text {
                                                text: modelData.name || modelData.mac
                                                font.family: Fonts.uiFont
                                                font.pixelSize: 11
                                                font.bold: true
                                                color: Theme.foreground
                                                elide: Text.ElideRight
                                                Layout.fillWidth: true
                                            }

                                            Text {
                                                text: pairedRow.isConnecting ? "Connecting..." : (pairedRow.hasError ? root.service.actionErrorMessage : "Offline")
                                                font.family: Fonts.uiFont
                                                font.pixelSize: 9
                                                color: pairedRow.isConnecting ? Theme.accent : (pairedRow.hasError ? Theme.red : Theme.dark_foreground)
                                            }

                                        }

                                        // Connect Button (Button to Progress)
                                        ProgressPillButton {
                                            Layout.alignment: Qt.AlignVCenter
                                            busy: pairedRow.isConnecting
                                            activeState: false
                                            destructiveHover: false
                                            idleText: "Connect"
                                            idleWidth: 56
                                            busyWidth: 74
                                            onClicked: root.service.connectDevice(modelData.mac, true)
                                        }

                                        // Forget Button (Hold to confirm)
                                        HoldConfirmButton {
                                            width: 24
                                            height: 24
                                            glyph: "󰅙"
                                            glyphSize: 12
                                            holdDuration: 650
                                            Layout.alignment: Qt.AlignVCenter
                                            onConfirmed: root.service.forgetDevice(modelData.mac)
                                        }

                                    }

                                    MouseArea {
                                        id: pMouse

                                        anchors.fill: parent
                                        anchors.rightMargin: pairedRow.isConnecting ? 112 : 90
                                        enabled: !pairedRow.isConnecting
                                        hoverEnabled: true
                                        cursorShape: pairedRow.isConnecting ? Qt.ArrowCursor : Qt.PointingHandCursor
                                        onClicked: root.service.connectDevice(modelData.mac, true)
                                    }

                                }

                            }

                        }

                        // Divider after Saved
                        Rectangle {
                            width: parent.width
                            height: 1
                            color: Qt.rgba(1, 1, 1, 0.12)
                            visible: root.service.pairedDevices.length > 0 && (root.service.availableDevices.length > 0 || root.service.scanning)
                        }

                        // ── Available Devices Section (with Skeleton Handoff) ────────
                        Column {
                            readonly property bool hasAvail: root.service.availableDevices.length > 0

                            width: parent.width
                            spacing: 4
                            visible: hasAvail || root.service.scanning

                            Item {
                                width: parent.width
                                height: 16

                                Text {
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "AVAILABLE DEVICES"
                                    font.family: Fonts.uiFont
                                    font.pixelSize: 10
                                    font.bold: true
                                    color: Theme.muted
                                }

                                Text {
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: root.service.scanning
                                    text: "Scanning…"
                                    font.family: Fonts.uiFont
                                    font.pixelSize: 9
                                    color: Theme.accent
                                }

                            }

                            Item {
                                width: parent.width
                                height: (root.service.availableDevices.length > 0) ? availCol.implicitHeight : btSkel.implicitHeight
                                clip: true

                                SkeletonShimmerRow {
                                    id: btSkel

                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    loading: root.service.scanning && root.service.availableDevices.length === 0
                                    hasData: root.service.availableDevices.length > 0
                                    rowCount: 3
                                    rowHeight: 36
                                    rowSpacing: 4
                                    z: 5
                                }

                                Column {
                                    id: availCol

                                    width: parent.width
                                    spacing: 4
                                    opacity: root.service.availableDevices.length > 0 ? 1 : 0

                                    Repeater {
                                        model: root.service.availableDevices

                                        delegate: Rectangle {
                                            id: availRow

                                            required property var modelData
                                            readonly property bool isPairing: root.service.pairingMac === modelData.mac
                                            readonly property bool isConnecting: root.service.connectingMac === modelData.mac
                                            readonly property bool hasError: root.service.actionErrorMac === modelData.mac

                                            width: parent.width
                                            height: (isPairing || isConnecting || hasError) ? 44 : 36
                                            radius: Appearance.radiusSmall
                                            color: (isPairing || isConnecting) ? Theme.withAlpha(Theme.accent, 0.18) : (aMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.1) : "transparent")
                                            border.color: (isPairing || isConnecting) ? Theme.accent : "transparent"
                                            border.width: (isPairing || isConnecting) ? 1 : 0

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: 10
                                                anchors.rightMargin: 8
                                                spacing: 10

                                                Text {
                                                    text: "󰂯"
                                                    font.family: Icons.effectiveFont("󰂯")
                                                    font.pixelSize: 14
                                                    color: (isPairing || isConnecting) ? Theme.accent : Theme.dark_foreground
                                                    Layout.alignment: Qt.AlignVCenter
                                                }

                                                Column {
                                                    Layout.fillWidth: true
                                                    Layout.alignment: Qt.AlignVCenter
                                                    spacing: 1

                                                    Text {
                                                        text: modelData.name || modelData.mac
                                                        font.family: Fonts.uiFont
                                                        font.pixelSize: 11
                                                        color: Theme.foreground
                                                        elide: Text.ElideRight
                                                        Layout.fillWidth: true
                                                    }

                                                    Text {
                                                        visible: availRow.isPairing || availRow.isConnecting || availRow.hasError
                                                        text: availRow.isPairing ? "Pairing..." : (availRow.isConnecting ? "Connecting..." : (availRow.hasError ? root.service.actionErrorMessage : ""))
                                                        font.family: Fonts.uiFont
                                                        font.pixelSize: 9
                                                        color: (availRow.isPairing || availRow.isConnecting) ? Theme.accent : Theme.red
                                                    }

                                                }

                                                // Pair/Connect Button (Button to Progress)
                                                ProgressPillButton {
                                                    Layout.alignment: Qt.AlignVCenter
                                                    busy: availRow.isPairing || availRow.isConnecting
                                                    destructiveHover: false
                                                    idleText: "Pair"
                                                    idleWidth: 48
                                                    busyWidth: 72
                                                    onClicked: root.service.pairDevice(modelData.mac)
                                                }

                                            }

                                            MouseArea {
                                                id: aMouse

                                                anchors.fill: parent
                                                anchors.rightMargin: (availRow.isPairing || availRow.isConnecting) ? 80 : 58
                                                enabled: !availRow.isPairing && !availRow.isConnecting
                                                hoverEnabled: true
                                                cursorShape: (availRow.isPairing || availRow.isConnecting) ? Qt.ArrowCursor : Qt.PointingHandCursor
                                                onClicked: root.service.pairDevice(modelData.mac)
                                            }

                                        }

                                    }

                                    Behavior on opacity {
                                        NumberAnimation {
                                            duration: 220
                                            easing.type: Easing.OutCubic
                                        }

                                    }

                                }

                                Behavior on height {
                                    NumberAnimation {
                                        duration: 200
                                        easing.type: Easing.OutCubic
                                    }

                                }

                            }

                        }

                        // Empty Scanning State
                        Item {
                            width: parent.width
                            height: 40
                            visible: root.service.connectedDevices.length === 0 && root.service.pairedDevices.length === 0 && root.service.availableDevices.length === 0 && !root.service.scanning

                            Text {
                                anchors.centerIn: parent
                                text: "Scanning for devices…"
                                font.family: Fonts.uiFont
                                font.pixelSize: 11
                                color: Theme.dark_foreground
                            }

                        }

                    }

                }

            }

        }

    }

}
