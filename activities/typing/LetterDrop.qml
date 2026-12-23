import QtQuick
import ClickLearn

// One falling letter in a paper-cut raindrop.
Item {
    id: drop

    property string letter
    property string display: letter
    property real size: 80
    property color tint: Theme.accent(2)
    property real fallMs: 6000
    property bool done: false

    signal landed()

    width: size
    height: size * 1.15

    function catchIt() {
        done = true
        fall.stop()
        caught.start()
    }

    ShapeItem {
        id: body
        anchors.fill: parent
        kind: "drop"
        color: drop.tint
        depth: drop.size * 0.05
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.36
        text: drop.display
        color: Theme.on(drop.tint)
        font.family: Theme.font
        font.pixelSize: drop.size * 0.5
        font.bold: true
    }

    NumberAnimation on y {
        id: fall
        to: drop.parent ? drop.parent.height - drop.height : 0
        duration: drop.fallMs
        onFinished: {
            if (drop.done)
                return
            drop.done = true
            drop.landed()
            splat.start()
        }
    }

    ParallelAnimation {
        id: caught
        NumberAnimation { target: drop; property: "scale"; to: 1.6; duration: 220; easing.type: Easing.OutQuad }
        NumberAnimation { target: drop; property: "opacity"; to: 0; duration: 220 }
        onFinished: drop.destroy()
    }
    SequentialAnimation {
        id: splat
        NumberAnimation { target: drop; property: "scale"; to: 0.8; duration: 120 }
        NumberAnimation { target: drop; property: "opacity"; to: 0; duration: 500 }
        ScriptAction { script: drop.destroy() }
    }
}
