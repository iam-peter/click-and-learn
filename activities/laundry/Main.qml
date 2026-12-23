import QtQuick
import QtQuick.Shapes
import ClickLearn

// Sort the Laundry: drag (or tap, then tap) each piece of clothing into the
// basket whose picture fits. Baskets sort by colour, by kind, or by both;
// a drawer takes what fits no basket; "pairs" puts matching socks together
// on a washing line.
ActivityBase {
    id: act
    relayoutOnResize: true

    // Sorting colours: theme accents, minus pink (too close to red).
    readonly property var sortColors: [0, 1, 2, 3, 4]
    readonly property var kindsAll: ["sock", "shirt", "hat", "pants", "mitten"]

    readonly property string mode: param("mode", "color")
    readonly property bool pairsMode: mode === "pairs"

    // [{kind, color (accent index), pattern, tilt, home: {x, y}}]
    property var items: []
    // [{color (accent index or -1), kind ("" = any), drawer, x, y}]
    property var baskets: []
    property int remaining: 0
    property int selected: -1
    property int misses: 0
    property int pairsDone: 0

    // layout, set per round
    property real itemS: unit * 1.9
    property real bw: unit * 3.4
    property real bh: unit * 3.2
    property real lineY: height - unit * 2.8

    readonly property color wicker: Theme.dark ? "#A57A52" : "#E2B47C"
    readonly property color wood: Theme.dark ? "#8E6A8A" : "#C9A0C4"

    // ---- rules

    function fits(it, b) {
        return (b.color < 0 || b.color === it.color) && (b.kind === "" || b.kind === it.kind)
    }
    // Is basket b the right place for item `it`? The drawer is right only
    // when no basket fits.
    function isCorrect(it, b) {
        if (!b.drawer)
            return fits(it, b)
        for (let k = 0; k < baskets.length; ++k)
            if (!baskets[k].drawer && fits(it, baskets[k]))
                return false
        return true
    }
    function key(it) { return it.color + "/" + it.pattern }

    // ---- building a round

    function others(pool, used) { return pool.filter(x => used.indexOf(x) < 0) }

    function buildSort() {
        const n = param("items", 6), extra = param("extra", 0)
        const list = [], bs = []
        if (mode === "color") {
            const cs = Rng.sample(sortColors, param("baskets", 2))
            cs.forEach(c => bs.push({ color: c, kind: "" }))
            for (let i = 0; i < n; ++i)
                list.push({ color: cs[i % cs.length], kind: Rng.pick(kindsAll) })
            const rest = others(sortColors, cs)
            for (let i = 0; i < extra; ++i)
                list.push({ color: Rng.pick(rest), kind: Rng.pick(kindsAll) })
        } else if (mode === "kind") {
            const ks = Rng.sample(kindsAll, param("baskets", 2))
            ks.forEach(k => bs.push({ color: -1, kind: k }))
            for (let i = 0; i < n; ++i)
                list.push({ color: Rng.pick(sortColors), kind: ks[i % ks.length] })
            const rest = others(kindsAll, ks)
            for (let i = 0; i < extra; ++i)
                list.push({ color: Rng.pick(sortColors), kind: Rng.pick(rest) })
        } else { // both
            const cs = Rng.sample(sortColors, param("colors", 2))
            const ks = Rng.sample(kindsAll, param("kinds", 2))
            const combos = []
            cs.forEach(c => ks.forEach(k => combos.push({ color: c, kind: k })))
            combos.forEach(c => bs.push({ color: c.color, kind: c.kind }))
            const order = Rng.shuffle(combos)
            for (let i = 0; i < n; ++i)
                list.push({ color: order[i % order.length].color, kind: order[i % order.length].kind })
            // Odd ones share one feature with a basket but not the other.
            const restC = others(sortColors, cs), restK = others(kindsAll, ks)
            for (let i = 0; i < extra; ++i) {
                if (i % 2 === 0)
                    list.push({ color: Rng.pick(cs), kind: Rng.pick(restK) })
                else
                    list.push({ color: Rng.pick(restC), kind: Rng.pick(ks) })
            }
        }
        if (param("drawer", false))
            bs.push({ color: -1, kind: "", drawer: true })
        bs.forEach(b => { if (b.drawer === undefined) b.drawer = false })
        list.forEach(it => it.pattern = "")
        return { items: Rng.shuffle(list), baskets: bs }
    }

    function buildPairs() {
        const np = param("pairs", 3)
        const pats = String(param("patterns", "plain")).split(",").map(p => p.trim() === "plain" ? "" : p.trim())
        // With patterns, reuse colours so the pattern matters.
        const cs = Rng.sample(sortColors, pats.length > 1 ? Math.ceil(np / 2) : np)
        const combos = []
        cs.forEach(c => pats.forEach(p => combos.push({ color: c, pattern: p })))
        const keys = Rng.sample(combos, np)
        const list = []
        keys.forEach(k => {
            list.push({ kind: "sock", color: k.color, pattern: k.pattern })
            list.push({ kind: "sock", color: k.color, pattern: k.pattern })
        })
        return { items: Rng.shuffle(list), baskets: [] }
    }

    onRoundStarted: {
        const built = pairsMode ? buildPairs() : buildSort()
        const n = built.items.length, nb = built.baskets.length
        let pileH
        if (pairsMode) {
            lineY = height - unit * 2.9
            pileH = lineY - unit * 0.5
        } else {
            bw = Math.min(unit * 3.6, (width - unit * 0.5) / nb - unit * 0.4)
            bh = Math.min(unit * 3.4, bw * 1.05)
            const by = height - bh - unit * 0.15
            const slot = width / nb
            built.baskets.forEach((b, i) => { b.x = slot * (i + 0.5) - bw / 2; b.y = by })
            pileH = by - unit * 0.3
        }
        const top = unit * 0.4
        pileH -= top
        const want = unit * 1.9
        itemS = Math.min(want, Rng.cellFor(n, width - unit * 0.4, pileH, want * 1.3) / 1.3)
        const homes = Rng.scatter(n, width - unit * 0.4, pileH, itemS * 1.3)
        built.items.forEach((it, i) => {
            it.home = Qt.point(unit * 0.2 + homes[i].x, top + homes[i].y)
            it.tilt = Rng.uniform(-14, 14)
        })
        selected = -1
        misses = 0
        pairsDone = 0
        remaining = n
        items = []
        baskets = built.baskets
        items = built.items
        if (testAuto)
            autoTimer.restart()
    }

    // ---- input

    // Height of the sagging washing line at x.
    function lineAt(x) {
        const t = Math.max(0, Math.min(1, x / width))
        return lineY - unit * 0.3 + 2 * t * (1 - t) * unit * 0.6
    }

    function clothAt(i) { return clothRep.itemAt(i) }

    function release(i) {
        const c = clothAt(i)
        const cx = c.x + c.width / 2, cy = c.y + c.height / 2
        if (pairsMode) {
            let best = -1, bestD = itemS * 0.8
            for (let j = 0; j < items.length; ++j) {
                const o = clothAt(j)
                if (j === i || !o || o.done)
                    continue
                const d = Math.hypot(o.x + o.width / 2 - cx, o.y + o.height / 2 - cy)
                if (d < bestD) { best = j; bestD = d }
            }
            if (best >= 0)
                tryPair(i, best)
            else
                c.goHome()
            return
        }
        const m = unit * 0.3
        for (let b = 0; b < baskets.length; ++b) {
            const k = baskets[b]
            if (cx > k.x - m && cx < k.x + bw + m && cy > k.y - m && cy < k.y + bh + m) {
                tryDrop(i, b)
                return
            }
        }
        c.goHome()
    }

    function tapItem(i) {
        if (locked)
            return
        if (pairsMode && selected >= 0 && selected !== i) {
            tryPair(selected, i)
            return
        }
        selected = selected === i ? -1 : i
        Sfx.play("click")
    }

    function tapBasket(b) {
        if (selected >= 0)
            tryDrop(selected, b)
    }

    function tryDrop(i, b) {
        const c = clothAt(i)
        if (locked || !c || c.done)
            return false
        selected = -1
        if (!isCorrect(items[i], baskets[b])) {
            misses++
            c.goHome()
            act.miss(c)
            return false
        }
        const front = frontRep.itemAt(b)
        const k = front.filled++
        const bk = baskets[b]
        const col = (k % 3) - 1, row = Math.floor(k / 3) % 2
        c.done = true
        c.doneScale = bw * 0.42 / itemS
        c.doneTilt = col * 12
        c.moveTo(Qt.point(bk.x + bw / 2 + col * bw * 0.22 + (row ? bw * 0.1 : 0), bk.y + bh * (0.30 - row * 0.04)))
        finishOne(front, 1)
        return true
    }

    function tryPair(i, j) {
        const a = clothAt(i), b = clothAt(j)
        if (locked || !a || !b || a.done || b.done || i === j)
            return false
        selected = -1
        if (key(items[i]) !== key(items[j])) {
            misses++
            a.goHome()
            act.miss(a)
            return false
        }
        const np = items.length / 2
        const sx = width * (pairsDone + 0.5) / np
        const s = Math.min(1, (width / np) / (itemS * 1.6))
        ;[a, b].forEach((c, n) => {
            c.done = true
            c.doneScale = s
            c.doneTilt = n ? 6 : -6
            const px = sx + (n ? 1 : -1) * itemS * s * 0.32
            c.moveTo(Qt.point(px, lineAt(px) + itemS * s * 0.4))
        })
        pairsDone++
        finishOne(b, 2)
        return true
    }

    function finishOne(item, count) {
        remaining -= count
        if (remaining <= 0) {
            act.roundWon(item)
        } else {
            Sfx.play("plop")
            act.sparkle(item, 3)
            if (item.bump)
                item.bump()
        }
    }

    // ---- test helpers for scripted runs (--eval)

    // Every item has exactly one right place (or exactly one twin).
    function testCheck() {
        for (let i = 0; i < items.length; ++i) {
            let ok = 0
            if (pairsMode) {
                for (let j = 0; j < items.length; ++j)
                    if (j !== i && key(items[j]) === key(items[i])) ok++
            } else {
                for (let b = 0; b < baskets.length; ++b)
                    if (isCorrect(items[i], baskets[b])) ok++
            }
            if (ok !== 1)
                return "bad item " + i + " " + JSON.stringify(items[i]) + " places " + ok
        }
        if (!pairsMode) {
            // every basket is used at least once
            for (let b = 0; b < baskets.length; ++b)
                if (!items.some(it => isCorrect(it, baskets[b])))
                    return "empty basket " + b
        }
        return "ok"
    }
    function testGenerate(n) {
        for (let k = 0; k < n; ++k) {
            roundStarted()
            const r = testCheck()
            if (r !== "ok")
                return "round " + k + ": " + r
        }
        return "ok " + n
    }
    function rightPlace(i) {
        if (pairsMode) {
            for (let j = 0; j < items.length; ++j)
                if (j !== i && !clothAt(j).done && key(items[j]) === key(items[i])) return j
            return -1
        }
        for (let b = 0; b < baskets.length; ++b)
            if (isCorrect(items[i], baskets[b])) return b
        return -1
    }
    function testWrong() {
        for (let i = 0; i < items.length; ++i) {
            if (clothAt(i).done)
                continue
            const right = rightPlace(i)
            const n = pairsMode ? items.length : baskets.length
            for (let w = 0; w < n; ++w) {
                if (w === right || w === i || (pairsMode && (clothAt(w).done || key(items[w]) === key(items[i]))))
                    continue
                const before = remaining
                const r = pairsMode ? tryPair(i, w) : tryDrop(i, w)
                return "wrong drop ok=" + r + " done=" + clothAt(i).done + " misses=" + misses
                       + " remaining " + before + "->" + remaining
            }
        }
        return "no wrong move possible"
    }
    function testSolve(leave) {
        leave = leave || 0
        for (let i = 0; i < items.length && remaining > leave; ++i) {
            if (clothAt(i).done)
                continue
            const p = rightPlace(i)
            if (pairsMode) tryPair(i, p); else tryDrop(i, p)
        }
        return "remaining " + remaining + " round " + round + "/" + roundsPerLevel + " locked " + locked
    }
    // Plays every round by itself; logs when the level is done.
    property bool testAuto: false
    Timer { id: autoTimer; interval: 150; onTriggered: console.log("laundry auto:", act.testCheck(), act.testSolve()) }
    onLevelCompleted: if (testAuto) console.log("laundry auto: level", level, "complete")

    // ---- scene

    // Tap on empty floor: drop the selection.
    MouseArea {
        anchors.fill: parent
        z: -1
        onClicked: act.selected = -1
    }

    // washing line (pairs mode)
    Item {
        visible: act.pairsMode
        anchors.fill: parent
        Rectangle {
            x: act.unit * 0.25; y: act.lineY - act.unit * 0.4
            width: act.unit * 0.22; height: act.height - y
            radius: width / 2
            color: act.wicker
        }
        Rectangle {
            x: act.width - act.unit * 0.47; y: act.lineY - act.unit * 0.4
            width: act.unit * 0.22; height: act.height - y
            radius: width / 2
            color: act.wicker
        }
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: Theme.inkSoft
                strokeWidth: Math.max(2, act.unit * 0.07)
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                startX: act.unit * 0.36; startY: act.lineY - act.unit * 0.3
                PathQuad {
                    x: act.width - act.unit * 0.36; y: act.lineY - act.unit * 0.3
                    controlX: act.width / 2; controlY: act.lineY + act.unit * 0.3
                }
            }
        }
    }

    // basket backs: the rim behind the clothes
    Repeater {
        id: backRep
        model: act.pairsMode ? [] : act.baskets
        delegate: Item {
            required property var modelData
            x: modelData.x; y: modelData.y
            width: act.bw; height: act.bh
            z: 0
            Rectangle {
                x: modelData.drawer ? act.bw * 0.08 : 0
                width: modelData.drawer ? act.bw * 0.84 : act.bw
                y: act.bh * 0.27; height: act.bh * 0.16
                radius: modelData.drawer ? act.bh * 0.03 : height / 2
                color: Theme.lip(Theme.lip(modelData.drawer ? act.wood : act.wicker))
            }
        }
    }

    // clothes
    Repeater {
        id: clothRep
        model: act.items
        delegate: Item {
            id: cloth
            required property var modelData
            required property int index
            property bool done: false
            property real doneScale: 0.5
            property real doneTilt: 0
            readonly property bool picked: act.selected === index
            width: act.itemS
            height: width
            x: modelData.home.x - width / 2
            y: modelData.home.y - height / 2
            z: drag.active ? 10 : (done ? 1 : (picked ? 4 : 3))
            scale: done ? doneScale : (drag.active || picked ? 1.14 : 1)
            rotation: done ? doneTilt : (drag.active || picked ? 0 : modelData.tilt)
            Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
            Behavior on rotation { NumberAnimation { duration: 180 } }
            transform: Translate { id: shakeT }

            function moveTo(p) {
                slide.toX = p.x - width / 2
                slide.toY = p.y - height / 2
                slide.restart()
            }
            function goHome() { moveTo(modelData.home) }
            function shake() { shakeAnim.restart() }
            function bump() {}

            ParallelAnimation {
                id: slide
                property real toX
                property real toY
                NumberAnimation { target: cloth; property: "x"; to: slide.toX; duration: 320; easing.type: Easing.OutCubic }
                NumberAnimation { target: cloth; property: "y"; to: slide.toY; duration: 320; easing.type: Easing.OutCubic }
            }
            SequentialAnimation {
                id: shakeAnim
                NumberAnimation { target: shakeT; property: "x"; to: -act.unit * 0.18; duration: 60 }
                NumberAnimation { target: shakeT; property: "x"; to: act.unit * 0.18; duration: 90 }
                NumberAnimation { target: shakeT; property: "x"; to: -act.unit * 0.1; duration: 80 }
                NumberAnimation { target: shakeT; property: "x"; to: 0; duration: 70 }
            }

            // selection halo
            Rectangle {
                anchors.centerIn: parent
                width: parent.width * 1.1; height: width
                radius: width / 2
                visible: cloth.picked && !cloth.done
                color: Theme.alpha(act.accent, 0.18)
                border.color: act.accent
                border.width: Math.max(3, act.unit * 0.08)
            }
            Garment {
                anchors.fill: parent
                anchors.margins: parent.width * 0.06
                kind: cloth.modelData.kind
                color: Theme.accent(cloth.modelData.color)
                pattern: cloth.modelData.pattern
                depth: cloth.done ? 0 : (drag.active ? act.unit * 0.12 : act.unit * 0.06)
            }

            DragHandler {
                id: drag
                enabled: !cloth.done && !act.locked
                onActiveChanged: {
                    if (active) {
                        slide.stop()
                        act.selected = -1
                    } else {
                        act.release(cloth.index)
                    }
                }
            }
            TapHandler {
                enabled: !cloth.done && !act.locked
                onTapped: act.tapItem(cloth.index)
            }
            HoverHandler {
                enabled: !cloth.done
                cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            }
        }
    }

    // basket fronts with their rule pictures
    Repeater {
        id: frontRep
        model: act.pairsMode ? [] : act.baskets
        delegate: Item {
            id: front
            required property var modelData
            required property int index
            property int filled: 0
            x: modelData.x; y: modelData.y
            width: act.bw; height: act.bh
            z: 2
            transformOrigin: Item.Bottom

            function bump() { bumpAnim.restart() }
            SequentialAnimation {
                id: bumpAnim
                NumberAnimation { target: front; property: "scale"; to: 1.06; duration: 90; easing.type: Easing.OutQuad }
                NumberAnimation { target: front; property: "scale"; to: 1; duration: 200; easing.type: Easing.OutBack }
            }

            readonly property real ftop: act.bh * 0.36
            readonly property real fh: act.bh - ftop

            // wicker basket
            Item {
                visible: !front.modelData.drawer
                anchors.fill: parent
                Shape {
                    y: front.ftop + act.unit * 0.08
                    width: act.bw; height: front.fh - act.unit * 0.08
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        fillColor: Theme.lip(act.wicker)
                        strokeColor: "transparent"
                        PathSvg { path: "M0 0 H" + act.bw + " L" + act.bw * 0.9 + " " + (front.fh - act.unit * 0.08) + " H" + act.bw * 0.1 + " Z" }
                    }
                }
                Shape {
                    y: front.ftop
                    width: act.bw; height: front.fh - act.unit * 0.08
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        fillColor: act.wicker
                        strokeColor: "transparent"
                        PathSvg { path: "M0 0 H" + act.bw + " L" + act.bw * 0.9 + " " + (front.fh - act.unit * 0.08) + " H" + act.bw * 0.1 + " Z" }
                    }
                    // weave
                    ShapePath {
                        strokeColor: Theme.alpha(Theme.lip(act.wicker), 0.7)
                        strokeWidth: Math.max(2, act.unit * 0.05)
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        PathSvg {
                            readonly property real h: front.fh - act.unit * 0.08
                            path: {
                                let s = ""
                                for (let k = 1; k < 4; ++k) {
                                    const yy = h * k / 4, inset = act.bw * 0.1 * yy / h + act.bw * 0.04
                                    s += "M" + inset + " " + yy + " H" + (act.bw - inset) + " "
                                }
                                return s
                            }
                        }
                    }
                }
                // rim
                Rectangle {
                    x: -act.bw * 0.03
                    width: act.bw * 1.06
                    y: front.ftop - act.bh * 0.05; height: act.bh * 0.11
                    radius: height / 2
                    color: act.wicker
                    border.color: Theme.lip(act.wicker)
                    border.width: Math.max(2, act.unit * 0.05)
                }
            }

            // drawer chest: takes what fits no basket
            Item {
                visible: front.modelData.drawer
                anchors.fill: parent
                Rectangle {
                    x: act.bw * 0.02; width: act.bw * 0.96
                    y: front.ftop + act.unit * 0.1; height: front.fh - act.unit * 0.1
                    radius: act.unit * 0.25
                    color: Theme.lip(act.wood)
                }
                Rectangle {
                    id: chest
                    x: act.bw * 0.02; width: act.bw * 0.96
                    y: front.ftop; height: front.fh - act.unit * 0.1
                    radius: act.unit * 0.25
                    color: act.wood
                }
                Repeater {
                    model: 2
                    delegate: Rectangle {
                        required property int index
                        x: chest.x + act.bw * 0.08
                        width: chest.width - act.bw * 0.16
                        height: chest.height * 0.36
                        y: chest.y + chest.height * (0.1 + index * 0.46)
                        radius: act.unit * 0.15
                        color: Qt.lighter(act.wood, 1.12)
                        border.color: Theme.lip(act.wood)
                        border.width: Math.max(2, act.unit * 0.05)
                        Rectangle {
                            anchors.centerIn: parent
                            width: act.bw * 0.18; height: parent.height * 0.24
                            radius: height / 2
                            color: Theme.lip(act.wood)
                        }
                    }
                }
            }

            // the rule picture
            Rectangle {
                id: plaque
                visible: !front.modelData.drawer
                readonly property real d: Math.min(front.fh * 0.78, act.bw * 0.6)
                width: d; height: d
                radius: d / 2
                x: (act.bw - d) / 2
                y: front.ftop + (front.fh - act.unit * 0.08 - d) / 2 + act.bh * 0.03
                color: Theme.surface
                border.color: Theme.lip(act.wicker)
                border.width: Math.max(2, act.unit * 0.05)

                // colour only: a big spot
                Rectangle {
                    visible: front.modelData.kind === ""
                    anchors.centerIn: parent
                    width: parent.d * 0.64; height: width
                    radius: width / 2
                    color: Theme.accent(front.modelData.color)
                    border.color: Theme.lip(color)
                    border.width: Math.max(2, act.unit * 0.06)
                }
                // kind (grey = any colour), or kind in its colour
                Garment {
                    visible: front.modelData.kind !== ""
                    anchors.centerIn: parent
                    width: parent.d * 0.7; height: width
                    kind: front.modelData.kind || "sock"
                    color: front.modelData.color < 0 ? Theme.inkSoft : Theme.accent(front.modelData.color)
                    details: front.modelData.color >= 0
                }
            }

            TapHandler {
                enabled: !act.locked
                onTapped: act.tapBasket(front.index)
            }
        }
    }

    // pegs on the line
    Repeater {
        model: act.pairsMode ? act.items.length : 0
        delegate: Rectangle {
            required property int index
            readonly property int np: act.items.length / 2
            readonly property int slot: Math.floor(index / 2)
            readonly property real s: Math.min(1, (act.width / np) / (act.itemS * 1.6))
            readonly property real cx: act.width * (slot + 0.5) / np + (index % 2 ? 1 : -1) * act.itemS * s * 0.32
            width: act.unit * 0.22; height: act.unit * 0.55
            radius: width * 0.35
            x: cx - width / 2
            y: act.lineAt(cx) - height * 0.45
            z: 5
            color: slot < act.pairsDone ? act.wicker : Theme.alpha(act.wicker, 0.45)
            border.color: Theme.lip(act.wicker)
            border.width: Math.max(1, act.unit * 0.03)
        }
    }
}
