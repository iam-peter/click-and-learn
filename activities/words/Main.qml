import QtQuick
import Sprout

// Spelling: build a word from shuffled letter tiles, by tapping or typing.
//   mode "copy"   - the word is shown faintly in the slots
//   mode "listen" - only spoken (shown faintly anyway without a voice)
// Word lists live in the manifest, so other languages are just data.
ActivityBase {
    id: act

    readonly property bool listening: param("mode", "copy") === "listen" && Prefs.voice && Speech.available
    property string word: "cat"
    property int next: 0
    property var tiles: []      // [{ch, used}]

    onRoundStarted: {
        word = Rng.pick(param("words", ["cat"]).filter(w => w !== word))
        next = 0
        const letters = word.split("")
        const extras = Rng.sample(Content.lower.split("").filter(c => word.indexOf(c) < 0), param("extra", 0))
        tiles = Rng.shuffle(letters.concat(extras)).map(c => ({ ch: c, used: false }))
        sayWord()
    }

    function sayWord() { say(word) }

    function put(ch, tileItem) {
        if (locked || next >= word.length)
            return
        if (ch !== word[next]) {
            miss(tileItem || slots.itemAt(next))
            return
        }
        // use the first free tile with this letter
        const t = tiles.slice()
        const i = t.findIndex(x => x.ch === ch && !x.used)
        if (i >= 0)
            t[i] = { ch: ch, used: true }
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
            const i = tiles.findIndex(x => x.ch === t && !x.used)
            put(t, i >= 0 ? tileRep.itemAt(i) : null)
        }
    }

    ChunkyButton {
        id: speaker
        visible: Prefs.voice
        anchors.horizontalCenter: parent.horizontalCenter
        y: act.height * 0.02
        width: act.unit * 1.8
        height: width
        icon: "speaker"
        onClicked: act.sayWord()
    }

    Row {
        id: slotRow
        anchors.horizontalCenter: parent.horizontalCenter
        y: act.height * 0.2
        spacing: slot * 0.15
        readonly property real slot: Math.min(act.unit * 2.6, act.width * 0.8 / Math.max(1, act.word.length * 1.15))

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
                text: filled || !act.listening ? act.word[index] : ""
                textColor: filled ? Theme.on(act.accent) : Theme.alpha(Theme.ink, 0.25)
                fontSize: width * 0.62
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
        anchors.topMargin: act.height * 0.12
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
                fontSize: width * 0.55
                clickSound: false
                enabled: !modelData.used
                opacity: modelData.used ? 0.15 : 1
                onClicked: act.put(modelData.ch, letterTile)
            }
        }
    }
}
