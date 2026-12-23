import QtQuick
import ClickLearn
import "PathTrack.js" as Track

// Mouse control: guide Pip along a winding garden path to the star without
// stepping off it. Stepping off sends Pip back to the last flag.
//   "hover": true  - just move the mouse (or finger) along the path
//   "hover": false - hold the button down while walking; letting go only
//                    pauses, press on Pip again to carry on
//   "shape": "wave" (left to right, "bends" control points) or "snake"
//            (back and forth in "bends" rows)
//   "width": path width in layout units; "flags": checkpoints along the way
// Obstacles, so timing matters as well as a steady hand:
//   "gates": gates that swing open and shut ("gateOpen"/"gateShut" seconds).
//            Walking into a shut gate stops Pip: wait for it to open.
//   "ponds": lily pads that start sinking when Pip steps on: be across in
//            time ("hurry": path widths per second needed) or he is sent
//            back to the bank, and the pads stay under for a moment.
ActivityBase {
    id: act

    readonly property bool hover: param("hover", true)
    readonly property real roadWidth: unit * param("width", 2.2)
    readonly property real gateOpenTime: param("gateOpen", 2.6)
    readonly property real gateShutTime: param("gateShut", 2.2)
    readonly property real hurry: param("hurry", 2.0)

    property bool walking: false      // the pen is guiding Pip right now
    property bool done: false
    property bool blocked: false      // stopped by a gate or sunk pads
    property real prog: 0             // how far along the path Pip is (px)
    property real shown: 0            // where Pip is drawn: eases after prog
    property real resumePos: 0        // where Pip goes back to after a slip
    property real now: 0              // activity clock (s) for the obstacles
    property real lastX: 0
    property real lastY: 0
    // Quick in-and-out moves can slip or bump many times a second: keep
    // the sounds from piling up, and let Pip land before he can be picked
    // up again.
    property real lastSoundAt: -10
    property real restUntil: 0
    property int sounds: 0            // counted for tests
    // Bumped whenever the path is (re)built, so bindings re-read it.
    property int rev: 0

    // The round's layout as path fractions, kept across resizes.
    property var plan: []             // [{kind: "flag"|"gate"|"pond", f, phase}]
    // ...and in pixels along the current path, rebuilt from the plan.
    property var flagsAt: []
    property int flagsReached: 0
    property var gates: []            // [{at, phase, open, warn}]
    property var ponds: []            // [{from, to, time, state, passed, until}]
    property var pads: []             // [{pond, x, y, size, turn}]
    property int sinkPond: -1
    property real sinkLeft: 1         // 1 when pads are full, 0 when under
    property int obstacleRev: 0       // bumped when gates or ponds change

    readonly property var pipPoint: { rev; return Track.pointAt(shown) }
    readonly property var homePoint: { rev; return Track.pointAt(prog) }
    readonly property var endPoint: { rev; return Track.pointAt(Track.total()) }

    onRoundStarted: newPath()

    function newPath() {
        const pts = Track.generate(param("shape", "wave"), param("bends", 3), Math.random,
                                   board.width, board.height, roadWidth)
        Track.build(pts, board.width, board.height, roadWidth / 2)
        plan = makePlan()
        flagsReached = 0
        resumePos = 0
        prog = 0
        shown = 0
        walking = false
        blocked = false
        done = false
        sinkPond = -1
        rebuilt(true)
    }

    // Obstacles alternate with the flags that follow them, evenly spread.
    function makePlan() {
        let g = param("gates", 0), p = param("ponds", 0), nf = param("flags", 1)
        const obstacles = []
        while (g > 0 || p > 0) {
            if (g > 0 && (obstacles.length % 2 === 0 || p === 0)) {
                obstacles.push("gate"); g--
            } else {
                obstacles.push("pond"); p--
            }
        }
        const seq = []
        for (const o of obstacles) {
            seq.push(o)
            if (nf > 0) { seq.push("flag"); nf-- }
        }
        while (nf-- > 0)
            seq.unshift("flag")
        const cycle = gateOpenTime + gateShutTime
        return seq.map((kind, k) => ({
            kind: kind,
            f: 0.1 + 0.8 * (k + 1) / (seq.length + 1),
            phase: Math.random() * cycle
        }))
    }

    // After any (re)build: flags, obstacles, Pip and the drawing follow the
    // new points. A resize keeps pond states.
    function rebuilt(fresh) {
        const total = Track.total()
        const slot = total * 0.8 / (plan.length + 1)
        const f = [], g = [], p = [], pd = []
        for (const item of plan) {
            const at = item.f * total
            if (item.kind === "flag") {
                f.push(at)
            } else if (item.kind === "gate") {
                g.push({ at: at, phase: item.phase, open: true, warn: false })
            } else {
                // never longer than the gap to the next flag or obstacle
                const half = Math.min(slot * 0.44, Math.max(roadWidth * 1.6, total * 0.045))
                const from = at - half, to = at + half
                p.push({ from: from, to: to, time: Math.max(1.4, (to - from) / (roadWidth * hurry)),
                         state: "up", passed: false, until: 0, sinkStart: 0 })
                // pads every ~0.9 path widths, a little zig-zag
                const n = Math.max(2, Math.round((to - from) / (roadWidth * 0.9)))
                for (let k = 0; k < n; ++k) {
                    const s = from + (k + 0.5) * (to - from) / n
                    const c = Track.pointAt(s), a = Track.angleAt(s) * Math.PI / 180
                    const o = (k % 2 ? 1 : -1) * roadWidth * 0.1
                    pd.push({ pond: p.length - 1, x: c[0] - Math.sin(a) * o, y: c[1] + Math.cos(a) * o,
                              size: roadWidth * 0.82, turn: Math.random() * 360 })
                }
            }
        }
        if (!fresh) {
            // keep progress through obstacles on a resize
            for (let i = 0; i < p.length && i < ponds.length; ++i) {
                p[i].passed = ponds[i].passed
                p[i].state = ponds[i].state === "down" ? "down" : "up"
                p[i].until = ponds[i].until
            }
            sinkPond = -1
        }
        flagsAt = f
        gates = g
        ponds = p
        pads = pd
        if (resumePos > 0)
            resumePos = flagsReached > 0 ? f[flagsReached - 1] : 0
        prog = Track.pos()
        shown = prog
        rev++
        obstacleRev++
        updateGates()
        updateLimit()
        road.requestPaint()
        trail.requestPaint()
    }

    function refit() {
        if (Track.count() === 0 || board.width <= 0 || board.height <= 0)
            return
        // not started yet: draw a path made for the new size instead
        if (prog === 0 && !walking && !done) {
            newPath()
            return
        }
        walking = false
        Track.resize(board.width, board.height, roadWidth / 2)
        rebuilt(false)
    }

    // ---- obstacles

    function gateState(gate) {
        // never shut on Pip while he stands in the gateway
        if (Math.abs(prog - gate.at) < roadWidth * 0.6)
            return { open: true, warn: false }
        const cycle = gateOpenTime + gateShutTime
        const t = (now + gate.phase) % cycle
        return { open: t < gateOpenTime, warn: t < gateOpenTime && t > gateOpenTime - 0.8 }
    }

    function updateGates() {
        let changed = false
        for (const gate of gates) {
            const s = gateState(gate)
            if (s.open !== gate.open || s.warn !== gate.warn) {
                gate.open = s.open
                gate.warn = s.warn
                changed = true
            }
        }
        if (changed)
            obstacleRev++
    }

    // How far Pip may go right now.
    function updateLimit() {
        let limit = Infinity
        for (const gate of gates)
            if (!gate.open && gate.at > prog)
                limit = Math.min(limit, gate.at - roadWidth * 0.6)
        for (const pond of ponds)
            if (pond.state === "down" && pond.from > prog - 1)
                limit = Math.min(limit, pond.from - roadWidth * 0.35)
        Track.setLimit(limit)
        return limit
    }

    function wayOpen() {
        return updateLimit() > prog + roadWidth * 0.3
    }

    function tick(dt) {
        dt = Math.min(dt, 0.1)
        now += dt
        // ease the drawn Pip after the real one: smooth while walking, a
        // visible slide when sent back
        const d = prog - shown
        if (Math.abs(d) < 0.3)
            shown = prog
        else
            shown += d * (1 - Math.exp(-dt * (walking ? 22 : 7)))
        updateGates()
        if (sinkPond >= 0) {
            const pond = ponds[sinkPond]
            sinkLeft = Math.max(0, 1 - (now - pond.sinkStart) / pond.time)
            if (sinkLeft <= 0)
                sinkFail()
        }
        for (const pond of ponds) {
            if (pond.state === "down" && now >= pond.until) {
                pond.state = "up"
                obstacleRev++
            }
        }
        if (blocked && !walking && wayOpen())
            blocked = false
    }

    FrameAnimation {
        running: act.visible && !act.done
        onTriggered: act.tick(frameTime)
    }

    // ---- walking

    // A pen position, from hovering, pressing or dragging.
    function feed(x, y) {
        if (locked || done || Track.count() === 0)
            return
        updateLimit()
        if (!walking) {
            // pick Pip up where he stands, once the way ahead is open
            if (blocked && !wayOpen())
                return
            if (now < restUntil || Math.abs(shown - prog) > roadWidth * 0.3)
                return
            if (Track.near(x, y, roadWidth * 0.75)) {
                walking = true
                blocked = false
                lastX = x
                lastY = y
            }
            return
        }
        // test in small steps so a quick flick can't jump over the edge
        const dist = Math.hypot(x - lastX, y - lastY)
        const steps = Math.max(1, Math.ceil(dist / (roadWidth * 0.2)))
        for (let s = 1; s <= steps; ++s) {
            let r = Track.step(lastX + (x - lastX) * s / steps, lastY + (y - lastY) * s / steps, 1.08)
            // A big jump between two pen samples usually means the app
            // hitched and the moves in between were lost, so the straight
            // line may cut a bend. If the pen landed on the path a little
            // ahead, follow the path there instead of calling it a slip.
            let caughtUp = false
            if (r === "off" && dist > roadWidth * 0.6) {
                r = Track.step(x, y, 1.08, 2.2)
                caughtUp = r !== "off"
            }
            if (r === "off") {
                slip()
                return
            }
            advance()
            if (r === "blocked") {
                bump()
                return
            }
            if (r === "done") {
                arrive()
                return
            }
            if (caughtUp)
                break
        }
        lastX = x
        lastY = y
    }

    function advance() {
        if (Track.pos() === prog)
            return
        prog = Track.pos()
        while (flagsReached < flagsAt.length && prog >= flagsAt[flagsReached]) {
            resumePos = flagsAt[flagsReached]
            flagsReached++
            Sfx.play("snap")
        }
        for (let i = 0; i < ponds.length; ++i) {
            const pond = ponds[i]
            if (pond.passed || pond.state === "down")
                continue
            if (prog >= pond.to) {
                pond.passed = true
                pond.state = "up"
                if (sinkPond === i)
                    sinkPond = -1
                obstacleRev++
            } else if (prog >= pond.from && pond.state === "up") {
                pond.state = "sink"
                pond.sinkStart = now
                sinkPond = i
                sinkLeft = 1
                obstacleRev++
                Sfx.play("plop")
            }
        }
    }

    // A shut gate or sunk pads: Pip stops and waits, no penalty.
    function bump() {
        walking = false
        blocked = true
        pip.shake()
        if (soundFree())
            Sfx.play("click")
        restUntil = now + 0.35
    }

    // A slip or bump sound at most every 0.9 s.
    function soundFree() {
        if (now - lastSoundAt < 0.9)
            return false
        lastSoundAt = now
        sounds++
        return true
    }

    // miss() without its sound when one just played
    function stumble() {
        if (soundFree())
            miss(pip)
        else
            pip.shake()
    }

    // Too slow on the lily pads: back to the bank, pads under for a moment.
    function sinkFail() {
        const pond = ponds[sinkPond]
        sinkPond = -1
        pond.state = "down"
        pond.until = now + 1.6
        obstacleRev++
        walking = false
        blocked = true
        stumble()
        Track.setPos(Math.max(resumePos, pond.from - roadWidth * 0.6))
        prog = Track.pos()
        updateLimit()
    }

    function slip() {
        walking = false
        blocked = false
        stumble()
        restUntil = now + 0.5
        Track.setPos(resumePos)
        prog = resumePos
        // ponds after the checkpoint have to be crossed again
        for (const pond of ponds) {
            if (pond.from >= resumePos) {
                pond.passed = false
                if (pond.state === "sink")
                    pond.state = "up"
            }
        }
        sinkPond = -1
        obstacleRev++
    }

    function arrive() {
        walking = false
        done = true
        shown = prog
        pip.cheer()
        roundWon(goal)
    }

    // Letting go of the button (hold levels) only pauses.
    function penUp() {
        if (!hover)
            walking = false
    }

    onShownChanged: trail.requestPaint()

    // For scripted tests: walk the path (offset sideways by `side` path
    // widths) up to a fraction of its length, in steps of `stepPx`; or jump
    // straight across to the end.
    function autoWalk(fraction, side, stepPx) {
        const stop = Track.total() * (fraction === undefined ? 1 : fraction)
        const p0 = Track.pointAt(prog)
        feed(p0[0], p0[1])
        const dl = stepPx || roadWidth / 6
        for (let s = prog; s <= stop + dl && walking; s += dl) {
            const q = Math.min(s, stop)
            const p = Track.pointAt(q), a = Track.angleAt(q) * Math.PI / 180
            const o = (side || 0) * roadWidth
            feed(p[0] - Math.sin(a) * o, p[1] + Math.cos(a) * o)
        }
    }
    // a point on the path, `side` path widths off the middle (tests)
    function penAt(s, side) {
        const p = Track.pointAt(s), a = Track.angleAt(s) * Math.PI / 180
        const o = (side || 0) * roadWidth
        return [p[0] - Math.sin(a) * o, p[1] + Math.cos(a) * o]
    }
    function pathLength() { return Track.total() }
    function shortcut() {
        const p0 = Track.pointAt(prog), e = endPoint
        feed(p0[0], p0[1])
        feed(e[0], e[1])
    }

    Item {
        id: board
        anchors.fill: parent
        anchors.margins: act.unit * 0.6
        onWidthChanged: act.refit()
        onHeightChanged: act.refit()

        readonly property color ground: Qt.tint(Theme.surface, Theme.alpha(act.accent, 0.3))
        readonly property color water: Qt.tint(Theme.surface, Theme.alpha(Theme.accent(3), 0.55))

        // The path itself: drawn once per layout.
        Canvas {
            id: road
            anchors.fill: parent
            renderStrategy: Canvas.Immediate

            onPaint: {
                const ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                const pts = Track.points()
                if (pts.length < 2)
                    return
                const trace = (from, to) => {
                    const a = Track.indexOf(from), b = Track.indexOf(to)
                    const p0 = Track.pointAt(from), p1 = Track.pointAt(to)
                    ctx.beginPath()
                    ctx.moveTo(p0[0], p0[1])
                    for (let i = a + 1; i <= b; ++i)
                        ctx.lineTo(pts[i][0], pts[i][1])
                    ctx.lineTo(p1[0], p1[1])
                }
                const w = act.roadWidth
                const total = Track.total()
                ctx.lineCap = "round"
                ctx.lineJoin = "round"
                // a soft lip, then the path (opaque colours only, so
                // overlapping strokes can't show seams)
                trace(0, total)
                ctx.strokeStyle = Theme.lip(board.ground)
                ctx.lineWidth = w + Math.max(4, w * 0.16)
                ctx.stroke()
                ctx.strokeStyle = board.ground
                ctx.lineWidth = w
                ctx.stroke()
                // dashes to follow
                ctx.setLineDash([w * 0.18, w * 0.32])
                ctx.strokeStyle = Theme.lip(board.ground)
                ctx.lineWidth = Math.max(3, w * 0.09)
                ctx.stroke()
                ctx.setLineDash([])
                // ponds: round ends, like the path, so the water stays
                // inside it even where a pond starts on a sharp bend
                for (const pond of act.ponds) {
                    trace(pond.from, pond.to)
                    ctx.strokeStyle = board.water
                    ctx.lineWidth = w
                    ctx.stroke()
                    ctx.setLineDash([w * 0.1, w * 0.5])
                    ctx.strokeStyle = Qt.tint(board.water, Theme.alpha(Theme.surface, 0.5))
                    ctx.lineWidth = Math.max(2, w * 0.05)
                    ctx.stroke()
                    ctx.setLineDash([])
                }
            }
        }

        // Where Pip has been: repainted as he moves.
        Canvas {
            id: trail
            anchors.fill: parent
            renderStrategy: Canvas.Immediate

            onPaint: {
                const ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                const pts = Track.points()
                const upto = act.shown
                if (pts.length < 2 || upto <= 0.5)
                    return
                ctx.lineCap = "round"
                ctx.lineJoin = "round"
                ctx.beginPath()
                ctx.moveTo(pts[0][0], pts[0][1])
                const last = Track.indexOf(upto)
                for (let i = 1; i <= last; ++i)
                    ctx.lineTo(pts[i][0], pts[i][1])
                const p = Track.pointAt(upto)
                ctx.lineTo(p[0], p[1])
                ctx.strokeStyle = act.accent
                ctx.lineWidth = act.roadWidth * 0.42
                ctx.stroke()
            }
        }

        // lily pads: sink while Pip is on them, gone for a moment if he
        // was too slow
        Repeater {
            model: act.pads
            delegate: Item {
                id: pad
                required property var modelData
                // read through obstacleRev: the pond objects change in place,
                // so a binding on the object alone would never update
                readonly property string pondState: {
                    act.obstacleRev
                    const pond = act.ponds[modelData.pond]
                    return pond ? pond.state : "up"
                }
                readonly property bool sinking: act.sinkPond === modelData.pond
                readonly property real fill: pondState === "down" ? 0
                                            : sinking ? 0.4 + 0.6 * act.sinkLeft : 1
                x: modelData.x
                y: modelData.y + (sinking && act.sinkLeft < 0.45
                                  ? Math.sin(act.now * 26 + modelData.turn) * act.roadWidth * 0.03 : 0)
                Rectangle {
                    width: pad.modelData.size
                    height: width
                    x: -width / 2
                    y: -height / 2
                    radius: width / 2
                    color: Theme.leaf
                    border.color: Theme.lip(Theme.leaf)
                    border.width: Math.max(2, width * 0.05)
                    rotation: pad.modelData.turn
                    scale: pad.fill
                    opacity: pad.fill > 0.05 ? 1 : 0
                    Behavior on scale {
                        enabled: !pad.sinking
                        NumberAnimation { duration: 280; easing.type: Easing.OutBack }
                    }
                    // the slit every lily pad has, centre to rim
                    Rectangle {
                        width: Math.max(2, parent.width * 0.1)
                        height: parent.height / 2
                        x: parent.width / 2 - width / 2
                        y: 0
                        color: board.water
                    }
                }
            }
        }

        // checkpoint flags
        Repeater {
            model: act.flagsAt
            delegate: Item {
                required property real modelData
                required property int index
                readonly property var p: { act.rev; return Track.pointAt(modelData) }
                readonly property bool reached: index < act.flagsReached
                x: p[0]
                y: p[1]
                Rectangle {
                    x: -width / 2
                    y: -height
                    width: Math.max(3, act.roadWidth * 0.07)
                    height: act.roadWidth * 0.9
                    color: Theme.ink
                }
                Rectangle {
                    x: 0
                    y: -act.roadWidth * 0.9
                    width: act.roadWidth * 0.42
                    height: act.roadWidth * 0.3
                    radius: height * 0.2
                    color: parent.reached ? act.accent : Theme.line
                    Behavior on color { ColorAnimation { duration: 200 } }
                }
            }
        }

        // gates: two leaves that swing shut across the path, lamps on the
        // posts (green open, yellow about to shut, red shut). The lamp is
        // the only warning: the leaves stay still until they swing.
        Repeater {
            model: act.gates.length
            delegate: Item {
                id: gate
                required property int index
                // read through obstacleRev: the gate objects change in place
                readonly property bool open: { act.obstacleRev; return act.gates[index] ? act.gates[index].open : true }
                readonly property bool warn: { act.obstacleRev; return act.gates[index] ? act.gates[index].warn : false }
                readonly property real at: { act.rev; return act.gates[index] ? act.gates[index].at : 0 }
                readonly property var p: { act.rev; return Track.pointAt(at) }
                readonly property real half: act.roadWidth / 2
                x: p[0]
                y: p[1]
                rotation: { act.rev; return Track.angleAt(at) }

                // the leaves hang from the posts across the path (local y)
                Repeater {
                    model: 2
                    delegate: Rectangle {
                        required property int index
                        readonly property int side: index === 0 ? -1 : 1
                        width: Math.max(5, act.roadWidth * 0.2)
                        height: gate.half
                        x: -width / 2
                        y: side < 0 ? -gate.half : 0
                        radius: width / 3
                        color: Theme.lip(Theme.accent(1))
                        border.color: Theme.lip(Theme.lip(Theme.accent(1)))
                        border.width: 1
                        transform: Scale {
                            origin.y: side < 0 ? 0 : gate.half
                            yScale: gate.open ? 0.12 : 1
                            Behavior on yScale { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                        }
                    }
                }
                Repeater {
                    model: 2
                    delegate: Rectangle {
                        required property int index
                        readonly property int side: index === 0 ? -1 : 1
                        width: act.roadWidth * 0.26
                        height: width
                        radius: width / 2
                        x: -width / 2
                        y: side * (gate.half + width * 0.15) - height / 2
                        color: gate.open ? (gate.warn ? Theme.accent(1) : Theme.good) : Theme.bad
                        border.color: Theme.ink
                        border.width: Math.max(2, width * 0.14)
                        Behavior on color { ColorAnimation { duration: 150 } }
                    }
                }
            }
        }

        // the star at the end
        ShapeItem {
            id: goal
            kind: "star"
            color: Theme.accent(1)
            width: act.roadWidth * 1.15
            height: width
            x: act.endPoint[0] - width / 2
            y: act.endPoint[1] - height / 2
            SequentialAnimation on rotation {
                loops: Animation.Infinite
                NumberAnimation { to: 10; duration: 900; easing.type: Easing.InOutSine }
                NumberAnimation { to: -10; duration: 900; easing.type: Easing.InOutSine }
            }
        }

        // "pick Pip up here": pulses while Pip waits, grey while the way
        // ahead is shut
        Rectangle {
            visible: !act.walking && !act.done
            width: act.roadWidth * 1.35
            height: width
            radius: width / 2
            x: act.homePoint[0] - width / 2
            y: act.homePoint[1] - height / 2
            color: "transparent"
            border.color: act.blocked ? Theme.inkSoft : act.accent
            border.width: Math.max(3, act.roadWidth * 0.08)
            SequentialAnimation on scale {
                running: parent.visible && !act.blocked
                loops: Animation.Infinite
                NumberAnimation { from: 0.9; to: 1.15; duration: 650; easing.type: Easing.InOutSine }
                NumberAnimation { from: 1.15; to: 0.9; duration: 650; easing.type: Easing.InOutSine }
            }
        }

        Mascot {
            id: pip
            height: act.roadWidth * 1.05
            width: height / 1.2
            x: act.pipPoint[0] - width / 2
            y: act.pipPoint[1] - height * 0.6
            mood: act.done ? "wow" : act.blocked ? "calm" : "happy"
            // a little waddle as he walks
            rotation: act.walking ? Math.sin(act.shown / (act.roadWidth * 0.28)) * 6 : 0
            Behavior on rotation {
                enabled: !act.walking
                NumberAnimation { duration: 150 }
            }

            function shake() { shakeAnim.restart() }
            transform: Translate { id: nudge }
            SequentialAnimation {
                id: shakeAnim
                NumberAnimation { target: nudge; property: "x"; to: -10; duration: 50 }
                NumberAnimation { target: nudge; property: "x"; to: 10; duration: 80 }
                NumberAnimation { target: nudge; property: "x"; to: 0; duration: 60 }
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: act.hover
            cursorShape: Qt.PointingHandCursor
            onPressed: (mouse) => act.feed(mouse.x, mouse.y)
            onPositionChanged: (mouse) => {
                if (act.hover || pressed)
                    act.feed(mouse.x, mouse.y)
            }
            onReleased: act.penUp()
            onCanceled: act.penUp()
        }
    }
}
