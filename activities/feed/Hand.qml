import QtQuick
import ClickLearn

// A cartoon hand showing `count` (0-5) raised fingers, on a 100x110 grid.
// Fingers go up in counting order: index, middle, ring, little, thumb.
Item {
    id: hand

    property int count: 3
    property bool mirrored: false
    property color color: Qt.lighter(Theme.accent(1), Theme.dark ? 1.05 : 1.15)

    readonly property real u: width / 100
    implicitHeight: width * 1.1

    transform: Scale { origin.x: hand.width / 2; xScale: hand.mirrored ? -1 : 1 }

    // the thumb sits on the left, then index, middle, ring and little
    Rectangle {
        readonly property bool up: hand.count >= 5
        x: 17 * hand.u; y: (up ? 38 : 58) * hand.u
        width: 16 * hand.u; height: (up ? 46 : 26) * hand.u
        radius: width / 2
        rotation: up ? -34 : 48
        transformOrigin: Item.Bottom
        color: hand.color
        border.color: Theme.lip(hand.color)
        border.width: 2.5 * hand.u
    }
    Repeater {
        model: 4
        delegate: Rectangle {
            required property int index
            readonly property bool up: index < hand.count
            x: (26 + index * 16) * hand.u
            y: (up ? (index === 1 ? 2 : index === 3 ? 18 : 8) : 40) * hand.u
            width: 15 * hand.u
            height: 64 * hand.u - y
            radius: width / 2
            color: hand.color
            border.color: Theme.lip(hand.color)
            border.width: 2.5 * hand.u
        }
    }
    Rectangle {
        x: 22 * hand.u; y: 50 * hand.u
        width: 70 * hand.u; height: 56 * hand.u
        radius: 24 * hand.u
        color: hand.color
        border.color: Theme.lip(hand.color)
        border.width: 2.5 * hand.u
    }
    // folded fingertips peek over the palm
    Repeater {
        model: 4
        delegate: Rectangle {
            required property int index
            visible: index >= hand.count
            x: (27 + index * 16) * hand.u; y: 50 * hand.u
            width: 13 * hand.u; height: 9 * hand.u
            radius: height / 2
            color: Theme.lip(hand.color)
            opacity: 0.5
        }
    }
}
