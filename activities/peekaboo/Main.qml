import QtQuick
import ClickLearn

// Peekaboo: garden critters peek out of their burrows; tap one before it
// ducks back down. Every catch is a point, the level ends after "rounds".
//   "holes":    how many burrows (3 to 9)
//   "upTime":   seconds a critter stays out
//   "gap":      seconds between critters popping up (a little random)
//   "together": how many can be out at the same time
//   "sleepy":   chance that a sleepy hedgehog shows up instead: tapping
//               it is a gentle miss, so look before you tap
// All timing runs through tick(dt), so tests can drive it synchronously.
ActivityBase {
    id: act

    readonly property int holeCount: Math.max(1, Math.min(9, param("holes", 6)))
    readonly property real upTime: param("upTime", 1.8)
    readonly property real gap: param("gap", 0.8)
    readonly property int together: param("together", 1)
    readonly property real sleepy: param("sleepy", 0)
    readonly property var friends: ["bunny", "mouse", "frog", "chick"]
    readonly property real riseTime: 0.22
    readonly property real duckTime: 0.2

    // Per burrow: {kind, state: "down"|"rising"|"up"|"caught"|"woke"|"ducking",
    //              show, t (time left in this state)}
    property var holes: []
    property real now: 0
    property real nextSpawn: 0
    property real lastMissAt: -10
    property int lastHole: -1
    // counted for tests
    property int catches: 0
    property int misses: 0
    // tests: stop the clock so a screenshot shows a chosen moment
    property bool frozen: false

    onLevelStarted: reset()

    function reset() {
        const h = []
        for (let i = 0; i < holeCount; ++i)
            h.push({ kind: "bunny", state: "down", show: 0, t: 0 })
        holes = h
        nextSpawn = 0.6
        lastHole = -1
        catches = 0
        misses = 0
        for (let i = 0; i < holeCount; ++i)
            sync(i)
    }

    function burrow(i) { return burrows.itemAt(i) }

    function sync(i) {
        const item = burrow(i), h = holes[i]
        if (!item || !h)
            return
        item.kind = h.kind
        item.show = h.show
        item.mood = h.state === "caught" ? "happy" : h.state === "woke" ? "woke" : "peek"
    }

    function isOut(h) { return h.state === "rising" || h.state === "up" }

    function spawn() {
        const free = []
        let sleepers = 0
        for (let i = 0; i < holes.length; ++i) {
            const h = holes[i]
            if (h.state === "down" && h.t <= 0 && (i !== lastHole || holes.length < 3))
                free.push(i)
            if (isOut(h) && h.kind === "hedgehog")
                sleepers++
        }
        if (free.length === 0)
            return false
        const i = Rng.pick(free)
        const h = holes[i]
        h.kind = sleepers === 0 && Math.random() < sleepy ? "hedgehog" : Rng.pick(friends)
        h.state = "rising"
        h.show = 0
        // sleepy ones stay a little longer, so leaving them is a choice
        h.t = upTime * Rng.uniform(0.9, 1.15) * (h.kind === "hedgehog" ? 1.3 : 1)
        lastHole = i
        sync(i)
        return true
    }

    function tick(dt) {
        dt = Math.min(dt, 0.1)
        now += dt
        let out = 0
        for (let i = 0; i < holes.length; ++i) {
            const h = holes[i]
            const was = h.state + h.show
            switch (h.state) {
            case "rising":
                h.show = Math.min(1, h.show + dt / riseTime)
                if (h.show >= 1)
                    h.state = "up"
                break
            case "up":
                h.t -= dt
                if (h.t <= 0)
                    h.state = "ducking"
                break
            case "caught":
            case "woke":
                h.t -= dt
                if (h.t <= 0)
                    h.state = "ducking"
                break
            case "ducking":
                h.show = Math.max(0, h.show - dt / duckTime)
                if (h.show <= 0) {
                    h.state = "down"
                    h.t = 0.35   // a short rest before this burrow is used again
                }
                break
            default:
                h.t -= dt
            }
            if (isOut(h))
                out++
            if (h.state + h.show !== was)
                sync(i)
        }
        if (locked)
            return
        nextSpawn -= dt
        if (nextSpawn <= 0 && out < together) {
            if (spawn())
                nextSpawn = gap * Rng.uniform(0.7, 1.3)
        }
        // nobody out: don't keep the child waiting long
        if (out === 0 && nextSpawn > 0.5)
            nextSpawn = 0.5
    }

    FrameAnimation {
        running: act.visible && !act.frozen
        onTriggered: act.tick(frameTime)
    }

    // ---- tapping

    function tapHole(i) {
        if (locked || i < 0 || i >= holes.length)
            return "locked"
        const h = holes[i], item = burrow(i)
        const reachable = h.show > 0.3 && (isOut(h) || h.state === "ducking")
        if (reachable && h.kind === "hedgehog") {
            h.state = "woke"
            h.t = 0.7
            sync(i)
            softMiss(item)
            return "woke"
        }
        if (reachable) {
            h.state = "caught"
            h.t = 0.45
            catches++
            sync(i)
            item.hop()
            Sfx.play("pop")
            act.point(item)
            return "caught"
        }
        if (h.state === "caught" || h.state === "woke")
            return "busy"
        softMiss(item)
        return "miss"
    }

    // A miss, but a rush of taps only makes one sound.
    function softMiss(item) {
        misses++
        if (now - lastMissAt > 0.6) {
            lastMissAt = now
            act.miss(item)
        } else if (item) {
            item.shake()
        }
    }

    // ---- test helpers

    // indices of burrows with a critter out, as "i:kind"
    function peeking() {
        const r = []
        for (let i = 0; i < holes.length; ++i)
            if (holes[i].show > 0.3 && (isOut(holes[i]) || holes[i].state === "ducking"))
                r.push(i + ":" + holes[i].kind)
        return r
    }
    // Run the game for `seconds` in steps of `dt`, tapping every friendly
    // critter `delay` seconds after it is fully out. Stops at the level end.
    function autoPlay(seconds, delay, dt) {
        dt = dt || 1 / 60
        delay = delay === undefined ? 0.3 : delay
        const seen = {}
        for (let s = 0; s < seconds && !locked; s += dt) {
            tick(dt)
            for (let i = 0; i < holes.length; ++i) {
                const h = holes[i]
                if (h.state === "up" && h.kind !== "hedgehog") {
                    seen[i] = (seen[i] || 0) + dt
                    if (seen[i] >= delay) {
                        tapHole(i)
                        seen[i] = 0
                    }
                } else {
                    seen[i] = 0
                }
            }
        }
        return catches
    }
    // Tick until a critter of the wanted sort is out; returns its burrow.
    function waitFor(sleepyOne, maxSeconds) {
        for (let s = 0; s < (maxSeconds || 30); s += 1 / 60) {
            tick(1 / 60)
            for (let i = 0; i < holes.length; ++i)
                if (holes[i].state === "up" && (holes[i].kind === "hedgehog") === !!sleepyOne)
                    return i
        }
        return -1
    }
    function emptyHole() {
        for (let i = 0; i < holes.length; ++i)
            if (holes[i].state === "down")
                return i
        return -1
    }

    // ---- board

    // burrows per row, top to bottom
    readonly property var rows: ({ 1: [1], 2: [2], 3: [3], 4: [2, 2], 5: [3, 2], 6: [3, 3],
                                   7: [4, 3], 8: [4, 4], 9: [3, 3, 3] })[holeCount]
    readonly property int maxCols: Math.max.apply(null, rows)
    readonly property real cellW: board.width / maxCols
    readonly property real cellH: board.height / rows.length
    readonly property real burrowW: Math.min(cellW * 0.72, cellH * 0.86, unit * 6)

    Rectangle {
        id: lawn
        anchors.fill: parent
        anchors.margins: act.unit * 0.3
        radius: act.unit * 0.8
        color: Qt.tint(Theme.surface, Theme.alpha(Theme.leaf, Theme.dark ? 0.22 : 0.28))
        border.color: Theme.lip(color)
        border.width: Math.max(2, act.unit * 0.06)

        // a few paper flowers in the grass
        Repeater {
            model: [[0.04, 0.08, 0], [0.95, 0.12, 5], [0.03, 0.9, 3], [0.96, 0.86, 4], [0.5, 0.04, 1]]
            delegate: ShapeItem {
                required property var modelData
                kind: "star"
                roundness: 9
                color: Theme.alpha(Theme.accent(modelData[2]), 0.55)
                width: act.unit * 0.7; height: width
                x: modelData[0] * lawn.width - width / 2
                y: modelData[1] * lawn.height - height / 2
                rotation: modelData[0] * 90
            }
        }
    }

    Item {
        id: board
        anchors.fill: parent
        anchors.leftMargin: act.unit * 0.8
        anchors.rightMargin: act.unit * 0.8
        anchors.topMargin: act.unit * 0.5
        anchors.bottomMargin: act.unit * 0.5

        Repeater {
            id: burrows
            model: act.holeCount
            delegate: Burrow {
                required property int index
                readonly property int row: {
                    let k = index
                    for (let r = 0; r < act.rows.length; ++r) {
                        if (k < act.rows[r])
                            return r
                        k -= act.rows[r]
                    }
                    return 0
                }
                readonly property int col: {
                    let k = index
                    for (let r = 0; r < row; ++r)
                        k -= act.rows[r]
                    return k
                }
                readonly property int inRow: act.rows[row]
                width: act.burrowW
                x: (col + 0.5) * board.width / inRow - width / 2
                y: (row + 0.5) * act.cellH - height * 0.55
                onTapped: act.tapHole(index)
            }
        }
    }
}
