import QtQuick
import ClickLearn

// `count` dots laid out like dice faces (up to 6) or in rows of five,
// for visual counting. Set `crossed` to strike out the last n dots.
Item {
    id: dots

    property int count: 3
    property int crossed: 0
    property color color: Theme.accent(3)
    property real dotSize: Math.min(width, height) / 3.4

    readonly property var dice: [
        [],
        [[1, 1]],
        [[0, 0], [2, 2]],
        [[0, 0], [1, 1], [2, 2]],
        [[0, 0], [2, 0], [0, 2], [2, 2]],
        [[0, 0], [2, 0], [1, 1], [0, 2], [2, 2]],
        [[0, 0], [2, 0], [0, 1], [2, 1], [0, 2], [2, 2]]
    ]
    readonly property bool asDice: count <= 6
    readonly property int perRow: 5
    readonly property real cell: asDice ? Math.min(width, height) / 3
                                        : Math.min(width / perRow, height / Math.ceil(count / perRow))

    Repeater {
        model: dots.count
        delegate: Rectangle {
            required property int index
            // count and asDice can change a moment apart (e.g. 5 -> 8), so
            // look the face up defensively and fall back to rows
            readonly property var pos: {
                const face = dots.asDice ? dots.dice[dots.count] : undefined
                return face && face[index] ? face[index]
                                           : [index % dots.perRow, Math.floor(index / dots.perRow)]
            }
            readonly property real gridW: dots.asDice ? dots.cell * 3 : dots.cell * Math.min(dots.count, dots.perRow)
            readonly property real gridH: dots.asDice ? dots.cell * 3 : dots.cell * Math.ceil(dots.count / dots.perRow)
            readonly property bool isCrossed: index >= dots.count - dots.crossed
            width: Math.min(dots.dotSize, dots.cell * 0.8)
            height: width
            radius: width / 2
            x: (dots.width - gridW) / 2 + (pos[0] + 0.5) * dots.cell - width / 2
            y: (dots.height - gridH) / 2 + (pos[1] + 0.5) * dots.cell - height / 2
            color: isCrossed ? "transparent" : dots.color
            border.color: dots.color
            border.width: isCrossed ? Math.max(2, width * 0.12) : 0

            Rectangle {
                visible: parent.isCrossed
                anchors.centerIn: parent
                width: parent.width * 1.2
                height: Math.max(2, parent.width * 0.14)
                radius: height / 2
                rotation: -45
                color: Theme.bad
            }
        }
    }
}
