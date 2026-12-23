import QtQuick
import ClickLearn

// Star bursts for success. Lives on top of an ActivityBase.
Item {
    id: fb

    function burst(px, py, count) {
        burstComponent.createObject(fb, { x: px, y: py, count: count || 8 })
    }

    Component {
        id: burstComponent

        Item {
            id: b
            property int count: 8
            property real t: 0
            readonly property real reach: Math.min(fb.width, fb.height) * 0.16

            Repeater {
                model: b.count
                delegate: ShapeItem {
                    required property int index
                    readonly property real angle: index * 2 * Math.PI / b.count + 0.3
                    kind: index % 3 === 0 ? "heart" : "star"
                    color: Theme.accent(index + 1)
                    width: b.reach * 0.32
                    height: width
                    x: Math.cos(angle) * b.reach * b.t - width / 2
                    y: Math.sin(angle) * b.reach * b.t - height / 2 - b.reach * 0.3 * b.t * b.t
                    rotation: b.t * 120
                    opacity: 1 - b.t * b.t
                    scale: 0.4 + b.t
                }
            }

            NumberAnimation on t {
                from: 0; to: 1
                duration: 800
                easing.type: Easing.OutCubic
                onFinished: b.destroy()
            }
        }
    }
}
