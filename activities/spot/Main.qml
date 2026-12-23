import QtQuick
import ClickLearn
import "Scene.js" as Scene

// Spot the Difference: two garden pictures, the second differs in a few
// places. Tap a difference in either picture to circle it in both.
// Level keys:
//   "diffs":   how many differences
//   "objects": how many things in the garden
//   "kinds":   which differences may appear: missing, extra, colour, size,
//              moved, flip
//   "scale":   size of the things (1 = big)
//   "subtle":  prefer small things, smaller changes
ActivityBase {
    id: act

    property var leftObjs: []
    property var rightObjs: []
    property var diffs: []
    property var found: []
    readonly property int foundCount: found.filter(f => f).length
    property bool cooling: false        // short pause after a wrong tap
    property int misses: 0              // counted for tests

    onRoundStarted: newRound()

    function newRound() {
        const r = Scene.generate({
            objects: param("objects", 8),
            diffs: param("diffs", 3),
            kinds: param("kinds", ["missing"]),
            scale: param("scale", 1),
            subtle: param("subtle", false)
        })
        leftObjs = r.left
        rightObjs = r.right
        diffs = r.diffs
        found = r.diffs.map(() => false)
        cooling = false
        cooldown.stop()
    }

    // A tap at scene coordinates (sx, sy) in picture `side` (0 or 1).
    // Returns "found", "again", "miss" or "ignored", for tests.
    function tap(side, sx, sy) {
        if (locked || cooling || diffs.length === 0)
            return "ignored"
        const i = Scene.diffAt(diffs, found, sx, sy)
        if (i === -2)
            return "again"
        if (i < 0) {
            misses++
            const v = side ? viewB : viewA
            missMark.show(v.mapToItem(act, v.frame + sx * v.k, v.frame + sy * v.k))
            miss(missMark)
            cooling = true
            cooldown.restart()
            return "miss"
        }
        const f = found.slice()
        f[i] = true
        found = f
        const ring = (side ? viewB : viewA).ring(i)
        if (foundCount === diffs.length) {
            roundWon(ring)
        } else {
            Sfx.play("pop")
            sparkle(ring, 4)
        }
        return "found"
    }

    // ---- test helpers (used by scripted runs)

    // Tap the middle of difference k in picture `side`.
    function tapDiff(k, side) {
        const b = diffs[k].boxes[side % diffs[k].boxes.length]
        return tap(side, (b.x0 + b.x1) / 2, (b.y0 + b.y1) / 2)
    }
    function stateText() {
        return JSON.stringify({ level: level, round: round, diffs: diffs.length,
                                found: foundCount, misses: misses, locked: locked,
                                types: diffs.map(d => d.type) })
    }
    // Generates `n` rounds for every level and checks them; taps each
    // difference (in a random picture) and random empty spots through
    // the same hit test the game uses. Returns a summary.
    function selfTest(n) {
        const levels = manifest.levels || []
        const out = []
        let problems = 0
        for (let l = 0; l < levels.length; ++l) {
            const L = levels[l]
            const want = L.diffs || 3
            let bad = 0, missOk = 0, missBad = 0
            for (let r = 0; r < n; ++r) {
                const g = Scene.generate({ objects: L.objects || 8, diffs: want, kinds: L.kinds || ["missing"],
                                           scale: L.scale || 1, subtle: !!L.subtle })
                const v = Scene.validate(g, want)
                const f = g.diffs.map(() => false)
                // random spots outside every difference are misses
                for (let t = 0; t < 20; ++t) {
                    const x = Math.random() * 4, y = Math.random() * 3
                    const inAny = g.diffs.some(d => d.boxes.some(b => x >= b.x0 && x <= b.x1 && y >= b.y0 && y <= b.y1))
                    const res = Scene.diffAt(g.diffs, f, x, y)
                    if (!inAny) { if (res === -1) missOk++; else missBad++ }
                }
                // unchanged objects (centre) are misses unless inside a target
                for (const o of g.left) {
                    if (g.diffs.some(d => d.id === o.id)) continue
                    if (g.diffs.some(d => d.boxes.some(b => o.x >= b.x0 && o.x <= b.x1 && o.y >= b.y0 && o.y <= b.y1))) continue
                    if (Scene.diffAt(g.diffs, f, o.x, o.y) === -1) missOk++; else missBad++
                }
                for (let k = 0; k < g.diffs.length; ++k) {
                    const b = g.diffs[k].boxes[Math.floor(Math.random() * g.diffs[k].boxes.length)]
                    const i = Scene.diffAt(g.diffs, f, (b.x0 + b.x1) / 2, (b.y0 + b.y1) / 2)
                    if (i !== k) v.push("tap on diff " + k + " gave " + i)
                    else f[k] = true
                }
                if (!f.every(x => x)) v.push("not all found")
                if (v.length) { bad++; if (bad === 1) console.warn("level", l + 1, v.join("; ")) }
            }
            problems += bad + missBad
            out.push("L" + (l + 1) + ": bad " + bad + "/" + n + ", misses ok " + missOk + " wrong " + missBad)
        }
        return (problems ? "PROBLEMS " : "OK ") + out.join(" | ")
    }

    Timer {
        id: cooldown
        interval: 700
        onTriggered: act.cooling = false
    }

    // ---- layout: side by side, or stacked when that gives bigger pictures

    readonly property real topBar: unit * 1.1
    readonly property real gap: unit * 0.5
    readonly property real sideH: Math.min(height - topBar - gap, (width - 3 * gap) / 2 * 0.75)
    readonly property real stackH: Math.min((height - topBar - 3 * gap) / 2, (width - 2 * gap) * 0.75)
    readonly property bool stacked: stackH > sideH * 1.05
    readonly property real picH: Math.max(10, stacked ? stackH : sideH)
    readonly property real picW: picH * 4 / 3

    // how many are left: one circle per difference, under the pictures
    Row {
        id: counter
        anchors.horizontalCenter: parent.horizontalCenter
        y: act.height - act.topBar + (act.topBar - height) / 2
        spacing: act.unit * 0.3
        Repeater {
            model: act.diffs.length
            delegate: Item {
                required property int index
                readonly property bool lit: !!act.found[index]
                width: act.unit * 0.62; height: width
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: parent.lit ? act.accent : "transparent"
                    border.width: Math.max(2, act.unit * 0.09)
                    border.color: parent.lit ? Theme.lip(act.accent) : Theme.inkSoft
                    scale: parent.lit ? 1 : 0.85
                    Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutBack } }
                    Behavior on color { ColorAnimation { duration: 200 } }
                }
            }
        }
    }

    Item {
        id: board
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: act.height - act.topBar

        SceneView {
            id: viewA
            width: act.picW; height: act.picH
            x: act.stacked ? (board.width - width) / 2 : board.width / 2 - act.gap / 2 - width
            y: act.stacked ? (board.height - 2 * height - act.gap) / 2 : (board.height - height) / 2
            objects: act.leftObjs
            diffs: act.diffs
            found: act.found
            onTapped: (sx, sy) => act.tap(0, sx, sy)
        }
        SceneView {
            id: viewB
            second: true
            width: act.picW; height: act.picH
            x: act.stacked ? viewA.x : board.width / 2 + act.gap / 2
            y: act.stacked ? viewA.y + height + act.gap : viewA.y
            objects: act.rightObjs
            diffs: act.diffs
            found: act.found
            onTapped: (sx, sy) => act.tap(1, sx, sy)
        }
    }

    // where a wrong tap landed: a soft puff that shakes and fades
    Item {
        id: missMark
        width: act.unit * 0.9; height: width
        opacity: 0
        z: 10
        property real cx: 0
        function show(p) {
            cx = p.x - width / 2
            x = cx
            y = p.y - height / 2
            fade.restart()
        }
        function shake() { wobble.restart() }
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: Theme.alpha(Theme.inkSoft, 0.25)
            border.width: Math.max(2, act.unit * 0.07)
            border.color: Theme.inkSoft
        }
        SequentialAnimation {
            id: fade
            NumberAnimation { target: missMark; property: "opacity"; to: 1; duration: 60 }
            PauseAnimation { duration: 380 }
            NumberAnimation { target: missMark; property: "opacity"; to: 0; duration: 260 }
        }
        SequentialAnimation {
            id: wobble
            NumberAnimation { target: missMark; property: "x"; to: missMark.cx - act.unit * 0.15; duration: 50 }
            NumberAnimation { target: missMark; property: "x"; to: missMark.cx + act.unit * 0.15; duration: 80 }
            NumberAnimation { target: missMark; property: "x"; to: missMark.cx; duration: 50 }
        }
    }
}
