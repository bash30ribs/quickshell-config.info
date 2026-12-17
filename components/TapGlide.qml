import QtQuick

QtObject {
    id: glide

    required property real targetX
    required property real targetWidth
    property bool animationsEnabled: true
    property int fastDuration: 120
    property int slowDuration: 245
    property bool _ready: false
    property real _prevX: 0
    property bool movingRight: true
    property real edgeLeft: glide.targetX
    property real edgeRight: glide.targetX + glide.targetWidth
    readonly property real glideX: Math.min(glide.edgeLeft, glide.edgeRight)
    readonly property real glideWidth: Math.max(0, Math.abs(glide.edgeRight - glide.edgeLeft))

    onTargetXChanged: {
        if (!glide._ready) {
            glide._prevX = glide.targetX;
            return ;
        }
        if (glide.targetX > glide._prevX + 0.5)
            glide.movingRight = true;
        else if (glide.targetX < glide._prevX - 0.5)
            glide.movingRight = false;
        glide._prevX = glide.targetX;
    }
    Component.onCompleted: {
        glide._prevX = glide.targetX;
        Qt.callLater(function() {
            glide._ready = true;
        });
    }

    Behavior on edgeLeft {
        enabled: glide.animationsEnabled && glide._ready

        NumberAnimation {
            duration: glide.movingRight ? glide.slowDuration : glide.fastDuration
            easing.type: glide.movingRight ? Easing.OutQuart : Easing.OutCubic
        }

    }

    Behavior on edgeRight {
        enabled: glide.animationsEnabled && glide._ready

        NumberAnimation {
            duration: glide.movingRight ? glide.fastDuration : glide.slowDuration
            easing.type: glide.movingRight ? Easing.OutCubic : Easing.OutQuart
        }

    }

}
