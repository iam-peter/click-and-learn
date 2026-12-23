import QtQuick
import ClickLearn

// Mouse practice: pop rising bubbles by hovering (first level) or clicking.
ActivityBase {
    id: act

    readonly property real speed: param("speed", 1.0)
    readonly property int spawnMs: param("spawnMs", 1300)
    readonly property real bubbleSize: unit * param("size", 2.6)
    readonly property bool hoverPops: param("hover", false)

    onLevelStarted: {
        for (let i = field.children.length - 1; i >= 0; --i)
            field.children[i].destroy()
    }

    Item {
        id: field
        anchors.fill: parent
    }

    Timer {
        interval: act.spawnMs
        repeat: true
        triggeredOnStart: true
        running: act.running
        onTriggered: {
            const b = bubble.createObject(field, {
                size: act.bubbleSize * Rng.uniform(0.85, 1.15),
                x: Rng.uniform(0, field.width - act.bubbleSize),
                y: field.height,
                tint: Theme.accent(Rng.between(0, 5)),
                riseMs: (field.height + act.bubbleSize) / (act.unit * 2.2 * act.speed) * 1000,
                hoverPops: act.hoverPops
            })
            b.popped.connect(() => act.point(b))
        }
    }

    Component {
        id: bubble
        Bubble {}
    }
}
