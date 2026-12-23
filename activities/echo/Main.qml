import QtQuick
import ClickLearn

// Memory and listening: Pip plays a sequence on musical pads, the child
// repeats it. A slip simply replays the tune; there is no losing.
ActivityBase {
    id: act

    readonly property int padCount: param("pads", 4)
    readonly property var kinds: ["circle", "star", "heart", "diamond", "triangle", "square"]
    property var tune: []
    property int step: 0          // how far the child has got
    property bool playing: false  // Pip's turn
    property int playIndex: -1

    onLevelStarted: player.stop()

    onRoundStarted: {
        const t = []
        for (let i = 0; i < param("length", 3); ++i)
            t.push(Rng.between(0, padCount - 1))
        tune = t
        play()
    }

    function play() {
        step = 0
        playing = true
        playIndex = -1
        player.restart()
    }

    Timer {
        id: player
        interval: act.param("speed", 650)
        repeat: true
        onTriggered: {
            act.playIndex++
            if (act.playIndex >= act.tune.length) {
                stop()
                act.playing = false
                return
            }
            const i = act.tune[act.playIndex]
            Sfx.play("note" + i)
            pads.itemAt(i).flash()
        }
    }

    Timer {
        id: replay
        interval: 1100
        onTriggered: act.play()
    }

    function press(i) {
        if (locked || playing || replay.running)
            return
        const pad = pads.itemAt(i)
        pad.flash()
        if (tune[step] !== i) {
            miss(pad)
            replay.start()
            return
        }
        Sfx.play("note" + i)
        step++
        if (step === tune.length)
            roundWon(pad)
    }

    Keys.onPressed: (event) => {
        const i = parseInt(event.text) - 1
        if (i >= 0 && i < padCount) {
            event.accepted = true
            press(i)
        }
    }

    // whose turn
    Row {
        id: status
        anchors.horizontalCenter: parent.horizontalCenter
        y: act.height * 0.02
        spacing: act.unit * 0.4
        Mascot {
            height: act.unit * 2.2
            width: height / 1.2
            mood: act.playing ? "wow" : "happy"
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: act.playing || replay.running ? "Listen..." : "Your turn!"
            color: Theme.ink
            font.family: Theme.font
            font.pixelSize: act.unit * 1.1
            font.bold: true
        }
    }

    // progress through the tune
    Row {
        id: progress
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: status.bottom
        anchors.topMargin: act.unit * 0.3
        spacing: act.unit * 0.3
        Repeater {
            model: act.tune.length
            delegate: Rectangle {
                required property int index
                width: act.unit * 0.5
                height: width
                radius: width / 2
                color: index < act.step ? Theme.accent(act.tune[index]) : Theme.line
                Behavior on color { ColorAnimation { duration: 150 } }
            }
        }
    }

    Grid {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: progress.bottom
        anchors.topMargin: act.height * 0.06
        columns: act.padCount > 4 ? 3 : act.padCount
        readonly property int rows: Math.ceil(act.padCount / columns)
        readonly property real pad: Math.min(act.width * 0.8 / (columns * 1.15),
                                             (act.height * 0.66) / (rows * 1.15))
        spacing: pad * 0.15

        Repeater {
            id: pads
            model: act.padCount
            delegate: ChunkyButton {
                id: padItem
                required property int index
                property bool lit: false
                width: parent.pad
                height: width
                radius: width * 0.3
                clickSound: false
                color: lit ? Qt.lighter(Theme.accent(index), 1.3) : Theme.accent(index)
                scale: lit ? 1.08 : 1
                Behavior on scale { NumberAnimation { duration: 90 } }

                function flash() { lit = true; unlight.restart() }
                Timer { id: unlight; interval: 280; onTriggered: padItem.lit = false }

                ShapeItem {
                    anchors.centerIn: parent
                    width: parent.width * 0.42
                    height: width
                    kind: act.kinds[padItem.index]
                    color: "white"
                    opacity: padItem.lit ? 1 : 0.75
                }
                Text {
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: parent.width * 0.1
                    text: padItem.index + 1
                    color: Theme.on(Theme.accent(padItem.index))
                    opacity: 0.6
                    font.family: Theme.font
                    font.pixelSize: parent.width * 0.14
                    font.bold: true
                }
                onClicked: act.press(index)
            }
        }
    }
}
