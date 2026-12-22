import QtQuick
import Sprout

// Time: read an analogue clock. Minutes come from `minutes` (a list) or
// every `step` minutes; distractors are times a child would mix up
// (hands swapped, the next hour, nearby minutes).
ActivityBase {
    id: act

    property int hour: 3
    property int minute: 0

    function fmt(h, m) { return h + ":" + (m < 10 ? "0" : "") + m }
    function wrapH(h) { return ((h - 1 + 12) % 12) + 1 }

    onRoundStarted: {
        const step = param("step", 0)
        const mins = step > 0 ? Array.from({ length: 60 / step }, (_, i) => i * step) : param("minutes", [0])
        hour = Rng.between(1, 12)
        minute = Rng.pick(mins)
        const answer = fmt(hour, minute)
        const tricky = [
            fmt(wrapH(hour + 1), minute),
            fmt(wrapH(hour - 1), minute),
            fmt(wrapH(Math.round(minute / 5) || 12), (hour % 12) * 5),   // hands swapped
            fmt(hour, Rng.pick(mins.length > 1 ? mins.filter(m => m !== minute) : [30])),
            fmt(wrapH(hour + Rng.between(2, 5)), minute)
        ].filter((t, i, a) => t !== answer && a.indexOf(t) === i)
        grid.options = Rng.shuffle([answer].concat(Rng.sample(tricky, param("options", 3) - 1)))
        say(minute === 0 ? "What time is it?" : "What time does the clock show?")
    }

    function choose(value, tile) {
        if (locked)
            return
        if (value === fmt(hour, minute)) {
            say(minute === 0 ? hour + " o'clock" : value)
            roundWon(tile)
        } else {
            miss(tile)
        }
    }

    Keys.onPressed: (event) => {
        if (grid.typed(event.text))
            event.accepted = true
    }

    Item {
        id: clock
        anchors.horizontalCenter: parent.horizontalCenter
        y: act.height * 0.02
        width: act.height * 0.6
        height: width

        // body with a lip
        Rectangle {
            anchors.fill: parent
            anchors.topMargin: parent.height * 0.04
            radius: width / 2
            color: Theme.lip(act.accent)
        }
        Rectangle {
            id: face
            width: parent.width
            height: parent.height * 0.96
            radius: width / 2
            color: act.accent
            Rectangle {
                anchors.centerIn: parent
                width: parent.width * 0.86
                height: width
                radius: width / 2
                color: Theme.surface
            }
        }

        // minute ticks
        Repeater {
            model: 60
            delegate: Rectangle {
                required property int index
                readonly property bool big: index % 5 === 0
                x: face.width / 2 - width / 2
                y: face.height / 2 - face.width * 0.4
                width: big ? face.width * 0.014 : face.width * 0.007
                height: big ? face.width * 0.04 : face.width * 0.02
                radius: width / 2
                color: big ? Theme.ink : Theme.inkSoft
                transform: Rotation {
                    origin.x: width / 2
                    origin.y: face.width * 0.4
                    angle: index * 6
                }
            }
        }

        // hour numbers
        Repeater {
            model: 12
            delegate: Text {
                required property int index
                readonly property real a: (index + 1) * Math.PI / 6
                text: index + 1
                color: Theme.ink
                font.family: Theme.font
                font.pixelSize: face.width * 0.085
                font.bold: true
                x: face.width / 2 + Math.sin(a) * face.width * 0.31 - width / 2
                y: face.height / 2 - Math.cos(a) * face.width * 0.31 - height / 2
            }
        }

        // hour hand
        Rectangle {
            id: hourHand
            readonly property real length: face.width * 0.2
            x: face.width / 2 - width / 2
            y: face.height / 2 - length
            width: face.width * 0.05
            height: length + width / 2
            radius: width / 2
            color: Theme.ink
            antialiasing: true
            transform: Rotation {
                origin.x: hourHand.width / 2
                origin.y: hourHand.length
                angle: ((act.hour % 12) + act.minute / 60) * 30
                Behavior on angle { RotationAnimation { duration: 600; direction: RotationAnimation.Shortest; easing.type: Easing.OutBack } }
            }
        }
        // minute hand
        Rectangle {
            id: minuteHand
            readonly property real length: face.width * 0.32
            x: face.width / 2 - width / 2
            y: face.height / 2 - length
            width: face.width * 0.032
            height: length + width / 2
            radius: width / 2
            color: Theme.accent(0)
            antialiasing: true
            transform: Rotation {
                origin.x: minuteHand.width / 2
                origin.y: minuteHand.length
                angle: act.minute * 6
                Behavior on angle { RotationAnimation { duration: 600; direction: RotationAnimation.Shortest; easing.type: Easing.OutBack } }
            }
        }
        Rectangle {
            anchors.centerIn: face
            width: face.width * 0.07
            height: width
            radius: width / 2
            color: Theme.ink
        }
    }

    ChoiceGrid {
        id: grid
        anchors.top: clock.bottom
        anchors.topMargin: act.height * 0.05
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width * 0.86
        gap: 0.18
        columns: options.length
        onChosen: (value, tile) => act.choose(value, tile)
    }
}
