import QtQuick
import ClickLearn

// Paper confetti falling over the whole item. Call rain() to start.
Item {
    id: conf

    property int pieces: 60
    property bool active: false
    clip: true

    function rain() {
        active = false
        active = true
    }

    Repeater {
        model: conf.active ? conf.pieces : 0
        delegate: Rectangle {
            id: piece
            required property int index
            readonly property real drift: Math.random() * 2 - 1
            width: Theme.px(10 + Math.random() * 10)
            height: width * (Math.random() > 0.5 ? 0.45 : 1)
            radius: Math.random() > 0.6 ? width / 2 : 2
            color: Theme.accent(index)
            x: Math.random() * conf.width
            y: -40 - Math.random() * conf.height * 0.6

            NumberAnimation on y {
                to: conf.height + 40
                duration: 2200 + Math.random() * 1600
                easing.type: Easing.InQuad
            }
            NumberAnimation on x {
                to: piece.x + piece.drift * conf.width * 0.15
                duration: 3000
            }
            RotationAnimation on rotation {
                from: 0; to: 360 * (piece.drift > 0 ? 2 : -2)
                duration: 3000
            }
        }
    }
}
