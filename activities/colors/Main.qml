import QtQuick
import Sprout

// Colours: match a colour, read its name, or predict a paint mix.
//   mode "match" - the easel shows a colour, find it
//   mode "word"  - the easel shows the colour's name (and says it)
//   mode "mix"   - the easel shows two paints, find what they make
ActivityBase {
    id: act

    readonly property string mode: param("mode", "match")
    readonly property var mixes: [
        ["red", "yellow", "orange"], ["blue", "yellow", "green"], ["red", "blue", "purple"],
        ["red", "white", "pink"], ["black", "white", "grey"]
    ]
    property string answer: "red"
    property var mix: []

    onRoundStarted: {
        let pool
        if (mode === "mix") {
            mix = Rng.pick(mixes)
            answer = mix[2]
            pool = ["orange", "green", "purple", "pink", "grey", "brown"]
            say(mix[0] + " and " + mix[1] + " make?")
        } else {
            pool = param("colors", "red,yellow,blue").split(",")
            answer = Rng.pick(pool)
            if (mode === "word")
                say(answer)
            else
                say("Find this colour")
        }
        grid.options = Rng.choices(answer, pool, Math.min(param("options", 3), pool.length))
        easel.bounce()
    }

    function choose(value, tile) {
        if (locked)
            return
        if (value === answer) {
            say(answer)
            roundWon(tile)
        } else {
            miss(tile)
        }
    }

    // A paint splat: a blob with a few drips.
    component Splat: Item {
        property color paint: "red"
        // light paints get a rim so they show on white
        Rectangle {
            visible: parent.paint.hslLightness > 0.85
            anchors.fill: parent
            anchors.margins: -Math.max(2, parent.width * 0.03)
            radius: width / 2
            color: Theme.line
        }
        ShapeItem {
            anchors.fill: parent
            kind: "circle"
            color: parent.paint
            depth: width * 0.05
        }
        Repeater {
            model: 3
            delegate: Rectangle {
                required property int index
                width: parent.width * 0.16
                height: width
                radius: width / 2
                color: parent.paint
                x: parent.width * [0.86, 0.02, 0.7][index]
                y: parent.height * [0.12, 0.66, 0.82][index]
            }
        }
    }

    ChunkyButton {
        id: easel
        anchors.horizontalCenter: parent.horizontalCenter
        y: act.height * 0.03
        width: act.mode === "mix" ? Math.min(act.width * 0.7, act.height * 0.75) : Math.min(act.width * 0.5, act.height * 0.42)
        height: act.height * 0.38
        clickSound: false
        onClicked: act.say(act.mode === "mix" ? act.mix[0] + " and " + act.mix[1] : act.answer)

        Splat {
            visible: act.mode === "match"
            anchors.centerIn: parent
            width: parent.height * 0.66
            height: width
            paint: Content.colors[act.answer]
        }
        Text {
            visible: act.mode === "word"
            anchors.centerIn: parent
            text: act.answer
            color: Theme.ink
            font.family: Theme.font
            font.pixelSize: parent.height * 0.38
            font.bold: true
        }
        Row {
            visible: act.mode === "mix"
            anchors.centerIn: parent
            spacing: parent.height * 0.08
            Splat { width: easel.height * 0.5; height: width; paint: Content.colors[act.mix[0] || "red"] }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "+"
                color: Theme.ink
                font.family: Theme.font
                font.pixelSize: easel.height * 0.4
                font.bold: true
            }
            Splat { width: easel.height * 0.5; height: width; paint: Content.colors[act.mix[1] || "yellow"] }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "="
                color: Theme.ink
                font.family: Theme.font
                font.pixelSize: easel.height * 0.4
                font.bold: true
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "?"
                color: Theme.inkSoft
                font.family: Theme.font
                font.pixelSize: easel.height * 0.4
                font.bold: true
            }
        }
    }

    ChoiceGrid {
        id: grid
        anchors.top: easel.bottom
        anchors.topMargin: act.height * 0.07
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width * 0.9
        maxTileSize: act.height * 0.32
        face: Component {
            Item {
                property var value
                Splat {
                    anchors.centerIn: parent
                    width: parent.width * 0.9
                    height: width
                    paint: Content.colors[parent.value] || "white"
                }
            }
        }
        onChosen: (value, tile) => act.choose(value, tile)
    }
}
