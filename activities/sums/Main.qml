import QtQuick
import Sprout

// Arithmetic: a op b = ?, with optional dot pictures under the numbers.
// `ops` is any mix of "+", "-", "x"; `max` caps the result (or product).
ActivityBase {
    id: act

    property int a: 0
    property int b: 0
    property string op: "+"
    property int answer: 0
    readonly property bool dots: param("dots", true)

    onRoundStarted: {
        const max = param("max", 5)
        op = Rng.pick(param("ops", "+").split(""))
        if (op === "+") {
            answer = Rng.between(2, max)
            a = Rng.between(1, answer - 1)
            b = answer - a
        } else if (op === "-") {
            a = Rng.between(2, max)
            b = Rng.between(1, a - 1)
            answer = a - b
        } else {
            const top = Math.max(2, Math.floor(Math.sqrt(max)))
            a = Rng.between(1, top)
            b = Rng.between(1, top)
            answer = a * b
        }
        reveal.text = "?"
        choices.options = Rng.numberChoices(answer, param("options", 3), 0, Math.max(max, 6))
        say(a + (op === "+" ? " plus " : op === "-" ? " minus " : " times ") + b)
    }

    function choose(value, tile) {
        if (locked)
            return
        if (value === answer) {
            reveal.text = String(answer)
            roundWon(tile)
        } else {
            miss(tile)
        }
    }

    Keys.onPressed: (event) => {
        if (choices.typed(event.text))
            event.accepted = true
    }

    component Operand: Column {
        id: operand
        property int value
        property int crossed: 0
        property color tint
        property real u: 10
        property bool showDots: true
        property bool reserve: showDots
        spacing: u * 0.3
        ChunkyButton {
            width: u * 3.2
            height: width
            clickSound: false
            text: operand.value
            fontSize: width * 0.55
            color: operand.tint
        }
        Dots {
            visible: operand.reserve
            opacity: operand.showDots ? 1 : 0
            width: u * 3.2
            height: u * 2.4
            count: operand.value
            crossed: operand.crossed
            color: Theme.lip(operand.tint)
        }
    }
    component Sign: Text {
        property real u: 10
        height: u * 3.2
        verticalAlignment: Text.AlignVCenter
        color: Theme.ink
        font.family: Theme.font
        font.pixelSize: u * 2
        font.bold: true
    }

    Row {
        id: equation
        anchors.horizontalCenter: parent.horizontalCenter
        y: act.height * 0.06
        spacing: act.unit * 0.5

        Operand { u: act.unit; showDots: act.dots; value: act.a; tint: Theme.accent(3); crossed: act.op === "-" ? act.b : 0 }
        Sign { u: act.unit; text: act.op === "x" ? "×" : act.op === "-" ? "−" : "+" }
        Operand { u: act.unit; reserve: act.dots; showDots: act.dots && act.op !== "-"; value: act.b; tint: Theme.accent(act.op === "-" ? 0 : 4) }
        Sign { u: act.unit; text: "=" }
        ChunkyButton {
            width: act.unit * 3.2
            height: width
            clickSound: false
            color: Theme.surfaceAlt
            Text {
                id: reveal
                anchors.centerIn: parent
                text: "?"
                color: Theme.ink
                font.family: Theme.font
                font.pixelSize: parent.width * 0.55
                font.bold: true
            }
        }
    }

    ChoiceGrid {
        id: choices
        anchors.top: equation.bottom
        anchors.topMargin: act.unit * 0.8
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width * 0.8
        maxTileSize: act.unit * 3.4
        onChosen: (value, tile) => act.choose(value, tile)
    }
}
