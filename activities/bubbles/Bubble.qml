import QtQuick
import ClickLearn

Item {
    id: bubble

    property real size: 100
    property color tint: Theme.accent(3)
    property real riseMs: 6000
    property bool hoverPops: false
    property bool done: false

    signal popped()

    width: size
    height: size

    function pop() {
        if (done)
            return
        done = true
        rise.stop()
        Sfx.play("pop")
        popped()
        popAnim.start()
    }

    Rectangle {
        id: ball
        anchors.fill: parent
        radius: width / 2
        color: Theme.alpha(bubble.tint, 0.28)
        border.color: bubble.tint
        border.width: Math.max(3, bubble.size * 0.06)

        // shine
        Rectangle {
            x: parent.width * 0.2; y: parent.height * 0.16
            width: parent.width * 0.26; height: parent.height * 0.16
            radius: height / 2
            rotation: -35
            color: "white"
            opacity: 0.85
        }
        Rectangle {
            x: parent.width * 0.16; y: parent.height * 0.36
            width: parent.width * 0.08; height: width
            radius: width / 2
            color: "white"
            opacity: 0.7
        }
    }

    NumberAnimation on y {
        id: rise
        to: -bubble.size
        duration: bubble.riseMs
        onFinished: if (!bubble.done) bubble.destroy()
    }

    // a gentle side-to-side wobble
    transform: Translate { id: wobble }
    SequentialAnimation {
        loops: Animation.Infinite
        running: !bubble.done
        NumberAnimation { target: wobble; property: "x"; to: bubble.size * 0.15; duration: 1400; easing.type: Easing.InOutSine }
        NumberAnimation { target: wobble; property: "x"; to: -bubble.size * 0.15; duration: 1400; easing.type: Easing.InOutSine }
    }

    ParallelAnimation {
        id: popAnim
        NumberAnimation { target: ball; property: "scale"; to: 1.5; duration: 160; easing.type: Easing.OutQuad }
        NumberAnimation { target: ball; property: "opacity"; to: 0; duration: 160 }
        onFinished: bubble.destroy()
    }

    // Circular hit area.
    function inside(p) {
        const dx = p.x - width / 2, dy = p.y - height / 2
        return dx * dx + dy * dy <= (width / 2) * (width / 2)
    }

    HoverHandler {
        id: hover
        enabled: bubble.hoverPops && !bubble.done
        onPointChanged: if (hovered && bubble.inside(point.position)) bubble.pop()
    }
    TapHandler {
        enabled: !bubble.done
        onPressedChanged: if (pressed && bubble.inside(point.position)) bubble.pop()
    }
}
