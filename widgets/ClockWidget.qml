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
    property Item dayHoverTarget: null
    property date today: new Date()
    property date now: new Date()
    readonly property string todayKey: Model.keyForDate(today)
    property int viewYear: today.getFullYear()
    property int viewMonth: today.getMonth() // 0-indexed
    readonly property date viewDate: new Date(viewYear, viewMonth, 1)
    readonly property bool viewingCurrentMonth: viewYear === today.getFullYear() && viewMonth === today.getMonth()
    readonly property real yearDone: Model.yearProgress(today.getFullYear(), today.getMonth(), today.getDate())
    readonly property int yearDonePercent: Model.yearProgressPercent(today.getFullYear(), today.getMonth(), today.getDate())
    readonly property int dayOfYearNum: Model.dayOfYear(today.getFullYear(), today.getMonth(), today.getDate())
    readonly property int daysLeftInYear: Math.max(0, Model.daysInYear(today.getFullYear()) - root.dayOfYearNum)
    readonly property string isoWeekNum: Model.isoWeekLiteral(today.getFullYear(), today.getMonth(), today.getDate())
    // 0 = Sunday start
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

        anchorItem: Appearance.barIsVertical ? verticalClockButton : (root.dayHoverTarget ? root.dayHoverTarget : clockButton)
        onOpenChanged: {
            if (clockPopup.open) {
                root.goToToday();
                yearRing.requestPaint();
            }
        }
        showDefaultHeader: false
        contentWidth: 530
        contentHeight: 280

        WheelHandler {
            onWheel: function(event) {
                if (event.angleDelta.y === 0)
                    return ;

                root.moveMonth(event.angleDelta.y > 0 ? -1 : 1);
            }
        }

        Row {
            id: calendarSplit

            anchors.fill: parent
            spacing: 16

            // Left Hero Column: Weekday, Display Day, Live Time & Year Progress Ring
            Item {
                width: 172
                height: parent.height

                Column {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.topMargin: 2
                    spacing: 12

                    Column {
                        width: parent.width
                        spacing: 4

                        Text {
                            text: Qt.formatDate(root.today, "dddd").toUpperCase()
                            color: Qt.rgba(1, 1, 1, 0.46)
                            font.family: Fonts.uiFont
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            font.letterSpacing: 1.4
                        }

                        Row {
                            spacing: 10

                            Text {
                                text: String(root.today.getDate())
                                color: Qt.rgba(1, 1, 1, 0.96)
                                font.family: Fonts.uiFont
                                font.pixelSize: 52
                                font.weight: Font.Light
                                lineHeight: 0.9
                                font.features: ({
                                    "tnum": 1
                                })
                            }

                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 1

                                Text {
                                    text: Qt.formatDate(root.today, "MMMM")
                                    color: Qt.rgba(1, 1, 1, 0.92)
                                    font.family: Fonts.uiFont
                                    font.pixelSize: 14
                                    font.weight: Font.DemiBold
                                }

                                Text {
                                    text: Qt.formatDate(root.today, "yyyy")
                                    color: Qt.rgba(1, 1, 1, 0.46)
                                    font.family: Fonts.uiFont
                                    font.pixelSize: 12
                                    font.weight: Font.Normal
                                    font.features: ({
                                        "tnum": 1
                                    })
                                }

                            }

                        }

                    }

                    // Live Clock & ISO Week Meta
                    Column {
                        width: parent.width
                        spacing: 2

                        Text {
                            text: root.formatTime(root.now)
                            color: Qt.rgba(1, 1, 1, 0.9)
                            font.family: Fonts.uiFont
                            font.pixelSize: 22
                            font.weight: Font.Normal
                            font.features: ({
                                "tnum": 1
                            })
                        }

                        Text {
                            text: "W" + root.isoWeekNum + " · Day " + root.dayOfYearNum
                            color: Qt.rgba(1, 1, 1, 0.44)
                            font.family: Fonts.uiFont
                            font.pixelSize: 10
                            font.weight: Font.Medium
                            font.features: ({
                                "tnum": 1
                            })
                        }

                    }

                }

                // Bottom-anchored Year Progress Ring
                Column {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 2
                    spacing: 12

                    Rectangle {
                        width: parent.width
                        height: 1
                        color: Qt.rgba(1, 1, 1, 0.08)
                    }

                    Row {
                        spacing: 12

                        Item {
                            width: 46
                            height: 46

                            Canvas {
                                id: yearRing

                                anchors.fill: parent
                                antialiasing: true
                                onPaint: {
                                    var ctx = getContext("2d");
                                    ctx.clearRect(0, 0, width, height);
                                    var cx = width / 2;
                                    var cy = height / 2;
                                    var r = Math.min(cx, cy) - 3;
                                    ctx.lineWidth = 3;
                                    ctx.lineCap = "round";
                                    ctx.beginPath();
                                    ctx.arc(cx, cy, r, 0, Math.PI * 2, false);
                                    ctx.strokeStyle = "rgba(255, 255, 255, 0.12)";
                                    ctx.stroke();
                                    var p = Math.max(0, Math.min(1, root.yearDone));
                                    if (p > 0.001) {
                                        var start = -Math.PI / 2;
                                        ctx.beginPath();
                                        ctx.arc(cx, cy, r, start, start + Math.PI * 2 * p, false);
                                        ctx.strokeStyle = "rgba(245, 245, 247, 0.94)";
                                        ctx.stroke();
                                    }
                                }

                                Connections {
                                    function onYearDoneChanged() {
                                        yearRing.requestPaint();
                                    }

                                    target: root
                                }

                            }

                            Text {
                                anchors.centerIn: parent
                                text: root.yearDonePercent + "%"
                                color: Qt.rgba(1, 1, 1, 0.92)
                                font.family: Fonts.uiFont
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                                font.features: ({
                                    "tnum": 1
                                })
                            }

                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2

                            Text {
                                text: "Year Progress"
                                color: Qt.rgba(1, 1, 1, 0.9)
                                font.family: Fonts.uiFont
                                font.pixelSize: 11
                                font.weight: Font.Medium
                            }

                            Text {
                                text: root.daysLeftInYear === 1 ? "1 day left" : root.daysLeftInYear + " days left"
                                color: Qt.rgba(1, 1, 1, 0.46)
                                font.family: Fonts.uiFont
                                font.pixelSize: 10
                                font.weight: Font.Normal
                                font.features: ({
                                    "tnum": 1
                                })
                            }

                        }

                    }

                }

            }

            // Hairline Vertical Divider
            Rectangle {
                width: 1
                height: parent.height
                color: Qt.rgba(1, 1, 1, 0.08)
            }

            // Right Column: Month Header & Refined Rounded-Tile Grid (7 × 43 = 301px)
            Column {
                width: 301
                height: parent.height
                spacing: 0

                // Month Title + Optional Today Pill + Arrows
                Item {
                    width: parent.width
                    height: 28

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        text: Qt.formatDate(root.viewDate, "MMMM yyyy")
                        color: Qt.rgba(1, 1, 1, 0.96)
                        font.family: Fonts.uiFont
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                    }

                    Row {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4

                        Rectangle {
                            visible: !root.viewingCurrentMonth
                            anchors.verticalCenter: parent.verticalCenter
                            width: todayLabel.implicitWidth + 16
                            height: 22
                            radius: 11
                            color: todayHover.hovered ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.09)
                            antialiasing: true

                            Text {
                                id: todayLabel

                                anchors.centerIn: parent
                                text: "Today"
                                color: Qt.rgba(1, 1, 1, 0.92)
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
                                color: prevM.containsMouse ? Qt.rgba(1, 1, 1, 0.96) : Qt.rgba(1, 1, 1, 0.56)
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
                                color: nextM.containsMouse ? Qt.rgba(1, 1, 1, 0.96) : Qt.rgba(1, 1, 1, 0.56)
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

                Item {
                    width: 1
                    height: 10
                }

                // Weekday Labels
                Row {
                    spacing: 0

                    Repeater {
                        model: root.weekdays

                        Item {
                            required property string modelData
                            required property int index

                            width: 43
                            height: 22

                            Text {
                                anchors.centerIn: parent
                                text: modelData
                                color: (index === 0 || index === 6) ? Qt.rgba(1, 1, 1, 0.34) : Qt.rgba(1, 1, 1, 0.54)
                                font.family: Fonts.uiFont
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                            }

                        }

                    }

                }

                Item {
                    width: 1
                    height: 4
                }

                // 6 × 7 Rounded-Tile Month Matrix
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

                                width: 43
                                height: 32

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 34
                                    height: 28
                                    radius: 8
                                    antialiasing: true
                                    color: {
                                        if (dayCell.modelData.today)
                                            return Qt.rgba(0.96, 0.96, 0.97, 0.96);

                                        if (dayHover.hovered)
                                            return Qt.rgba(1, 1, 1, 0.09);

                                        return "transparent";
                                    }

                                    Text {
                                        anchors.centerIn: parent
                                        text: dayCell.modelData.day
                                        color: {
                                            if (dayCell.modelData.today)
                                                return "#0a0b0e";

                                            if (!dayCell.modelData.inMonth)
                                                return Qt.rgba(1, 1, 1, 0.2);

                                            if (dayCell.modelData.weekend)
                                                return Qt.rgba(1, 1, 1, 0.52);

                                            return Qt.rgba(1, 1, 1, 0.92);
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

        }

    }

}
