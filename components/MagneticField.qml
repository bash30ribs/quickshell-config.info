import QtQuick

QtObject {
    id: mag

    required property bool hovered
    property bool pressed: false
    property real pointerX: 0
    property real pointerY: 0
    required property real targetWidth
    required property real targetHeight
    property real containerShift: 3
    property real labelShift: 5.5
    readonly property real normX: (mag.hovered && !mag.pressed && mag.targetWidth > 0) ? Math.max(-1, Math.min(1, ((mag.pointerX / mag.targetWidth) - 0.5) * 2)) : 0
    readonly property real normY: (mag.hovered && !mag.pressed && mag.targetHeight > 0) ? Math.max(-1, Math.min(1, ((mag.pointerY / mag.targetHeight) - 0.5) * 2)) : 0
    property real containerX: mag.normX * mag.containerShift
    property real containerY: mag.normY * mag.containerShift * 0.8
    property real labelX: mag.normX * mag.labelShift
    property real labelY: mag.normY * mag.labelShift * 0.85

    Behavior on containerX {
        NumberAnimation {
            duration: 120
            easing.type: Easing.OutCubic
        }

    }

    Behavior on containerY {
        NumberAnimation {
            duration: 120
            easing.type: Easing.OutCubic
        }

    }

    Behavior on labelX {
        NumberAnimation {
            duration: 120
            easing.type: Easing.OutCubic
        }

    }

    Behavior on labelY {
        NumberAnimation {
            duration: 120
            easing.type: Easing.OutCubic
        }

    }

}
