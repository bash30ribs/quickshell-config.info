import "../theme"
import QtQuick

Item {
    id: skel

    required property bool loading
    required property bool hasData
    property int rowCount: 3
    property int rowHeight: 34
    property int rowSpacing: 4
    property real handoffProgress: skel.hasData ? 1 : 0
    property real sweepPos: -0.45

    Component.onCompleted: {
        if (skel.hasData)
            skel.handoffProgress = 1;

    }
    implicitHeight: (skel.rowCount * skel.rowHeight) + (Math.max(0, skel.rowCount - 1) * skel.rowSpacing)
    height: implicitHeight
    clip: true
    opacity: Math.max(0, 1 - skel.handoffProgress)
    visible: opacity > 0.01 && (skel.loading || skel.handoffProgress < 0.99)
    onHasDataChanged: {
        if (skel.hasData) {
            handoffAnim.restart();
        } else if (skel.loading) {
            handoffAnim.stop();
            skel.handoffProgress = 0;
        }
    }
    onLoadingChanged: {
        if (skel.loading && !skel.hasData) {
            handoffAnim.stop();
            skel.handoffProgress = 0;
        }
    }

    NumberAnimation {
        id: handoffAnim

        target: skel
        property: "handoffProgress"
        from: skel.handoffProgress
        to: 1
        duration: 240
        easing.type: Easing.OutCubic
    }

    Column {
        anchors.fill: parent
        spacing: skel.rowSpacing

        Repeater {
            model: skel.rowCount

            Rectangle {
                required property int index

                width: parent.width
                height: skel.rowHeight
                radius: Appearance.radiusSmall
                color: Qt.rgba(1, 1, 1, 0.04)

                // Shimmer placeholder elements
                Row {
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 10

                    Rectangle {
                        width: 16
                        height: 16
                        radius: 8
                        anchors.verticalCenter: parent.verticalCenter
                        color: Qt.rgba(1, 1, 1, 0.09)
                    }

                    Rectangle {
                        width: index % 2 === 0 ? 118 : 88
                        height: 10
                        radius: 5
                        anchors.verticalCenter: parent.verticalCenter
                        color: Qt.rgba(1, 1, 1, 0.1)
                    }

                }

                Rectangle {
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    width: 48
                    height: 20
                    radius: 6
                    color: Qt.rgba(1, 1, 1, 0.07)
                }

            }

        }

    }

    // Light shimmer sweep that continues across during handoff to unveil real content
    Rectangle {
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: Math.max(70, skel.width * 0.4)
        x: Math.round((skel.width + width) * skel.sweepPos - width)

        gradient: Gradient {
            orientation: Gradient.Horizontal

            GradientStop {
                position: 0
                color: "transparent"
            }

            GradientStop {
                position: 0.5
                color: Qt.rgba(1, 1, 1, 0.13)
            }

            GradientStop {
                position: 1
                color: "transparent"
            }

        }

    }

    NumberAnimation on sweepPos {
        running: skel.visible
        from: -0.45
        to: 1.45
        duration: 1200
        loops: Animation.Infinite
        easing.type: Easing.InOutSine
    }

}
