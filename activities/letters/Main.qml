import QtQuick
import ClickLearn

// Letters: match a shown letter among a few choices.
//   mode "same"    - find the identical letter
//   mode "toLower" - shown upper case, find lower case
//   mode "toUpper" - shown lower case, find upper case
ActivityBase {
    id: act

    readonly property string mode: param("mode", "same")
    property string prompt: ""
    property string answer: ""
    readonly property string promptFont: param("promptFont", "print")
    readonly property string optionFont: param("optionFont", "print")

    onRoundStarted: {
        const pool = Content.chars(param("pool", "A-Z"))
        const base = Rng.pick(pool)
        let opts
        if (mode === "toLower") {
            prompt = base.toUpperCase()
            answer = base.toLowerCase()
            opts = Rng.choices(answer, Content.chars("a-z"), param("options", 3))
        } else if (mode === "toUpper") {
            prompt = base.toLowerCase()
            answer = base.toUpperCase()
            opts = Rng.choices(answer, Content.chars("A-Z"), param("options", 3))
        } else {
            prompt = base
            answer = base
            opts = Rng.choices(answer, pool, param("options", 3))
        }
        choices.options = opts
        promptCard.bounce()
    }

    function choose(value, tile) {
        if (locked)
            return
        if (value === answer) {
            tile.bounce()
            roundWon(tile)
        } else {
            miss(tile)
        }
    }

    Keys.onPressed: (event) => {
        if (choices.typed(event.text))
            event.accepted = true
    }

    ChunkyButton {
        id: promptCard
        anchors.horizontalCenter: parent.horizontalCenter
        y: act.height * 0.04
        width: Math.min(act.height * 0.36, act.width * 0.3)
        height: width
        color: act.accent
        clickSound: false
        text: act.prompt
        fontSize: width * 0.62 * Theme.fontScale(act.promptFont)
        fontFamily: Theme.fontNamed(act.promptFont)
        onClicked: bounce()
    }

    ChoiceGrid {
        id: choices
        anchors.top: promptCard.bottom
        anchors.topMargin: act.height * 0.08
        anchors.bottom: parent.bottom
        anchors.bottomMargin: act.height * 0.04
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width * 0.9
        maxTileSize: act.height * 0.3
        fontName: act.optionFont
        onChosen: (value, tile) => act.choose(value, tile)
    }
}
