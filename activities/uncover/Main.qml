import QtQuick
import Sprout

// Pointer control: sweep the mouse across a tiled cover to reveal a picture.
ActivityBase {
    id: act

    readonly property int cols: param("cols", 6)
    readonly property int rows: param("rows", 4)
    property int cleared: 0
    property var hidden: []

    // The picture area keeps a 4:3 shape.
    readonly property real boardW: Math.min(width * 0.9, height * 0.95 * 4 / 3)
    readonly property real boardH: boardW * 3 / 4

    onRoundStarted: {
        cleared = 0
        pip.color = Theme.accent(Rng.between(0, 5))
        pip.mood = Rng.pick(["happy", "wow", "calm"])
        const kinds = Rng.sample(Content.shapes, 4)
        hidden = kinds.map((k, i) => ({ kind: k, color: Theme.accent(i + 2) }))
        cover.model = 0
        cover.model = cols * rows
    }

    Item {
        id: board
        anchors.centerIn: parent
        width: act.boardW
        height: act.boardH

        // the picture
        Rectangle {
            anchors.fill: parent
            radius: act.unit * 0.8
            color: Theme.surface
            clip: true

            Repeater {
                model: act.hidden
                delegate: ShapeItem {
                    required property var modelData
                    required property int index
                    kind: modelData.kind
                    color: modelData.color
                    width: board.height * 0.22
                    height: width
                    x: [0.06, 0.78, 0.08, 0.8][index] * board.width
                    y: [0.08, 0.1, 0.66, 0.64][index] * board.height
                    rotation: [-12, 10, 8, -6][index]
                }
            }
            Mascot {
                id: pip
                anchors.centerIn: parent
                height: board.height * 0.7
                width: height / 1.2
            }
        }

        // the cover
        Grid {
            anchors.fill: parent
            columns: act.cols
            Repeater {
                id: cover
                delegate: Item {
                    id: tile
                    required property int index
                    property bool gone: false
                    width: board.width / act.cols
                    height: board.height / act.rows
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: Math.max(1, parent.width * 0.04)
                        radius: width * 0.2
                        color: Qt.lighter(act.accent, (tile.index + Math.floor(tile.index / act.cols)) % 2 ? 1.0 : 1.12)
                        scale: tile.gone ? 0 : 1
                        rotation: tile.gone ? 45 : 0
                        Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.InBack } }
                        Behavior on rotation { NumberAnimation { duration: 260 } }
                    }
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.CrossCursor
            onPositionChanged: (mouse) => act.wipe(mouse.x, mouse.y)
            onPressed: (mouse) => act.wipe(mouse.x, mouse.y)
        }
    }

    function wipe(px, py) {
        if (locked)
            return
        const tw = board.width / cols, th = board.height / rows
        const r = Math.min(tw, th) * param("brush", 0.6)
        let any = false
        for (let i = 0; i < cover.count; ++i) {
            const t = cover.itemAt(i)
            if (!t || t.gone)
                continue
            const cx = (i % cols + 0.5) * tw, cy = (Math.floor(i / cols) + 0.5) * th
            // circle vs rectangle overlap
            const dx = Math.max(Math.abs(px - cx) - tw / 2, 0)
            const dy = Math.max(Math.abs(py - cy) - th / 2, 0)
            if (dx * dx + dy * dy <= r * r) {
                t.gone = true
                cleared++
                any = true
            }
        }
        if (any)
            Sfx.play("flip")
        if (cleared === cols * rows) {
            pip.cheer()
            roundWon(pip)
        }
    }
}
