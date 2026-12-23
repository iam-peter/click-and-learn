import QtQuick
import ClickLearn

// Drag and drop: move each shape onto its matching silhouette.
ActivityBase {
    id: act
    relayoutOnResize: true

    property var pieces: []          // [{kind, color, home: {x,y}, target: {x,y}}] in 0..1 coords
    property int placed: 0
    readonly property real pieceSize: Math.min(width, height) / (pieces.length > 4 ? 4.6 : 3.8)

    onRoundStarted: {
        const n = param("count", 3)
        const kinds = Rng.sample(Content.shapes, n)
        const cell = pieceSize * 1.25
        // pieces on the left, homes on the right
        const homes = Rng.scatter(n, width * 0.45, height, cell)
        const targets = Rng.scatter(n, width * 0.45, height, cell)
        const colors = Rng.shuffle([0, 1, 2, 3, 4, 5])
        const list = []
        for (let i = 0; i < n; ++i) {
            list.push({
                kind: kinds[i],
                color: Theme.accent(colors[i]),
                home: Qt.point(homes[i].x, homes[i].y),
                target: Qt.point(width * 0.55 + targets[i].x, targets[i].y)
            })
        }
        placed = 0
        pieces = list
    }

    // divider
    Rectangle {
        x: parent.width * 0.5 - width / 2
        y: parent.height * 0.08
        width: Math.max(4, act.unit * 0.12)
        height: parent.height * 0.84
        radius: width / 2
        color: Theme.line
    }

    // homes
    Repeater {
        model: act.pieces
        delegate: ShapeItem {
            required property var modelData
            kind: modelData.kind
            width: act.pieceSize * 1.08
            height: width
            x: modelData.target.x - width / 2
            y: modelData.target.y - height / 2
            color: act.param("colorHints", true) ? Theme.alpha(modelData.color, 0.32)
                                                  : (Theme.dark ? "#30FFFFFF" : "#1A2A2B47")
        }
    }

    // pieces
    Repeater {
        id: pieceRep
        model: act.pieces
        delegate: ShapeItem {
            id: piece
            required property var modelData
            property bool done: false
            kind: modelData.kind
            color: modelData.color
            width: act.pieceSize
            height: width
            depth: drag.active ? act.pieceSize * 0.1 : act.pieceSize * 0.05
            x: modelData.home.x - width / 2
            y: modelData.home.y - height / 2
            z: drag.active ? 10 : (done ? 0 : 1)
            scale: drag.active ? 1.12 : 1
            Behavior on scale { NumberAnimation { duration: 120 } }

            function moveTo(p) {
                slide.toX = p.x - width / 2
                slide.toY = p.y - height / 2
                slide.restart()
            }

            ParallelAnimation {
                id: slide
                property real toX
                property real toY
                NumberAnimation { target: piece; property: "x"; to: slide.toX; duration: 260; easing.type: Easing.OutBack }
                NumberAnimation { target: piece; property: "y"; to: slide.toY; duration: 260; easing.type: Easing.OutBack }
            }

            DragHandler {
                id: drag
                enabled: !piece.done && !act.locked
                onActiveChanged: {
                    if (active)
                        return
                    const c = Qt.point(piece.x + piece.width / 2, piece.y + piece.height / 2)
                    const t = piece.modelData.target
                    if (Math.hypot(c.x - t.x, c.y - t.y) < act.pieceSize * 0.5) {
                        piece.done = true
                        piece.moveTo(t)
                        Sfx.play("snap")
                        act.placed++
                        if (act.placed === act.pieces.length)
                            act.roundWon(piece)
                    } else {
                        act.miss()
                        piece.moveTo(piece.modelData.home)
                    }
                }
            }
            HoverHandler { cursorShape: piece.done ? Qt.ArrowCursor : (drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor) }
        }
    }
}
