import QtQuick
import QtQuick.Shapes
import ClickLearn

// Counting with a goal: a hungry animal holds up a sign, the child moves
// that many treats from the pile into its bowl and presses Feed.
// Treats are dragged, or tapped: a treat in the pile hops into the bowl,
// one in the bowl hops back, and tapping a bowl adds one from the pile.
//
// Level data: min/max (the asked number), show (digit, dots, fingers,
// sum), dots (dots under the digits), start (none, some: the bowl already
// holds a few; extra: the bowl holds too many), spare (treats in the pile
// beyond what is needed), animals (1 or 2).
ActivityBase {
    id: act

    readonly property var kindsAll: ["bunny", "squirrel", "bird", "hedgehog"]
    readonly property var treatFor: ({ bunny: "carrot", squirrel: "acorn", bird: "berry", hedgehog: "apple" })

    // per animal
    property var kinds: []
    property var targets: []
    property var addends: []      // [a, b] for the "sum" sign
    property var modes: []        // what each sign shows
    readonly property int animalCount: targets.length

    // per treat: -1 in the pile, k in bowl k; stamps keep arrival order
    property string treatKind: "carrot"
    property int treatCount: 0
    property var locs: []
    property var stamps: []
    property int clock: 0
    property var slots: []
    property int selected: -1
    property bool eating: false
    property string lastResult: ""
    property bool signsReady: false

    readonly property real treatMax: unit * 1.55

    onLevelStarted: kinds = []

    onRoundStarted: {
        const n = Math.max(1, Math.min(2, param("animals", 1)))
        const lo = param("min", 1), hi = Math.max(lo, param("max", 5))
        const show = param("show", "digit")
        const start = param("start", "none")

        // a different animal leads every round
        const prev = kinds.length ? kinds[0] : ""
        let ks = Rng.shuffle(kindsAll.filter(k => k !== prev))
        ks = ks.slice(0, n)

        const ts = [], adds = [], ms = []
        const bowlStart = []
        let needed = 0
        for (let k = 0; k < n; ++k) {
            let t = Rng.between(lo, hi)
            for (let tries = 0; k > 0 && t === ts[0] && hi > lo && tries < 20; ++tries)
                t = Rng.between(lo, hi)
            ts.push(t)
            ms.push(show)
            if (show === "sum") {
                const a = Rng.between(1, Math.max(1, t - 1))
                adds.push([a, t - a])
            } else {
                adds.push([t, 0])
            }
            let s = 0
            if (start === "some")
                s = Rng.between(1, Math.max(1, t - 1))
            else if (start === "extra")
                s = t + Rng.between(1, Math.max(1, Math.min(4, 10 - t)))
            bowlStart.push(s)
            needed += Math.max(0, t - s)
        }

        const ls = []
        for (let k = 0; k < n; ++k)
            for (let i = 0; i < bowlStart[k]; ++i)
                ls.push(k)
        const pile = needed + param("spare", 3)
        for (let i = 0; i < pile; ++i)
            ls.push(-1)

        signsReady = false
        eating = false
        selected = -1
        lastResult = ""
        treatKind = treatFor[ks[0]]
        kinds = ks
        modes = ms
        addends = adds
        targets = ts
        clock = 0
        stamps = ls.map((v, i) => i)
        locs = ls
        slots = []
        treatCount = 0
        treatCount = ls.length
        signsReady = true
        for (let k = 0; k < n; ++k) {
            const st = stations.itemAt(k)
            if (st)
                st.reset()
        }
        layout()
    }

    // ---- geometry

    // Lay n treats out in a grid inside `area`, biggest cells first.
    // fromBottom heaps them up from the bottom like food in a bowl.
    function arrange(ids, area, fromBottom) {
        const n = ids.length
        const out = {}
        if (!n)
            return out
        let best = 0, cols = 1
        for (let c = 1; c <= n; ++c) {
            const rows = Math.ceil(n / c)
            const cell = Math.min(area.w / c, area.h / rows)
            if (cell > best) { best = cell; cols = c }
        }
        const cell = Math.min(best, treatMax / 0.9)
        const rows = Math.ceil(n / cols)
        const s = cell * 0.9
        for (let j = 0; j < n; ++j) {
            const r = Math.floor(j / cols)
            const inRow = r === rows - 1 ? n - r * cols : cols
            const c = j % cols
            const x = area.x + area.w / 2 + (c - (inRow - 1) / 2) * cell
            const y = fromBottom ? area.y + area.h - (r + 0.5) * cell
                                 : area.y + area.h / 2 + (r - (rows - 1) / 2) * cell
            const id = ids[j]
            out[id] = { x: x, y: y, s: s, r: ((id * 37) % 25) - 12 }
        }
        return out
    }

    function bowlArea(k) {
        const st = stations.itemAt(k)
        return st ? st.heapArea(layer) : { x: 0, y: 0, w: 1, h: 1 }
    }
    function pileArea() {
        const m = Math.max(4, unit * 0.35)
        const p = pileMat.mapToItem(layer, m, m)
        return { x: p.x, y: p.y, w: pileMat.width - 2 * m, h: pileMat.height - 2 * m }
    }

    function layout() {
        if (!treatCount)
            return
        const groups = { "-1": [] }
        for (let k = 0; k < animalCount; ++k)
            groups[k] = []
        for (let i = 0; i < treatCount; ++i)
            groups[locs[i]].push(i)
        const all = []
        for (const key in groups) {
            const ids = groups[key].sort((a, b) => stamps[a] - stamps[b])
            const k = Number(key)
            const placed = k < 0 ? arrange(ids, pileArea(), false) : arrange(ids, bowlArea(k), true)
            for (const id in placed)
                all[id] = placed[id]
        }
        slots = all
    }

    Timer {
        id: relayoutTimer
        interval: 60
        onTriggered: act.layout()
    }

    // ---- moves

    function countIn(k) {
        let c = 0
        for (let i = 0; i < treatCount; ++i)
            if (locs[i] === k)
                ++c
        return c
    }

    function moveTo(i, loc, quiet) {
        if (i < 0 || i >= treatCount)
            return
        if (locs[i] !== loc) {
            const ls = locs.slice()
            ls[i] = loc
            const ss = stamps.slice()
            ss[i] = ++clock
            stamps = ss
            locs = ls
            if (!quiet)
                Sfx.play(loc >= 0 ? "plop" : "pop")
            for (let k = 0; k < animalCount; ++k) {
                const st = stations.itemAt(k)
                if (st)
                    st.calm()
            }
        }
        if (selected === i)
            selected = -1
        layout()
    }

    // A drag ended with the treat's centre at (px, py) in layer coordinates.
    function dropAt(i, px, py) {
        for (let k = 0; k < animalCount; ++k) {
            const st = stations.itemAt(k)
            if (st && st.catches(layer, px, py)) {
                moveTo(i, k)
                return
            }
        }
        moveTo(i, -1)
    }

    function tapTreat(i) {
        if (locked)
            return
        if (locs[i] >= 0)
            moveTo(i, -1)
        else if (animalCount === 1)
            moveTo(i, 0)
        else
            selected = selected === i ? -1 : i
    }

    function tapBowl(k) {
        if (locked)
            return
        if (selected >= 0) {
            moveTo(selected, k)
            return
        }
        // add the newest treat from the pile
        let pick = -1
        for (let i = 0; i < treatCount; ++i)
            if (locs[i] === -1 && (pick < 0 || stamps[i] > stamps[pick]))
                pick = i
        if (pick >= 0)
            moveTo(pick, k)
    }

    function serve() {
        if (locked)
            return
        selected = -1
        let wrong = null
        let result = "won"
        for (let k = 0; k < animalCount; ++k) {
            const c = countIn(k)
            const st = stations.itemAt(k)
            if (c === targets[k])
                continue
            const what = c < targets[k] ? "more" : "less"
            if (result === "won")
                result = what
            if (st)
                st.complain(what)
            if (!wrong)
                wrong = st
        }
        lastResult = result
        if (wrong) {
            miss(wrong)
            return
        }
        for (let k = 0; k < animalCount; ++k)
            stations.itemAt(k).rejoice()
        eating = true
        roundWon(stations.itemAt(0).bowlItem)
    }

    // ---- test helpers for scripted runs

    // Make bowl k hold exactly n treats (from or back to the pile).
    function testPut(k, n) {
        let c = countIn(k)
        for (let i = treatCount - 1; i >= 0 && c > n; --i)
            if (locs[i] === k) { moveTo(i, -1, true); --c }
        for (let i = 0; i < treatCount && c < n; ++i)
            if (locs[i] === -1) { moveTo(i, k, true); ++c }
        return countIn(k)
    }
    function testState() {
        const counts = []
        for (let k = 0; k < animalCount; ++k)
            counts.push(countIn(k))
        return JSON.stringify({ level: level, kinds: kinds, modes: modes, targets: targets,
                                addends: addends, counts: counts, pile: countIn(-1) })
    }

    // ---- scene

    readonly property real sideW: width * (animalCount > 1 ? 0.27 : 0.34)

    Repeater {
        id: stations
        model: act.animalCount
        delegate: Station {
            required property int index
            idx: index
            x: index * width
            y: 0
            width: (act.width - act.sideW - act.unit * 0.5) / act.animalCount
            height: act.height
            kind: act.kinds[index] || "bunny"
            target: act.targets[index] || 0
            mode: act.modes[index] || "digit"
            addend: act.addends[index] || [0, 0]
        }
    }

    // the pile
    Item {
        id: side
        x: act.width - act.sideW
        width: act.sideW
        height: act.height

        Rectangle {
            id: pileLip
            anchors.fill: pileMat
            anchors.topMargin: act.unit * 0.18
            anchors.bottomMargin: -act.unit * 0.18
            radius: pileMat.radius
            color: Theme.lip(Theme.surfaceAlt)
        }
        Rectangle {
            id: pileMat
            x: 0
            y: act.unit * 0.3
            width: parent.width
            height: parent.height - feed.height - act.unit * 1.2
            radius: act.unit * 0.8
            color: Theme.surfaceAlt
            border.color: Theme.line
            border.width: Math.max(2, act.unit * 0.06)

            TapHandler {
                onTapped: act.selected = -1
            }
        }

        ChunkyButton {
            id: feed
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: act.unit * 0.2
            width: Math.min(parent.width * 0.86, act.unit * 6)
            height: act.unit * 1.9
            color: act.accent
            text: "Feed!"
            fontSize: height * 0.42
            clickSound: false
            enabled: !act.locked && act.treatCount > 0
            onClicked: act.serve()
        }
    }

    // treats float above everything, so they can be carried anywhere
    Item {
        id: layer
        anchors.fill: parent
        z: 10
        onWidthChanged: relayoutTimer.restart()
        onHeightChanged: relayoutTimer.restart()

        Repeater {
            model: act.treatCount
            delegate: Item {
                id: piece
                required property int index
                readonly property var slot: act.slots[index] || null
                readonly property int loc: act.locs[index] !== undefined ? act.locs[index] : -1
                readonly property bool chosen: act.selected === index
                property bool placed: false

                width: slot ? slot.s : 0
                height: width
                z: drag.active ? 100 : (chosen ? 50 : 1)
                rotation: drag.active ? 0 : (slot ? slot.r : 0)
                scale: act.eating && loc >= 0 ? 0 : (drag.active || chosen ? 1.18 : 1)
                Behavior on scale {
                    NumberAnimation {
                        duration: act.eating ? 420 : 120
                        easing.type: act.eating ? Easing.InBack : Easing.OutQuad
                    }
                }
                Behavior on rotation { NumberAnimation { duration: 120 } }

                onSlotChanged: settle()
                Component.onCompleted: settle()

                function settle() {
                    if (!slot || drag.active)
                        return
                    const tx = slot.x - slot.s / 2, ty = slot.y - slot.s / 2
                    if (!placed) {
                        x = tx; y = ty
                        placed = true
                        return
                    }
                    slide.toX = tx
                    slide.toY = ty
                    slide.restart()
                }

                ParallelAnimation {
                    id: slide
                    property real toX
                    property real toY
                    NumberAnimation { target: piece; property: "x"; to: slide.toX; duration: 240; easing.type: Easing.OutCubic }
                    NumberAnimation { target: piece; property: "y"; to: slide.toY; duration: 240; easing.type: Easing.OutCubic }
                }

                Rectangle {
                    anchors.centerIn: parent
                    visible: piece.chosen
                    width: parent.width * 1.2
                    height: width
                    radius: width / 2
                    color: Theme.alpha(act.accent, 0.25)
                    border.color: act.accent
                    border.width: Math.max(2, parent.width * 0.06)
                }

                Treat {
                    id: art
                    anchors.fill: parent
                    kind: act.treatKind
                    scale: 0
                    NumberAnimation on scale {
                        to: 1
                        duration: 300
                        easing.type: Easing.OutBack
                    }
                }

                DragHandler {
                    id: drag
                    enabled: !act.locked
                    onActiveChanged: {
                        if (active) {
                            slide.stop()
                            act.selected = -1
                            return
                        }
                        act.dropAt(piece.index, piece.x + piece.width / 2, piece.y + piece.height / 2)
                    }
                }
                TapHandler {
                    enabled: !act.locked
                    gesturePolicy: TapHandler.ReleaseWithinBounds
                    onTapped: act.tapTreat(piece.index)
                }
                HoverHandler {
                    cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                }
            }
        }
    }

    // ---- one animal with its sign and bowl
    component Station: Item {
        id: st

        property int idx: 0
        property string kind: "bunny"
        property int target: 0
        property string mode: "digit"
        property var addend: [0, 0]
        property string say: ""
        readonly property alias bowlItem: bowl

        readonly property real u: act.unit
        readonly property color bowlColor: Theme.accent(idx ? 4 : 3)

        // sizes: side by side (sign right of the animal), or stacked
        // (sign above it) when the station is tall and narrow
        readonly property bool stacked: height > width * 1.15
        readonly property real bowlW: stacked ? width * 0.96 : Math.min(width * 0.84, height * 0.9)
        readonly property real bowlH: bowlW * 0.28
        readonly property real rimY: height - bowlH - u * 0.2
        readonly property real animalW: stacked ? Math.min(width * 0.66, height * 0.4)
                                                : Math.min(width * 0.42, height * 0.5)
        readonly property real signW: stacked ? Math.min(width * 0.7, height * 0.32)
                                              : Math.min(width * 0.5, height * 0.46)

        function reset() { say = ""; animal.mood = "hungry"; sayTimer.stop() }
        function calm() {
            if (animal.mood === "sad") {
                animal.mood = "hungry"
                say = ""
            }
        }
        function complain(what) {
            say = what === "more" ? "More, please!" : "Too many!"
            animal.mood = "sad"
            animal.shakeHead()
            sayTimer.restart()
        }
        function rejoice() {
            say = "Yum!"
            animal.mood = "happy"
            animal.cheer()
            sayTimer.restart()
        }
        function shake() { bowlShake.restart() }

        // Where treats sit when they are in this bowl.
        function heapArea(into) {
            const p = bowl.mapToItem(into, bowl.width * 0.13, -bowl.height * 0.75)
            return { x: p.x, y: p.y, w: bowl.width * 0.74, h: bowl.height * 1.3 }
        }
        // Does a treat dropped at (px, py) in `from`'s coordinates land here?
        function catches(from, px, py) {
            const p = from.mapToItem(bowl, px, py)
            return p.x > -bowl.width * 0.08 && p.x < bowl.width * 1.08
                && p.y > -bowl.height * 1.5 && p.y < bowl.height * 1.2
        }

        Timer {
            id: sayTimer
            interval: 2200
            onTriggered: {
                st.say = ""
                if (animal.mood === "sad")
                    animal.mood = "hungry"
            }
        }

        Animal {
            id: animal
            kind: st.kind
            width: st.animalW
            height: width * 1.2
            x: st.stacked ? (st.width - width) / 2 - width * 0.12 : Math.max(0, st.width * 0.3 - width / 2)
            y: st.rimY + st.bowlH * 0.4 - height
        }

        // stick from the animal's paw up to the sign
        Rectangle {
            id: stick
            readonly property point from: Qt.point(animal.x + animal.paw.x, animal.y + animal.paw.y)
            readonly property point to: Qt.point(sign.x + sign.width / 2, sign.y + sign.height * 0.9)
            readonly property real len: Math.hypot(to.x - from.x, to.y - from.y)
            x: from.x - width / 2
            y: from.y - len
            width: Math.max(4, st.u * 0.28)
            height: len
            radius: width / 2
            transformOrigin: Item.Bottom
            rotation: Math.atan2(to.x - from.x, from.y - to.y) * 180 / Math.PI
            color: Qt.darker(Theme.accent(1), 1.6)
            z: -1
        }

        // the sign
        Item {
            id: sign
            width: st.signW
            height: width * (act.param("dots", false) ? 0.9 : 0.78)
            x: st.stacked ? Math.max(0, Math.min(st.width - width, animal.x + animal.paw.x - width / 2))
                          : Math.min(st.width - width, animal.x + animal.width * 0.92)
            y: st.stacked ? Math.max(0, animal.y - height - st.u * 0.3)
                          : Math.max(0, Math.min(animal.y - height * 0.1, st.rimY - st.bowlH * 0.85 - height - st.u * 0.3))

            Rectangle {
                anchors.fill: parent
                anchors.topMargin: st.u * 0.15
                anchors.bottomMargin: -st.u * 0.15
                radius: board.radius
                color: Theme.lip(Theme.surface)
            }
            Rectangle {
                id: board
                anchors.fill: parent
                radius: st.u * 0.5
                color: Theme.surface
                border.color: Theme.line
                border.width: Math.max(2, st.u * 0.08)

                // Rebuilt every round, so each sign starts fresh
                // (no leftover layout from the last number).
                Loader {
                    anchors.fill: parent
                    active: act.signsReady
                    sourceComponent: Item {
                    // digit, with optional dots underneath
                    Column {
                        anchors.centerIn: parent
                        visible: st.mode === "digit"
                        spacing: 0
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: st.target
                            color: Theme.ink
                            font.family: Theme.font
                            font.bold: true
                            font.pixelSize: board.height * (act.param("dots", false) ? 0.48 : 0.7)
                            lineHeight: 0.9
                        }
                        Dots {
                            anchors.horizontalCenter: parent.horizontalCenter
                            visible: act.param("dots", false)
                            width: board.width * 0.8
                            height: board.height * 0.32
                            count: st.target
                            color: st.bowlColor
                        }
                    }
                    Dots {
                        anchors.centerIn: parent
                        visible: st.mode === "dots"
                        width: board.width * 0.8
                        height: board.height * 0.8
                        count: st.target
                        color: st.bowlColor
                    }
                    Row {
                        anchors.centerIn: parent
                        visible: st.mode === "fingers"
                        spacing: board.width * 0.04
                        Hand {
                            width: Math.min(board.height * 0.74, board.width * 0.42)
                            count: Math.min(5, st.target)
                        }
                        Hand {
                            visible: st.target > 5
                            width: Math.min(board.height * 0.74, board.width * 0.42)
                            count: st.target - 5
                            mirrored: true
                        }
                    }
                    Row {
                        anchors.centerIn: parent
                        visible: st.mode === "sum"
                        spacing: board.width * 0.03
                        Repeater {
                            model: [st.addend[0], "+", st.addend[1]]
                            delegate: Column {
                                required property var modelData
                                required property int index
                                anchors.verticalCenter: parent.verticalCenter
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: modelData
                                    color: index === 1 ? Theme.inkSoft : Theme.ink
                                    font.family: Theme.font
                                    font.bold: true
                                    font.pixelSize: Math.min(board.width * 0.24, board.height * (act.param("dots", false) ? 0.42 : 0.55))
                                }
                                Dots {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    visible: act.param("dots", false)
                                    opacity: index === 1 ? 0 : 1
                                    width: board.width * 0.3
                                    height: board.height * 0.3
                                    count: index === 1 ? 0 : modelData
                                    color: st.bowlColor
                                }
                            }
                        }
                    }
                    }
                }
            }
        }

        // speech bubble
        Rectangle {
            id: bubble
            visible: st.say !== ""
            z: 20
            width: bubbleText.implicitWidth + st.u * 0.9
            height: bubbleText.implicitHeight + st.u * 0.4
            radius: height / 2
            // over the animal's head, kept clear of the sign where it fits
            x: st.stacked ? Math.max(0, Math.min(st.width - width, animal.x + animal.width * 0.5 - width / 2))
                          : Math.max(0, Math.min(animal.x + animal.width * 0.5 - width / 2, sign.x - width - st.u * 0.2))
            y: !st.stacked ? Math.max(0, animal.y - height * 0.3)
               : sign.y - height - st.u * 0.2 >= 0 ? sign.y - height - st.u * 0.2
               : Math.max(0, animal.y + animal.height * 0.05)
            color: Theme.surface
            border.color: st.say === "Yum!" ? Theme.good : Theme.bad
            border.width: Math.max(2, st.u * 0.1)
            scale: visible ? 1 : 0.6
            Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
            Text {
                id: bubbleText
                anchors.centerIn: parent
                text: st.say
                color: Theme.ink
                font.family: Theme.font
                font.bold: true
                font.pixelSize: Math.max(12, st.u * 0.62)
            }
        }

        // the bowl
        Item {
            id: bowl
            width: st.bowlW
            height: st.bowlH
            x: (st.width - width) / 2
            y: st.rimY
            transform: Translate { id: nudge }

            Shape {
                anchors.fill: parent
                anchors.topMargin: st.u * 0.15
                anchors.bottomMargin: -st.u * 0.15
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    fillColor: Theme.lip(st.bowlColor)
                    strokeColor: "transparent"
                    PathSvg { path: bowlBody.d }
                }
            }
            Shape {
                id: bowlBody
                readonly property string d: {
                    const w = bowl.width, h = bowl.height
                    return `M 0 ${h * 0.12} L ${w} ${h * 0.12} Q ${w * 0.97} ${h} ${w * 0.72} ${h}`
                         + ` L ${w * 0.28} ${h} Q ${w * 0.03} ${h} 0 ${h * 0.12} Z`
                }
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    fillColor: st.bowlColor
                    strokeColor: "transparent"
                    PathSvg { path: bowlBody.d }
                }
            }
            Rectangle {
                width: parent.width
                height: parent.height * 0.24
                radius: height / 2
                color: Qt.lighter(st.bowlColor, 1.15)
                border.color: Theme.lip(st.bowlColor)
                border.width: Math.max(2, st.u * 0.06)
            }
            // a paw print on the front
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * 0.5
                width: parent.height * 0.26; height: width * 0.85
                radius: width / 2
                color: Theme.alpha(Theme.surface, 0.55)
            }

            TapHandler {
                enabled: !act.locked
                onTapped: act.tapBowl(st.idx)
            }

            SequentialAnimation {
                id: bowlShake
                NumberAnimation { target: nudge; property: "x"; to: -st.u * 0.3; duration: 50 }
                NumberAnimation { target: nudge; property: "x"; to: st.u * 0.3; duration: 80 }
                NumberAnimation { target: nudge; property: "x"; to: -st.u * 0.15; duration: 70 }
                NumberAnimation { target: nudge; property: "x"; to: 0; duration: 60 }
            }
        }
    }
}
