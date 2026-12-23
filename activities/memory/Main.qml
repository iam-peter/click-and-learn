import QtQuick
import ClickLearn

// Memory: classic pairs. A "set" decides what belongs together:
//   shapes  - two identical shapes        numbers - two identical numerals
//   count   - a numeral and its dots      case    - "A" and "a"
//   sums    - "2+3" and "5"
//   script  - "g" and "g" in Schreibschrift    scriptCase - "A" and "a", both joined-up
ActivityBase {
    id: act

    property var cards: []
    property var open: []
    property int matched: 0
    property int columns: 4

    // Card faces: {key, text?, shape?, dots?, color}
    function makeFaces(set, pairs) {
        const faces = []
        if (set === "shapes") {
            const kinds = Rng.sample(Content.shapes.concat(["pentagon"]), pairs)
            kinds.forEach((k, i) => {
                const f = { key: k, shape: k, color: Theme.accent(i) }
                faces.push(f, f)
            })
        } else if (set === "numbers" || set === "count") {
            Rng.sample([1, 2, 3, 4, 5, 6, 7, 8, 9], pairs).forEach((n, i) => {
                faces.push({ key: n, text: String(n), color: Theme.accent(i) })
                faces.push(set === "count" ? { key: n, dots: n, color: Theme.accent(i) }
                                           : { key: n, text: String(n), color: Theme.accent(i) })
            })
        } else if (set === "case") {
            Rng.sample(Content.chars("A-Z"), pairs).forEach((c, i) => {
                faces.push({ key: c, text: c, color: Theme.accent(i) })
                faces.push({ key: c, text: c.toLowerCase(), color: Theme.accent(i) })
            })
        } else if (set === "script") {
            // the same letter, once in print and once joined-up
            Rng.sample(Content.chars("a-z"), pairs).forEach((c, i) => {
                const upper = Math.random() < 0.3
                const ch = upper ? c.toUpperCase() : c
                faces.push({ key: ch, text: ch, color: Theme.accent(i) })
                faces.push({ key: ch, text: ch, font: "script", color: Theme.accent(i) })
            })
        } else if (set === "scriptCase") {
            Rng.sample(Content.chars("A-Z"), pairs).forEach((c, i) => {
                faces.push({ key: c, text: c, font: "script", color: Theme.accent(i) })
                faces.push({ key: c, text: c.toLowerCase(), font: "script", color: Theme.accent(i) })
            })
        } else if (set === "sums") {
            Rng.sample([3, 4, 5, 6, 7, 8, 9, 10, 11, 12], pairs).forEach((n, i) => {
                const a = Rng.between(1, n - 1)
                faces.push({ key: n, text: a + "+" + (n - a), color: Theme.accent(i) })
                faces.push({ key: n, text: String(n), color: Theme.accent(i) })
            })
        }
        return Rng.shuffle(faces)
    }

    onRoundStarted: {
        const pairs = param("pairs", 4)
        const n = pairs * 2
        // pick the column count whose cards come out largest
        let best = 2, bestSize = 0
        for (let c = 2; c <= n; ++c) {
            const r = Math.ceil(n / c)
            const size = Math.min(width / (c * 1.1), height / (r * 1.1 * 1.25))
            if (size > bestSize) { bestSize = size; best = c }
        }
        columns = best
        open = []
        matched = 0
        cards = makeFaces(param("set", "shapes"), pairs)
    }

    function flip(card) {
        if (locked || card.faceUp || open.length >= 2)
            return
        Sfx.play("flip")
        card.faceUp = true
        open = open.concat([card])
        if (open.length < 2)
            return
        const [x, y] = open
        if (x.face.key === y.face.key) {
            Sfx.play("snap")
            x.matched = y.matched = true
            open = []
            matched++
            if (matched === cards.length / 2)
                roundWon(y)
        } else {
            closeTimer.start()
        }
    }

    Timer {
        id: closeTimer
        interval: 1000
        onTriggered: {
            act.open.forEach(c => c.faceUp = false)
            act.open = []
        }
    }

    Grid {
        id: grid
        anchors.centerIn: parent
        columns: act.columns
        readonly property int rows: Math.ceil(act.cards.length / act.columns)
        readonly property real cardW: Math.min(act.width / (act.columns * 1.1), act.height / (rows * 1.1) / 1.25)
        spacing: cardW * 0.1

        Repeater {
            model: act.cards
            delegate: MemoryCard {
                id: memCard
                required property var modelData
                required property int index
                face: modelData
                width: grid.cardW
                height: grid.cardW * 1.25
                back: act.accent
                onTapped: act.flip(memCard)
                Component.onCompleted: dealIn.start()
                NumberAnimation on scale {
                    id: dealIn
                    running: false
                    from: 0; to: 1
                    duration: 300 + index * 30
                    easing.type: Easing.OutBack
                }
            }
        }
    }
}
