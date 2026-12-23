import QtQuick
import ClickLearn

// Logic: complete a repeating pattern.
// `patterns` lists repeating units ("AB", "AAB", "ABC"...), one is picked per
// round; `vary` says whether symbols differ by "color", "shape" or "both".
// Items are encoded as "kind|#colour" strings so options compare by value.
ActivityBase {
    id: act

    property var row: []
    property string answer: "circle|#E8483B"
    property bool solved: false

    function item(kind, color) { return kind + "|" + color }
    function kindOf(v) { return v.split("|")[0] }
    function colorOf(v) { return v.split("|")[1] }

    onRoundStarted: {
        const unit = Rng.pick(param("patterns", "AB").split(","))
        const letters = []
        for (const c of unit)
            if (letters.indexOf(c) < 0)
                letters.push(c)
        const vary = param("vary", "color")
        const kinds = Rng.sample(Content.shapes, 6)
        const colors = Rng.sample([0, 1, 2, 3, 4, 5], 6).map(i => Theme.accent(i))
        const baseKind = kinds[0], baseColor = colors[0]
        // symbol for each letter, plus spares used only as distractors
        const symbols = []
        for (let i = 0; i < 6; ++i) {
            symbols.push(item(vary === "color" ? baseKind : kinds[i],
                              vary === "shape" ? baseColor : colors[i]))
        }
        const map = {}
        letters.forEach((c, i) => map[c] = symbols[i])

        const length = Math.max(param("length", 6), unit.length + 2)
        const seq = []
        for (let i = 0; i <= length; ++i)
            seq.push(map[unit[i % unit.length]])
        answer = seq[length]
        row = seq.slice(0, length)
        solved = false

        const n = param("options", 3)
        const pool = letters.map(c => map[c]).concat(symbols.slice(letters.length))
        grid.options = Rng.choices(answer, pool, n)
    }

    function choose(value, tile) {
        if (locked)
            return
        if (value === answer) {
            solved = true
            roundWon(tile)
        } else {
            miss(tile)
        }
    }

    Keys.onPressed: (event) => {
        const i = parseInt(event.text) - 1
        if (i >= 0 && i < grid.options.length) {
            event.accepted = true
            choose(grid.options[i], grid.tileAt(i))
        }
    }

    // the pattern strip
    Rectangle {
        id: strip
        anchors.horizontalCenter: parent.horizontalCenter
        y: act.height * 0.08
        readonly property real cell: Math.min(act.width * 0.92 / (act.row.length + 1), act.height * 0.24)
        width: cell * (act.row.length + 1) + cell * 0.4
        height: cell * 1.4
        radius: cell * 0.35
        color: Theme.alpha(Theme.surface, 0.75)

        Row {
            anchors.centerIn: parent
            Repeater {
                model: act.row.length + 1
                delegate: Item {
                    id: slot
                    required property int index
                    readonly property bool last: index === act.row.length
                    width: strip.cell
                    height: strip.cell
                    ShapeItem {
                        visible: !parent.last || act.solved
                        anchors.fill: parent
                        anchors.margins: strip.cell * 0.1
                        kind: act.kindOf(parent.last ? act.answer : (act.row[parent.index] || "circle|red"))
                        color: act.colorOf(parent.last ? act.answer : (act.row[parent.index] || "circle|#E8483B"))
                        depth: width * 0.05
                        scale: 0
                        SequentialAnimation on scale {
                            PauseAnimation { duration: slot.index * 70 }
                            NumberAnimation { to: 1; duration: 300; easing.type: Easing.OutBack }
                        }
                    }
                    Rectangle {
                        visible: parent.last && !act.solved
                        anchors.fill: parent
                        anchors.margins: strip.cell * 0.08
                        radius: width * 0.25
                        color: "transparent"
                        border.color: Theme.inkSoft
                        border.width: Math.max(2, strip.cell * 0.05)
                        Text {
                            anchors.centerIn: parent
                            text: "?"
                            color: Theme.inkSoft
                            font.family: Theme.font
                            font.pixelSize: parent.height * 0.6
                            font.bold: true
                        }
                        SequentialAnimation on scale {
                            loops: Animation.Infinite
                            NumberAnimation { to: 1.08; duration: 600; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 1.0; duration: 600; easing.type: Easing.InOutSine }
                        }
                    }
                }
            }
        }
    }

    ChoiceGrid {
        id: grid
        anchors.top: strip.bottom
        anchors.topMargin: act.height * 0.1
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width * 0.8
        maxTileSize: act.height * 0.32
        face: Component {
            ShapeItem {
                property var value: "circle|#E8483B"
                kind: act.kindOf(value)
                color: act.colorOf(value)
                depth: width * 0.05
            }
        }
        onChosen: (value, tile) => act.choose(value, tile)
    }
}
