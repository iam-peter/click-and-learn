import QtQuick
import Sprout

// Spelling: build a word from shuffled letter tiles, by tapping or typing.
//   mode "copy"   - the word is shown faintly in the slots
//   mode "listen" - only spoken (shown faintly anyway without a voice)
//   mode "read"   - slots start empty; read the word from the model line
// "model": "script" writes the whole word joined-up above the slots, and
// "slotFont" / "tileFont" pick print or Schreibschrift for each part.
// Matching ignores case, so German nouns keep their capital letter.
// Word lists live in the manifest, so other languages are just data.
ActivityBase {
    id: act

    readonly property bool listening: param("mode", "copy") === "listen" && Prefs.voice && Speech.available
    property string word: "cat"
    property int next: 0
    property var tiles: []      // [{ch, used}]
    readonly property string mode: param("mode", "copy")
    readonly property string model: param("model", "")
    readonly property string slotFont: param("slotFont", "print")
    readonly property string tileFont: param("tileFont", "print")
    readonly property bool ghosts: mode === "copy" || (mode === "listen" && !listening)

    onRoundStarted: {
        word = Rng.pick(param("words", ["cat"]).filter(w => w !== word))
        next = 0
        const letters = word.split("")
        const extras = Rng.sample(Content.lower.split("").filter(c => word.toLowerCase().indexOf(c) < 0), param("extra", 0))
        tiles = Rng.shuffle(letters.concat(extras)).map(c => ({ ch: c, used: false }))
        sayWord()
    }

    function sayWord() { say(word) }

    function put(ch, tileItem) {
        if (locked || next >= word.length)
            return
        if (ch.toLowerCase() !== word[next].toLowerCase()) {
            miss(tileItem || slots.itemAt(next))
            return
        }
        // use the first free tile with this letter
        const t = tiles.slice()
        const i = t.findIndex(x => x.ch.toLowerCase() === ch.toLowerCase() && !x.used)
        if (i >= 0)
            t[i] = { ch: t[i].ch, used: true }
        tiles = t
        Sfx.play("pop")
        next++
        if (next === word.length) {
            say(word)
            roundWon(slotRow)
        }
    }

    Keys.onPressed: (event) => {
        const t = event.text.toLowerCase()
        if (t.length === 1 && t >= "a" && t <= "z") {
            event.accepted = true
            const i = tiles.findIndex(x => x.ch.toLowerCase() === t && !x.used)
            put(t, i >= 0 ? tileRep.itemAt(i) : null)
        }
    }

    ChunkyButton {
        id: speaker
        visible: Prefs.voice && Features.speech
        anchors.horizontalCenter: parent.horizontalCenter
        y: act.height * 0.02
        width: act.unit * (act.model !== "" ? 1.4 : 1.8)
        height: width
        icon: "speaker"
        onClicked: act.sayWord()
    }

    // the whole word, joined-up
    Text {
        id: modelWord
        visible: act.model !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: speaker.bottom
        text: act.word
        color: Theme.ink
        font.family: Theme.fontNamed(act.model)
        font.pixelSize: act.unit * 2.2 * Theme.fontScale(act.model)
    }

    Row {
        id: slotRow
        anchors.horizontalCenter: parent.horizontalCenter
        y: act.height * 0.2
        anchors.top: act.model !== "" ? modelWord.bottom : undefined
        anchors.topMargin: act.height * 0.03
        spacing: slot * 0.15
        readonly property real slot: Math.min(act.unit * (act.model !== "" ? 2.0 : 2.6), act.width * 0.8 / Math.max(1, act.word.length * 1.15))

        Repeater {
            id: slots
            model: act.word.length
            delegate: ChunkyButton {
                id: slotItem
                required property int index
                readonly property bool filled: index < act.next
                readonly property bool current: index === act.next
                width: slotRow.slot
                height: slotRow.slot * 1.15
                clickSound: false
                color: filled ? act.accent : (current ? Theme.surface : Theme.surfaceAlt)
                text: filled || act.ghosts ? act.word[index] : ""
                textColor: filled ? Theme.on(act.accent) : Theme.alpha(Theme.ink, 0.25)
                fontSize: width * 0.62 * Theme.fontScale(act.slotFont)
                fontFamily: Theme.fontNamed(act.slotFont)
                scale: current ? 1.08 : 1
                Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                Rectangle {
                    visible: slotItem.current
                    anchors.fill: parent
                    radius: slotItem.radius
                    color: "transparent"
                    border.color: act.accent
                    border.width: Math.max(3, slotItem.width * 0.06)
                }
                onFilledChanged: if (filled) bounce()
            }
        }
    }

    Flow {
        id: tray
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: slotRow.bottom
        anchors.topMargin: act.model !== "" ? act.height * 0.05 : act.height * 0.12
        readonly property real tile: Math.min(act.unit * 2.2, act.width * 0.86 / Math.max(4, act.tiles.length * 1.2))
        width: Math.min(act.width * 0.9, act.tiles.length * tile * 1.2)
        spacing: tile * 0.2

        Repeater {
            id: tileRep
            model: act.tiles
            delegate: ChunkyButton {
                id: letterTile
                required property var modelData
                required property int index
                width: tray.tile
                height: tray.tile
                text: modelData.ch
                fontSize: width * 0.55 * Theme.fontScale(act.tileFont)
                fontFamily: Theme.fontNamed(act.tileFont)
                clickSound: false
                enabled: !modelData.used
                opacity: modelData.used ? 0.15 : 1
                onClicked: act.put(modelData.ch, letterTile)
            }
        }
    }
}
