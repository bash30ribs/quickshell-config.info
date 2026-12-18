import "../components"
import "../services"
import "../services/ClockModel.js" as Model
import "../theme"
import QtQuick
import QtQuick.Layouts

Item {
    id: root

    property PowerService powerService: null
    property bool timeOnly: false
    property date today: new Date()
    property date now: new Date()
    readonly property string todayKey: Model.keyForDate(today)
    property int viewYear: today.getFullYear()
    property int viewMonth: today.getMonth() // 0-indexed
    readonly property date viewDate: new Date(viewYear, viewMonth, 1)
    readonly property bool viewingCurrentMonth: viewYear === today.getFullYear() && viewMonth === today.getMonth()
    readonly property real yearDone: Model.yearProgress(today.getFullYear(), today.getMonth(), today.getDate())
    readonly property int yearDonePercent: Model.yearProgressPercent(today.getFullYear(), today.getMonth(), today.getDate())
    // 0 = Sunday start (matching screenshot SUN, MON, TUE...)
    readonly property int weekStart: 0
    readonly property var weekdays: ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]
    readonly property var weeks: Model.monthGrid(viewYear, viewMonth, weekStart, todayKey)

    function goToToday() {
        var current = new Date();
        root.now = current;
        root.today = current;
        root.viewYear = current.getFullYear();
        root.viewMonth = current.getMonth();
    }

    function toggle() {
        clockPopup.toggle();
        if (clockPopup.open)
            root.goToToday();

    }

    function moveMonth(delta) {
        var next = Model.stepMonth(viewYear, viewMonth, delta);
        root.viewYear = next.year;
        root.viewMonth = next.month;
    }

    function formatTime(d) {
        var h = String(d.getHours()).padStart(2, "0");
        var m = String(d.getMinutes()).padStart(2, "0");
        return h + ":" + m;
    }

    function formatDayTime(d) {
        var days = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"];
        return days[d.getDay()] + " " + formatTime(d);
    }

    function formatVerticalTime(d) {
        var h = String(d.getHours()).padStart(2, "0");
        var m = String(d.getMinutes()).padStart(2, "0");
        return h + "\n" + m;
    }

    implicitWidth: Appearance.barIsVertical ? Math.max(28, Appearance.barThickness - 10) : clockButton.implicitWidth
    implicitHeight: Appearance.barIsVertical ? Math.max(34, vertClockCol.implicitHeight + 8) : clockButton.implicitHeight
    width: implicitWidth
    height: implicitHeight

    Timer {
        id: minuteSyncTimer

        interval: Math.max(250, ((60 - new Date().getSeconds()) * 1000) - new Date().getMilliseconds() + 50)
        running: true
        repeat: true
        onTriggered: {
            var current = new Date();
            root.now = current;
            if (current.getDate() !== root.today.getDate() || current.getMonth() !== root.today.getMonth() || current.getFullYear() !== root.today.getFullYear())
                root.today = current;

            interval = Math.max(250, ((60 - current.getSeconds()) * 1000) - current.getMilliseconds() + 50);
        }
    }

    BarButton {
        id: clockButton

        visible: !Appearance.barIsVertical
        icon: ""
        text: root.timeOnly ? root.formatTime(root.now) : root.formatDayTime(root.now)
        active: clockPopup.open
        customPadding: 2
        fixedWidth: root.timeOnly ? Fonts.scale(48) : Fonts.scale(112)
        customColor: Qt.rgba(1, 1, 1, 0.9)
        textSize: Fonts.sizeRegular
        onClicked: {
            clockPopup.toggle();
            if (clockPopup.open)
                root.goToToday();

        }
    }

    Rectangle {
        id: verticalClockButton

        readonly property bool isHovered: vertClockMouse.containsMouse

        visible: Appearance.barIsVertical
        anchors.fill: parent
        radius: Appearance.buttonRadius > 0 ? Appearance.radiusMedium : 8
        clip: false
        antialiasing: true
        scale: vertClockMouse.pressed ? 0.95 : 1
        color: "transparent"
        border.width: 0
        border.color: "transparent"

        Column {
            id: vertClockCol

            anchors.centerIn: parent
            spacing: 1

            // Hour
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: String(root.now.getHours()).padStart(2, "0")
                color: Theme.bright_foreground
                font.family: Fonts.uiFont
                font.pixelSize: 12
                font.weight: Font.Bold
                horizontalAlignment: Text.AlignHCenter
            }

            // Minute
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: String(root.now.getMinutes()).padStart(2, "0")
                color: (clockPopup.open || vertClockMouse.containsMouse) ? Theme.accent : Theme.withAlpha(Theme.bright_foreground, 0.72)
                font.family: Fonts.uiFont
                font.pixelSize: 12
                font.weight: Font.Bold
                horizontalAlignment: Text.AlignHCenter
            }

        }

        MouseArea {
            id: vertClockMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                clockPopup.toggle();
                if (clockPopup.open)
                    root.goToToday();

            }
        }

        Behavior on scale {
            NumberAnimation {
                duration: 140
                easing.type: Easing.OutCubic
            }

        }

    }

    PopupCard {
        id: clockPopup

        anchorItem: Appearance.barIsVertical ? verticalClockButton : clockButton
        onOpenChanged: {
            if (clockPopup.open)
                root.goToToday();

        }
        showDefaultHeader: false
        contentWidth: 318
        contentHeight: 374

        WheelHandler {
            onWheel: function(event) {
                if (event.angleDelta.y === 0)
                    return ;

                root.moveMonth(event.angleDelta.y > 0 ? -1 : 1);
            }
        }

        Column {
            id: calendarCol

            anchors.fill: parent
            spacing: 10

            // 1. Minimal Date & Live Time Header
            Item {
                width: parent.width
                height: 44

                Column {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1

                    Text {
                        text: Qt.formatDate(root.today, "dddd").toUpperCase()
                        color: Theme.glassSubtext
                        font.family: Fonts.uiFont
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.2
                    }

                    Text {
                        text: Qt.formatDate(root.today, "MMMM d")
                        color: Theme.bright_foreground
                        font.family: Fonts.uiFont
                        font.pixelSize: 22
                        font.weight: Font.DemiBold
                    }

                }

                // Live time when viewing current month
                Text {
                    visible: root.viewingCurrentMonth
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.formatTime(root.now)
                    color: Theme.glassSubtext
                    font.family: Fonts.uiFont
                    font.pixelSize: 20
                    font.weight: Font.Light
                    font.features: ({
                        "tnum": 1
                    })
                }

                // One-click Today pill when browsing another month
                Rectangle {
                    visible: !root.viewingCurrentMonth
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: todayLabel.implicitWidth + 18
                    height: 24
                    radius: 12
                    color: todayHover.hovered ? Theme.withAlpha(Theme.accent, 0.24) : Theme.withAlpha(Theme.accent, 0.14)
                    border.width: 1
                    border.color: Theme.withAlpha(Theme.accent, 0.35)
                    antialiasing: true

                    Text {
                        id: todayLabel

                        anchors.centerIn: parent
                        text: "Today"
                        color: Theme.accent
                        font.family: Fonts.uiFont
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                    }

                    HoverHandler {
                        id: todayHover
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.goToToday()
                    }

                }

            }

            Rectangle {
                width: parent.width
                height: 1
                color: Qt.rgba(1, 1, 1, 0.08)
            }

            // 2. Fixed-Anchor Month Navigation Header (arrows never shift on month length)
            Item {
                width: parent.width
                height: 26

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: Qt.formatDate(root.viewDate, "MMMM yyyy")
                    color: Theme.bright_foreground
                    font.family: Fonts.uiFont
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    Rectangle {
                        width: 26
                        height: 26
                        radius: 13
                        color: prevM.containsMouse ? Qt.rgba(1, 1, 1, 0.1) : "transparent"
                        antialiasing: true

                        Text {
                            anchors.centerIn: parent
                            text: Icons.useMaterialSymbols ? "chevron_left" : "󰅁"
                            font.family: Icons.effectiveFont(text)
                            font.pixelSize: 16
                            color: prevM.containsMouse ? Theme.bright_foreground : Theme.glassSubtext
                        }

                        MouseArea {
                            id: prevM

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.moveMonth(-1)
                        }

                    }

                    Rectangle {
                        width: 26
                        height: 26
                        radius: 13
                        color: nextM.containsMouse ? Qt.rgba(1, 1, 1, 0.1) : "transparent"
                        antialiasing: true

                        Text {
                            anchors.centerIn: parent
                            text: Icons.useMaterialSymbols ? "chevron_right" : "󰅂"
                            font.family: Icons.effectiveFont(text)
                            font.pixelSize: 16
                            color: nextM.containsMouse ? Theme.bright_foreground : Theme.glassSubtext
                        }

                        MouseArea {
                            id: nextM

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.moveMonth(1)
                        }

                    }

                }

            }

            // 3. Clean 7-Column Calendar Grid (42px × 7 = 294px exact)
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 2

                Row {
                    spacing: 0

                    Repeater {
                        model: root.weekdays

                        Item {
                            required property string modelData
                            required property int index

                            width: 42
                            height: 20

                            Text {
                                anchors.centerIn: parent
                                text: modelData
                                color: (index === 0 || index === 6) ? Qt.rgba(1, 1, 1, 0.38) : Theme.glassSubtext
                                font.family: Fonts.uiFont
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                                font.letterSpacing: 0.5
                            }

                        }

                    }

                }

                Repeater {
                    model: root.weeks

                    Row {
                        id: weekRow

                        required property var modelData

                        spacing: 0

                        Repeater {
                            model: weekRow.modelData.days

                            Item {
                                id: dayCell

                                required property var modelData

                                width: 42
                                height: 30

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 28
                                    height: 28
                                    radius: 14
                                    antialiasing: true
                                    color: {
                                        if (dayCell.modelData.today)
                                            return Theme.accent;

                                        if (dayHover.hovered)
                                            return Qt.rgba(1, 1, 1, 0.09);

                                        return "transparent";
                                    }

                                    Text {
                                        anchors.centerIn: parent
                                        text: dayCell.modelData.day
                                        color: {
                                            if (dayCell.modelData.today)
                                                return Theme.dark_background;

                                            if (!dayCell.modelData.inMonth)
                                                return Qt.rgba(1, 1, 1, 0.22);

                                            if (dayCell.modelData.weekend)
                                                return Qt.rgba(1, 1, 1, 0.58);

                                            return Theme.bright_foreground;
                                        }
                                        font.family: Fonts.uiFont
                                        font.pixelSize: 12
                                        font.weight: dayCell.modelData.today ? Font.Bold : Font.Medium
                                        font.features: ({
                                            "tnum": 1
                                        })
                                    }

                                    HoverHandler {
                                        id: dayHover
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        enabled: !dayCell.modelData.inMonth
                                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked: {
                                            root.viewYear = dayCell.modelData.year;
                                            root.viewMonth = dayCell.modelData.month;
                                        }
                                    }

                                }

                            }

                        }

                    }

                }

            }

            Rectangle {
                width: parent.width
                height: 1
                color: Qt.rgba(1, 1, 1, 0.08)
            }

            // 4. Minimal Footer: ISO Week, Day of Year & Year Progress
            Item {
                width: parent.width
                height: 16

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "W" + Model.isoWeekLiteral(root.today.getFullYear(), root.today.getMonth(), root.today.getDate()) + " · Day " + Model.dayOfYear(root.today.getFullYear(), root.today.getMonth(), root.today.getDate())
                    color: Theme.glassSubtext
                    font.family: Fonts.uiFont
                    font.pixelSize: 10
                    font.weight: Font.Medium
                    font.features: ({
                        "tnum": 1
                    })
                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 7

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 72
                        height: 3
                        radius: 1.5
                        color: Qt.rgba(1, 1, 1, 0.12)

                        Rectangle {
                            height: parent.height
                            radius: parent.radius
                            width: Math.round(parent.width * root.yearDone)
                            color: Theme.accent

                            Behavior on width {
                                NumberAnimation {
                                    duration: 160
                                    easing.type: Easing.OutCubic
                                }

                            }

                        }

                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.yearDonePercent + "%"
                        color: Theme.glassSubtext
                        font.family: Fonts.uiFont
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                        font.features: ({
                            "tnum": 1
                        })
                    }

                }

            }

        }

    }

}
