import QtQuick
import ClickLearn
import "ScratchGrid.js" as Grid

// Mouse control with a purpose: rub the silver coating off a scratch card.
// Only what the brush actually touches comes clear, so a card starts fully
// hidden and gives itself away bit by bit.
//   "mode": "reveal" - one picture: scratch it clear ("goal" = fraction)
//           "guess"  - one hidden shape: scratch a little, then tap the
//                      matching choice ("choices" options)
//           "lotto"  - "fields" small fields: uncover the "match" fields
//                      that hold the target (1 = find the star, 3 = find
//                      three the same)
//   "hover": true lets plain mouse movement scratch (for the smallest);
//            otherwise hold the button (or finger) down and rub
//   "brush": brush radius in layout units
ActivityBase {
    id: act

    relayoutOnResize: true

    readonly property string mode: param("mode", "reveal")
    readonly property bool hover: param("hover", false)
    readonly property real brush: unit * param("brush", 0.5)
    readonly property real goal: param("goal", 0.85)

    property var fields: []           // [{x, y, w, h, kind, color, target}]
    property var scene: ({})          // reveal mode: what the picture shows
    property string answer: ""        // guess mode
    property var options: []          // guess mode choices
    property string targetKind: ""    // lotto mode
    property int targetsFound: 0
    readonly property int targetsNeeded: param("match", 3)
    property var revealed: []         // per field
    property real scratched: 0        // coverage of the main field (0..1)
    property int scratchRev: 0        // bumped as coverage changes
    property bool guessReady: false   // choices unlock after a little scratching
    property bool solved: false

    // The card keeps a 4:3 shape and leaves room for the choices below.
    readonly property real reserve: mode === "guess" ? unit * 2.6 : mode === "lotto" ? unit * 1.6 : 0
    readonly property real cardW: Math.min(width * 0.86, (height - reserve) * 0.9 * 4 / 3)
    readonly property real cardH: cardW * 3 / 4

    onRoundStarted: {
        solved = false
        guessReady = false
        targetsFound = 0
        scratched = 0
        const pad = cardW * 0.04
        let f = []
        if (mode === "lotto") {
            const n = param("fields", 6)
            const cols = n <= 4 ? 2 : 3
            const rows = Math.ceil(n / cols)
            const gap = cardW * 0.035
            const fw = (cardW - pad * 2 - gap * (cols - 1)) / cols
            const fh = (cardH - pad * 2 - gap * (rows - 1)) / rows
            // the target appears `match` times; the rest are other symbols,
            // each at most `match - 1` times so only the target completes
            const match = targetsNeeded
            targetKind = match === 1 ? "star" : Rng.pick(Content.shapes)
            const others = Content.shapes.filter(k => k !== targetKind)
            const kinds = []
            for (let i = 0; i < match; ++i)
                kinds.push(targetKind)
            let pool = []
            for (const k of others)
                for (let j = 0; j < Math.max(1, match - 1); ++j)
                    pool.push(k)
            pool = Rng.shuffle(pool)
            while (kinds.length < n)
                kinds.push(pool.pop())
            const order = Rng.shuffle(kinds)
            for (let i = 0; i < n; ++i) {
                const c = i % cols, r = Math.floor(i / cols)
                f.push({ x: pad + c * (fw + gap), y: pad + r * (fh + gap), w: fw, h: fh,
                         kind: order[i], color: kindColor(order[i]), target: order[i] === targetKind })
            }
        } else {
            f.push({ x: pad, y: pad, w: cardW - pad * 2, h: cardH - pad * 2, kind: "", color: "", target: false })
            if (mode === "guess") {
                answer = Rng.pick(Content.shapes)
                options = Rng.choices(answer, Content.shapes, param("choices", 3))
            } else {
                scene = makeScene(f[0].w, f[0].h)
            }
        }
        Grid.init(f, Math.max(6, unit * 0.25))
        revealed = f.map(() => false)
        fields = f
    }

    // Same symbol, same colour, so matching works by shape and colour alike.
    function kindColor(kind) {
        return Theme.accent(Content.shapes.indexOf(kind))
    }

    // A small picture for reveal mode: Pip somewhere, three shapes about.
    function makeScene(w, h) {
        const spots = Rng.shuffle([[0.2, 0.3], [0.5, 0.28], [0.8, 0.3], [0.22, 0.72], [0.52, 0.7], [0.8, 0.72]])
        const shapes = Rng.sample(Content.shapes, 3)
        return {
            pip: { x: spots[0][0], y: spots[0][1], color: Theme.accent(Rng.between(0, 5)), mood: Rng.pick(["happy", "wow", "calm"]) },
            things: shapes.map((k, i) => ({ kind: k, x: spots[i + 1][0], y: spots[i + 1][1],
                                             color: Theme.accent(i + 2), turn: Rng.between(-14, 14) }))
        }
    }

    // ---- scratching

    property int activeField: -1
    property real lastX: 0
    property real lastY: 0

    function fieldAt(x, y) {
        for (let i = 0; i < fields.length; ++i) {
            const f = fields[i]
            if (x >= f.x && x <= f.x + f.w && y >= f.y && y <= f.y + f.h)
                return i
        }
        return -1
    }

    function penDown(x, y) {
        activeField = fieldAt(x, y)
        lastX = x
        lastY = y
        scratchTo(x, y)
    }

    function penUp() {
        activeField = -1
    }

    // Scratch from the last pen position to (x, y) in card coordinates.
    function scratchTo(x, y) {
        if (locked || solved)
            return
        const i = fieldAt(x, y)
        if (i < 0 || i !== activeField) {
            // crossed into another field (or a gap): start afresh there
            activeField = i
            lastX = x
            lastY = y
            if (i < 0)
                return
        }
        const f = fields[i]
        if (revealed[i])
            return
        const x0 = lastX - f.x, y0 = lastY - f.y, x1 = x - f.x, y1 = y - f.y
        lastX = x
        lastY = y
        if (Grid.stroke(i, x0, y0, x1, y1, brush) === 0 && x0 === x1 && y0 === y1)
            return
        const coat = coats.itemAt(i)
        if (coat)
            coat.scratch(x0, y0, x1, y1)
        afterScratch(i)
    }

    function afterScratch(i) {
        const cov = Grid.coverage(i)
        if (i === 0)
            scratched = cov
        scratchRev++
        if (mode === "reveal" && cov >= goal) {
            reveal(0)
            win()
        } else if (mode === "guess" && !guessReady && cov >= 0.04) {
            guessReady = true
        } else if (mode === "lotto" && cov >= 0.5) {
            reveal(i)
            if (fields[i].target) {
                targetsFound++
                Sfx.play("snap")
                if (targetsFound >= targetsNeeded)
                    win()
            } else {
                Sfx.play("flip")
            }
        }
    }

    function reveal(i) {
        if (revealed[i])
            return
        Grid.clearAll(i)
        const r = revealed.slice()
        r[i] = true
        revealed = r
    }

    function choose(kind, button) {
        if (locked || solved || !guessReady)
            return
        if (kind === answer) {
            reveal(0)
            win()
        } else {
            miss(button)
        }
    }

    function win() {
        solved = true
        for (let i = 0; i < fields.length; ++i)
            reveal(i)
        const first = coats.itemAt(0)
        if (mode === "reveal" && first)
            first.cheer()
        roundWon(card)
    }

    // ---- test helpers: scratch a field in rows covering `fraction` of it
    function scratchField(i, fraction) {
        const f = fields[i]
        const step = brush * 1.6
        const rows = Math.ceil(f.h / step)
        const stop = Math.ceil(rows * (fraction === undefined ? 1 : fraction))
        for (let r = 0; r < stop && !solved; ++r) {
            const y = f.y + Math.min(f.h - 1, (r + 0.5) * step)
            penDown(f.x + 1, y)
            for (let x = f.x + 1; x <= f.x + f.w - 1; x += brush)
                scratchTo(x, y)
            penUp()
        }
        return Grid.coverage(i)
    }

    // ---- the card

    Item {
        id: card
        width: act.cardW
        height: act.cardH
        anchors.horizontalCenter: parent.horizontalCenter
        y: (act.height - act.reserve - height) / 2 + (act.mode === "lotto" ? act.reserve : 0)

        Rectangle {
            anchors.fill: parent
            anchors.topMargin: Math.max(3, act.unit * 0.12)
            radius: act.unit * 0.8
            color: Theme.lip(act.accent)
        }
        Rectangle {
            id: face
            anchors.fill: parent
            anchors.bottomMargin: Math.max(3, act.unit * 0.12)
            radius: act.unit * 0.8
            color: act.accent
        }

        Repeater {
            id: coats
            model: act.fields
            delegate: Item {
                id: field
                required property var modelData
                required property int index
                readonly property bool open: act.revealed[index] === true
                x: modelData.x
                y: modelData.y
                width: modelData.w
                height: modelData.h

                function cheer() { pipInScene.cheer() }

                function scratch(x0, y0, x1, y1) {
                    coat.segments.push([x0, y0, x1, y1])
                    coat.requestPaint()
                }

                // what is underneath
                Rectangle {
                    anchors.fill: parent
                    radius: act.unit * 0.45
                    color: Theme.surface
                    clip: true

                    // reveal: a little picture
                    Item {
                        anchors.fill: parent
                        visible: act.mode === "reveal"
                        Repeater {
                            model: act.mode === "reveal" && act.scene.things ? act.scene.things : []
                            delegate: ShapeItem {
                                required property var modelData
                                kind: modelData.kind
                                color: modelData.color
                                width: field.height * 0.26
                                height: width
                                x: modelData.x * field.width - width / 2
                                y: modelData.y * field.height - height / 2
                                rotation: modelData.turn
                            }
                        }
                        Mascot {
                            id: pipInScene
                            height: field.height * 0.36
                            width: height / 1.2
                            color: act.scene.pip ? act.scene.pip.color : Theme.accent(1)
                            mood: act.scene.pip ? act.scene.pip.mood : "happy"
                            x: (act.scene.pip ? act.scene.pip.x : 0.5) * field.width - width / 2
                            y: (act.scene.pip ? act.scene.pip.y : 0.5) * field.height - height / 2
                        }
                    }

                    // guess: one big shape; lotto: a symbol
                    ShapeItem {
                        visible: act.mode !== "reveal"
                        anchors.centerIn: parent
                        width: Math.min(parent.width, parent.height) * (act.mode === "guess" ? 0.62 : 0.6)
                        height: width
                        kind: act.mode === "guess" ? (act.answer || "circle") : (field.modelData.kind || "circle")
                        color: act.mode === "guess" ? act.accentFor(act.answer) : field.modelData.color
                        scale: act.mode === "lotto" && field.open ? 1 : (act.mode === "lotto" ? 0.85 : 1)
                        Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutBack } }
                    }
                }

                // the silver coating
                Canvas {
                    id: coat
                    anchors.fill: parent
                    property var segments: []
                    property bool fresh: true
                    opacity: field.open ? 0 : 1
                    Behavior on opacity { NumberAnimation { duration: 450 } }
                    onWidthChanged: { fresh = true; requestPaint() }
                    onHeightChanged: { fresh = true; requestPaint() }
                    Component.onCompleted: requestPaint()

                    onPaint: {
                        const ctx = getContext("2d")
                        if (fresh) {
                            fresh = false
                            act.paintCoat(ctx, width, height)
                        }
                        if (segments.length === 0)
                            return
                        ctx.save()
                        ctx.globalCompositeOperation = "destination-out"
                        ctx.lineCap = "round"
                        ctx.lineJoin = "round"
                        ctx.lineWidth = act.brush * 2
                        ctx.strokeStyle = "black"
                        ctx.beginPath()
                        for (const s of segments) {
                            ctx.moveTo(s[0], s[1])
                            ctx.lineTo(s[2] + (s[0] === s[2] && s[1] === s[3] ? 0.01 : 0), s[3])
                        }
                        ctx.stroke()
                        ctx.restore()
                        segments = []
                    }
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: act.hover
            cursorShape: Qt.CrossCursor
            onPressed: (mouse) => act.penDown(mouse.x, mouse.y)
            onPositionChanged: (mouse) => {
                if (pressed)
                    act.scratchTo(mouse.x, mouse.y)
                else if (act.hover) {
                    if (act.activeField < 0)
                        act.penDown(mouse.x, mouse.y)
                    else
                        act.scratchTo(mouse.x, mouse.y)
                }
            }
            onReleased: act.penUp()
            onCanceled: act.penUp()
            onExited: act.penUp()
        }
    }

    // Guess mode shows its shape in one fixed colour per round.
    function accentFor(kind) {
        return kind ? Theme.accent(Content.shapes.indexOf(kind) + 1) : Theme.accent(1)
    }

    // Silver with a soft sheen, a few sparkles and a question mark.
    function paintCoat(ctx, w, h) {
        ctx.clearRect(0, 0, w, h)
        const base = Qt.tint(Theme.surfaceAlt, Theme.alpha(Theme.inkSoft, 0.55))
        const r = Math.min(unit * 0.45, w / 2, h / 2)
        ctx.beginPath()
        ctx.roundedRect(0, 0, w, h, r, r)
        ctx.fillStyle = base
        ctx.fill()
        // diagonal sheen bands
        ctx.save()
        ctx.clip()
        ctx.strokeStyle = Qt.tint(base, Theme.alpha(Theme.surface, 0.35))
        ctx.lineWidth = Math.max(4, unit * 0.5)
        for (let x = -h; x < w; x += unit * 1.6) {
            ctx.beginPath()
            ctx.moveTo(x, h)
            ctx.lineTo(x + h, 0)
            ctx.stroke()
        }
        ctx.restore()
        // a question mark to say "something is under here"
        ctx.fillStyle = Qt.tint(base, Theme.alpha(Theme.ink, 0.18))
        ctx.font = "bold " + Math.round(Math.min(w, h) * 0.5) + "px '" + Theme.font + "'"
        ctx.textAlign = "center"
        ctx.textBaseline = "middle"
        ctx.fillText("?", w / 2, h / 2)
    }

    // ---- lotto: what to look for
    Row {
        visible: act.mode === "lotto"
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: card.top
        anchors.bottomMargin: act.unit * 0.35
        spacing: act.unit * 0.3
        Repeater {
            model: act.mode === "lotto" ? act.targetsNeeded : 0
            delegate: Item {
                required property int index
                width: act.unit * 1.1
                height: width
                Rectangle {
                    anchors.fill: parent
                    radius: width * 0.28
                    color: Theme.surface
                    border.color: Theme.line
                    border.width: 2
                }
                ShapeItem {
                    anchors.centerIn: parent
                    width: parent.width * 0.68
                    height: width
                    kind: act.targetKind || "star"
                    color: act.kindColor(act.targetKind || "star")
                    outlined: index >= act.targetsFound
                    scale: index < act.targetsFound ? 1 : 0.9
                    Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
                }
            }
        }
    }

    // ---- guess: the choices
    Row {
        visible: act.mode === "guess"
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: card.bottom
        anchors.topMargin: act.unit * 0.35
        spacing: act.unit * 0.5
        opacity: act.guessReady ? 1 : 0.35
        Behavior on opacity { NumberAnimation { duration: 250 } }
        Repeater {
            model: act.mode === "guess" ? act.options : []
            delegate: ChunkyButton {
                id: choice
                required property string modelData
                width: act.unit * 2
                height: width
                enabled: act.guessReady
                clickSound: false
                onClicked: act.choose(modelData, choice)
                ShapeItem {
                    anchors.centerIn: parent
                    width: parent.width * 0.58
                    height: width
                    kind: choice.modelData
                    color: Theme.ink
                    outlined: true
                }
            }
        }
    }
}
