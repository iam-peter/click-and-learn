import QtQuick
import ClickLearn
import "TraceGrid.js" as Grid

// Writing practice: trace over a big letter or word.
//
// The glyph is rendered once into a canvas and read back as two masks on a
// coarse grid: the letter itself (what must be covered) and a wider track
// around it (where ink is allowed). Tracing marks letter cells near the
// pointer; the round is won when `coverage` of them are marked. Ink far
// off the track wipes the attempt, so scribbling over everything fails.
// Stroke order and direction are not checked: a font has no such data.
ActivityBase {
    id: act

    readonly property string fontName: param("font", "print")
    property string text: "a"
    property bool done: false         // letter lit up, celebration pending
    property bool complete: false     // covered enough; waits for the pen to lift
    property real covered: 0          // 0..1

    property int targetCount: 0
    property real trackWidth: 20

    onRoundStarted: {
        const words = param("words", null)
        if (words)
            text = Rng.pick(words.filter(w => w !== text))
        else
            text = Rng.pick(Content.chars(param("chars", "A-Z")).filter(c => c !== text))
        done = false
        complete = false
        celebrate.stop()
        covered = 0
        ink.clear()
        guide.requestPaint()
    }

    function clearInk() {
        Grid.clear()
        covered = 0
        complete = false
        ink.clear()
    }

    function stroke(x0, y0, x1, y1) {
        if (locked || done || targetCount === 0)
            return
        const r = Grid.stroke(x0, y0, x1, y1)
        covered = r.covered
        if (r.outside > Math.max(6, targetCount * 0.25)) {
            miss(board)
            clearInk()
            return
        }
        // Full meter doesn't end the round mid-stroke: the child finishes
        // the line, and penUp() takes it from there.
        if (covered >= param("coverage", 0.85))
            complete = true
    }

    // Pen lifted: light the letter up, then celebrate a moment later.
    function penUp() {
        if (!complete || done || locked)
            return
        done = true
        guide.requestPaint()
        Sfx.play("levelup")
        celebrate.restart()
    }

    Timer {
        id: celebrate
        interval: 1000
        onTriggered: act.roundWon(board)
    }

    // For scripted tests: trace every letter cell, or scribble rows.
    function autoTrace(fraction) {
        const pts = Grid.targetPoints()
        const n = Math.floor(pts.length * (fraction || 1))
        for (let i = 0; i < n; ++i) {
            ink.segment(pts[i][0], pts[i][1], pts[i][0], pts[i][1])
            stroke(pts[i][0], pts[i][1], pts[i][0], pts[i][1])
        }
        penUp()
    }
    function scribble() {
        const sz = Grid.size()
        for (let y = 0; y < sz[1] && !done; y += sz[1] / 12)
            stroke(0, y, sz[0], y)
        penUp()
    }

    Item {
        id: board
        anchors.left: parent.left
        anchors.right: tools.left
        anchors.rightMargin: act.unit * 0.5
        anchors.top: parent.top
        anchors.bottom: parent.bottom

        function shake() { shakeAnim.restart() }
        transform: Translate { id: nudge }
        SequentialAnimation {
            id: shakeAnim
            NumberAnimation { target: nudge; property: "x"; to: -12; duration: 50 }
            NumberAnimation { target: nudge; property: "x"; to: 12; duration: 80 }
            NumberAnimation { target: nudge; property: "x"; to: 0; duration: 60 }
        }

        Rectangle {
            anchors.fill: parent
            radius: act.unit
            color: Theme.alpha(Theme.surface, 0.8)
        }

        // the letter, its track, and the masks
        Canvas {
            id: guide
            anchors.fill: parent
            renderStrategy: Canvas.Immediate

            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()

            onPaint: {
                const ctx = getContext("2d")
                const w = width, h = height
                if (w <= 0 || h <= 0)
                    return
                const family = Theme.fontNamed(act.fontName)
                const weight = act.fontName === "script" ? "400" : "bold"
                // fit the text: measure at 100px, then scale
                ctx.font = weight + " 100px \"" + family + "\""
                const ratio = Math.max(0.3, ctx.measureText(act.text).width / 100)
                const size = Math.min(h * (act.fontName === "script" ? 0.64 : 0.72), w * 0.82 / ratio)
                const fontSpec = weight + " " + Math.round(size) + "px \"" + family + "\""
                const track = size * act.param("track", 0.16)
                const draw = (mode, color) => {
                    ctx.font = fontSpec
                    ctx.fillStyle = color
                    ctx.strokeStyle = color
                    ctx.lineJoin = "round"
                    ctx.lineCap = "round"
                    // Variable fonts keep overlapping contours (inside
                    // letters and where joined-up letters connect).
                    // fillText fills even-odd, which punches holes where
                    // they overlap, so build a path and fill it winding.
                    // text() ignores textAlign/textBaseline: x is the left
                    // edge and y the baseline, so centre by hand.
                    const tw = ctx.measureText(act.text).width
                    ctx.beginPath()
                    ctx.text(act.text, (w - tw) / 2, h * 0.5 + size * 0.24)
                    ctx.fillRule = Qt.WindingFill
                    if (mode !== "glyph") {
                        ctx.lineWidth = track
                        ctx.stroke()
                    }
                    ctx.fill()
                }

                // masks: only on a new round or a resize
                if (!act.done) {
                    const cell = Math.max(3, Math.round(size / 45))
                    const gw = Math.ceil(w / cell), gh = Math.ceil(h / cell)
                    const sample = () => {
                        const img = ctx.getImageData(0, 0, w, h)
                        const iw = img.width, ih = img.height
                        const out = new Array(gw * gh).fill(false)
                        for (let gy = 0; gy < gh; ++gy) {
                            for (let gx = 0; gx < gw; ++gx) {
                                // 3x3 samples per cell catch thin strokes
                                for (let k = 0; k < 9 && !out[gy * gw + gx]; ++k) {
                                    const px = Math.min(iw - 1, Math.floor((gx + 0.2 + (k % 3) * 0.3) * cell * iw / w))
                                    const py = Math.min(ih - 1, Math.floor((gy + 0.2 + Math.floor(k / 3) * 0.3) * cell * ih / h))
                                    if (img.data[(py * iw + px) * 4 + 3] > 100)
                                        out[gy * gw + gx] = true
                                }
                            }
                        }
                        return out
                    }
                    ctx.clearRect(0, 0, w, h)
                    draw("glyph", "black")
                    const target = sample()
                    ctx.clearRect(0, 0, w, h)
                    draw("track", "black")
                    // a little extra slack around the track
                    const tr = sample()
                    const allowed = tr.slice()
                    for (let i = 0; i < tr.length; ++i) {
                        if (!tr[i]) continue
                        const gx = i % gw, gy = Math.floor(i / gw)
                        for (let dy = -1; dy <= 1; ++dy)
                            for (let dx = -1; dx <= 1; ++dx) {
                                const x = gx + dx, y = gy + dy
                                if (x >= 0 && x < gw && y >= 0 && y < gh)
                                    allowed[y * gw + x] = true
                            }
                    }
                    Grid.init(target, allowed, gw, gh, cell, track)
                    act.targetCount = Grid.targetCount()
                    act.trackWidth = track
                    act.clearInk()
                }

                // What the child sees. Only opaque colours: the font's
                // contours overlap (inside letters and where joined-up
                // letters connect), and a see-through colour would paint
                // those overlaps twice as dark seams. Stroking the outline
                // would draw the hidden contour edges, so fill instead.
                ctx.clearRect(0, 0, w, h)
                const trackColor = act.done ? Qt.tint(Theme.surface, Theme.alpha(act.accent, 0.25)) : Theme.line
                draw("track", trackColor)
                draw("glyph", act.done ? act.accent : Qt.tint(trackColor, Theme.alpha(Theme.inkSoft, 0.4)))
            }
        }

        // the child's ink, drawn incrementally
        Canvas {
            id: ink
            anchors.fill: parent
            renderStrategy: Canvas.Immediate
            property var pending: []
            property bool wipe: false
            visible: !act.done

            function clear() {
                pending = []
                wipe = true
                requestPaint()
            }
            function segment(x0, y0, x1, y1) {
                pending.push([x0, y0, x1, y1])
                requestPaint()
            }

            onPaint: {
                const ctx = getContext("2d")
                if (wipe) {
                    ctx.clearRect(0, 0, width, height)
                    wipe = false
                }
                ctx.strokeStyle = act.accent
                ctx.lineWidth = act.trackWidth * 0.55
                ctx.lineCap = "round"
                ctx.lineJoin = "round"
                ctx.fillStyle = act.accent
                for (const s of pending) {
                    ctx.beginPath()
                    if (s[0] === s[2] && s[1] === s[3]) {
                        // a dot: zero-length lines draw nothing
                        ctx.arc(s[0], s[1], ctx.lineWidth / 2, 0, 2 * Math.PI)
                        ctx.fill()
                    } else {
                        ctx.moveTo(s[0], s[1])
                        ctx.lineTo(s[2], s[3])
                        ctx.stroke()
                    }
                }
                pending = []
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.CrossCursor
            property real lx: 0
            property real ly: 0
            onPressed: (mouse) => {
                lx = mouse.x
                ly = mouse.y
                ink.segment(lx, ly, lx, ly)
                act.stroke(lx, ly, lx, ly)
            }
            onPositionChanged: (mouse) => {
                if (!pressed)
                    return
                ink.segment(lx, ly, mouse.x, mouse.y)
                act.stroke(lx, ly, mouse.x, mouse.y)
                lx = mouse.x
                ly = mouse.y
            }
            onReleased: act.penUp()
            onCanceled: act.penUp()
        }
    }

    // side tools: progress and the rubber
    Column {
        id: tools
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: act.unit * 0.6

        Mascot {
            anchors.horizontalCenter: parent.horizontalCenter
            width: act.unit * 1.8
            height: width * 1.2
            mood: act.done ? "wow" : (act.covered > 0.5 ? "happy" : "calm")
        }
        // a pencil-style fill meter
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: act.unit * 0.9
            height: act.height * 0.42
            radius: width / 2
            color: Theme.line
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: Math.max(width, parent.height * Math.min(1, act.covered / act.param("coverage", 0.85)))
                radius: width / 2
                color: act.accent
                visible: act.covered > 0
                Behavior on height { NumberAnimation { duration: 120 } }
            }
        }
        ChunkyButton {
            anchors.horizontalCenter: parent.horizontalCenter
            width: act.unit * 1.9
            height: width
            icon: "restart"
            enabled: !act.done
            onClicked: act.clearInk()
        }
    }

    Keys.onSpacePressed: clearInk()
}
