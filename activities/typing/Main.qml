import QtQuick
import ClickLearn

// Keyboard: catch falling letters by pressing their keys.
ActivityBase {
    id: act

    readonly property var chars: Content.chars(param("chars", "fj"))
    readonly property real speed: param("speed", 1.0)
    readonly property bool upper: param("upper", true)
    readonly property bool digits: chars.length > 0 && chars[0] >= "0" && chars[0] <= "9"
    // the lowest falling letter: the one to catch next
    property Item target: null

    function display(c) { return upper ? c.toUpperCase() : c }

    function lowest() {
        let best = null
        for (let i = 0; i < sky.children.length; ++i) {
            const d = sky.children[i]
            if (!d.done && (!best || d.y > best.y))
                best = d
        }
        return best
    }

    onLevelStarted: {
        for (let i = sky.children.length - 1; i >= 0; --i)
            sky.children[i].destroy()
        target = null
    }

    Keys.onPressed: (event) => {
        const t = event.text.toLowerCase()
        if (t.length !== 1 || locked)
            return
        event.accepted = true
        handleKey(t)
    }

    function handleKey(t) {
        keyboard.flash(t)
        // catch the lowest matching letter
        let hit = null
        for (let i = 0; i < sky.children.length; ++i) {
            const d = sky.children[i]
            if (!d.done && d.letter === t && (!hit || d.y > hit.y))
                hit = d
        }
        if (hit) {
            hit.catchIt()
            Sfx.play("pop")
            act.point(hit)
        } else {
            Sfx.play("bad")
        }
        target = lowest()
    }

    Item {
        id: sky
        clip: true
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: keyboard.top
        anchors.bottomMargin: act.unit * 0.4
    }

    Timer {
        interval: param("spawnMs", 2200)
        repeat: true
        running: act.running
        triggeredOnStart: true
        onTriggered: {
            const size = act.unit * 1.7
            const drop = dropC.createObject(sky, {
                letter: Rng.pick(act.chars),
                size: size,
                x: Rng.uniform(0, sky.width - size),
                y: -size,
                tint: Theme.accent(Rng.between(0, 5)),
                fallMs: (sky.height + size) / (act.unit * 1.6 * act.speed) * 1000
            })
            drop.landed.connect(() => {
                Sfx.play("plop")
                act.target = act.lowest()
            })
            if (!act.target)
                act.target = drop
        }
    }

    Component {
        id: dropC
        LetterDrop { display: act.display(letter) }
    }

    // a mini keyboard that shows where the next key is
    Column {
        id: keyboard
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: key * 0.15
        readonly property real key: Math.min(act.unit * 1.25, act.width / 12)

        function flash(c) {
            for (let r = 0; r < rowsRep.count; ++r) {
                const row = rowsRep.itemAt(r)
                for (let k = 0; k < row.keys.count; ++k) {
                    const cap = row.keys.itemAt(k)
                    if (cap.ch === c)
                        cap.press()
                }
            }
        }

        Repeater {
            id: rowsRep
            model: act.digits ? ["1234567890"] : Content.keyboardRows
            delegate: Row {
                required property string modelData
                required property int index
                property alias keys: capsRep
                x: index * keyboard.key * 0.45
                spacing: keyboard.key * 0.15
                Repeater {
                    id: capsRep
                    model: modelData.split("")
                    delegate: ChunkyButton {
                        id: cap
                        required property string modelData
                        readonly property string ch: modelData
                        readonly property bool inPlay: act.chars.indexOf(ch) >= 0
                        readonly property bool isTarget: act.target !== null && act.target.letter === ch
                        width: keyboard.key
                        height: keyboard.key
                        enabled: inPlay
                        clickSound: false
                        text: act.display(ch)
                        fontSize: keyboard.key * 0.42
                        color: isTarget ? Theme.accent(1) : (inPlay ? Theme.surface : Theme.surfaceAlt)
                        function press() { bounce() }
                        // clicking a key works too, for kids still hunting
                        onClicked: act.handleKey(ch)
                    }
                }
            }
        }
    }
}
