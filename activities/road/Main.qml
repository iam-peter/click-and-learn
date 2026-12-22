import QtQuick
import Sprout
import "PathTrack.js" as Track

// Mouse control: guide Pip along a winding garden path to the star without
// stepping off it. Stepping off sends Pip back to the last flag.
//   "hover": true  - just move the mouse (or finger) along the path
//   "hover": false - hold the button down while walking; letting go only
//                    pauses, press on Pip again to carry on
//   "shape": "wave" (left to right, "bends" control points) or "snake"
//            (back and forth in "bends" rows)
//   "width": path width in layout units; "flags": checkpoints along the way
ActivityBase {
    id: act


    readonly property bool hover: param("hover", true)
    readonly property real roadWidth: unit * param("width", 2.2)
    property bool walking: false      // the pen is guiding Pip right now
    property bool done: false
    property int idx: 0               // how far along the path Pip is
    property int resumeIdx: 0         // where Pip goes back to after a slip
    property var flags: []            // checkpoint indices, in order
    property int flagsReached: 0
    property real lastX: 0
    property real lastY: 0
    // Bumped whenever the path is (re)built, so bindings re-read it.
    property int rev: 0
    readonly property var pipPoint: { rev; idx; return Track.point(idx) }
    readonly property var endPoint: { rev; return Track.point(Track.count() - 1) }
    property var flagIdx: []          // flags as path fractions, mapped to indices on each build

    onRoundStarted: newPath()

    function newPath() {
        const pts = Track.generate(param("shape", "wave"), param("bends", 3), Math.random,
                                   board.width, board.height, roadWidth)
        Track.build(pts, board.width, board.height, roadWidth / 2)
        flagsReached = 0
        resumeIdx = 0
        idx = 0
        walking = false
        done = false
        rebuilt()
    }

    // After any (re)build: flags, Pip and the drawing follow the new points.
    function rebuilt() {
        const n = param("flags", 1)
        const f = []
        for (let i = 1; i <= n; ++i)
            f.push(Track.indexAt(i / (n + 1)))
        flags = f
        if (resumeIdx > 0)
            resumeIdx = flagsReached > 0 ? f[flagsReached - 1] : 0
        idx = Track.index()
        rev++
        road.requestPaint()
    }

    function refit() {
        if (Track.count() === 0 || board.width <= 0 || board.height <= 0)
            return
        // not started yet: draw a path made for the new size instead
        if (idx === 0 && !walking && !done) {
            newPath()
            return
        }
        walking = false
        Track.resize(board.width, board.height, roadWidth / 2)
        rebuilt()
    }

    // A pen position, from hovering, pressing or dragging.
    function feed(x, y) {
        if (locked || done || Track.count() === 0)
            return
        if (!walking) {
            // pick Pip up where he stands
            if (Track.near(x, y, idx, roadWidth * 0.75)) {
                walking = true
                lastX = x
                lastY = y
            }
            return
        }
        // test in small steps so a quick flick can't jump over the edge
        const dist = Math.hypot(x - lastX, y - lastY)
        const steps = Math.max(1, Math.ceil(dist / (roadWidth * 0.2)))
        for (let s = 1; s <= steps; ++s) {
            const r = Track.step(lastX + (x - lastX) * s / steps, lastY + (y - lastY) * s / steps, 1.08)
            if (r === "off") {
                slip()
                return
            }
            if (Track.index() !== idx)
                advance(Track.index())
            if (r === "done") {
                arrive()
                return
            }
        }
        lastX = x
        lastY = y
    }

    function advance(i) {
        idx = i
        while (flagsReached < flags.length && idx >= flags[flagsReached]) {
            resumeIdx = flags[flagsReached]
            flagsReached++
            Sfx.play("snap")
        }
        road.requestPaint()
    }

    function slip() {
        walking = false
        miss(pip)
        idx = resumeIdx
        Track.setIndex(resumeIdx)
        road.requestPaint()
    }

    function arrive() {
        walking = false
        done = true
        pip.cheer()
        roundWon(goal)
    }

    // Letting go of the button (hold levels) only pauses.
    function penUp() {
        if (!hover)
            walking = false
    }

    // For scripted tests: walk the path by its own points (offset sideways
    // by `side` path-widths), or jump straight across to the end.
    function autoWalk(fraction, side) {
        const n = Track.count()
        const stop = Math.floor((n - 1) * (fraction === undefined ? 1 : fraction))
        const p0 = Track.point(idx)
        feed(p0[0], p0[1])
        for (let i = idx; i <= stop && walking; ++i) {
            const a = Track.point(Math.max(0, i - 1)), p = Track.point(i)
            const dx = p[0] - a[0], dy = p[1] - a[1], l = Math.hypot(dx, dy) || 1
            const o = (side || 0) * roadWidth
            feed(p[0] - dy / l * o, p[1] + dx / l * o)
        }
    }
    function shortcut() {
        const p0 = Track.point(idx), e = Track.point(Track.count() - 1)
        feed(p0[0], p0[1])
        feed(e[0], e[1])
    }

    Item {
        id: board
        anchors.fill: parent
        anchors.margins: act.unit * 0.6
        onWidthChanged: act.refit()
        onHeightChanged: act.refit()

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
                    ctx.beginPath()
                    ctx.moveTo(pts[from][0], pts[from][1])
                    for (let i = from + 1; i <= to; ++i)
                        ctx.lineTo(pts[i][0], pts[i][1])
                }
                const w = act.roadWidth
                const ground = Qt.tint(Theme.surface, Theme.alpha(act.accent, 0.3))
                ctx.lineCap = "round"
                ctx.lineJoin = "round"
                // a soft lip, then the path itself (opaque colours only, so
                // overlapping strokes can't show seams)
                trace(0, pts.length - 1)
                ctx.strokeStyle = Theme.lip(ground)
                ctx.lineWidth = w + Math.max(4, w * 0.16)
                ctx.stroke()
                ctx.strokeStyle = ground
                ctx.lineWidth = w
                ctx.stroke()
                // dashes where Pip still has to go
                trace(act.idx, pts.length - 1)
                ctx.setLineDash([w * 0.18, w * 0.32])
                ctx.strokeStyle = Theme.lip(ground)
                ctx.lineWidth = Math.max(3, w * 0.09)
                ctx.stroke()
                ctx.setLineDash([])
                // a trail where he has been
                if (act.idx > 0) {
                    trace(0, act.idx)
                    ctx.strokeStyle = act.accent
                    ctx.lineWidth = w * 0.42
                    ctx.stroke()
                }
            }
        }

        // checkpoint flags
        Repeater {
            model: act.flags
            delegate: Item {
                required property int modelData
                required property int index
                readonly property var p: { act.rev; return Track.point(modelData) }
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

        // "pick Pip up here": pulses while Pip waits
        Rectangle {
            visible: !act.walking && !act.done
            width: act.roadWidth * 1.35
            height: width
            radius: width / 2
            x: act.pipPoint[0] - width / 2
            y: act.pipPoint[1] - height / 2
            color: "transparent"
            border.color: act.accent
            border.width: Math.max(3, act.roadWidth * 0.08)
            SequentialAnimation on scale {
                running: parent.visible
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
            mood: act.done ? "wow" : act.walking ? "happy" : "calm"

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
