import QtQuick
import Sprout

// Numbers: count scattered shapes, then pick the matching numeral.
// Tapping a shape marks it counted and says the running number aloud.
ActivityBase {
    id: act
    relayoutOnResize: true

    property int answer: 0
    property var spots: []
    property string kind: "star"
    property color tint: Theme.accent(1)
    property int tapped: 0

    onRoundStarted: {
        answer = Rng.int(param("min", 1), param("max", 5))
        kind = Rng.pick(Content.shapes)
        tint = Theme.accent(Rng.int(0, 5))
        tapped = 0
        const cell = Math.min(field.width, field.height) / (answer > 10 ? 4 : answer > 5 ? 3.2 : 2.6)
        spots = []
        spots = Rng.scatter(answer, field.width, field.height, Math.min(cell, Math.sqrt(field.width * field.height / (answer * 1.6))))
        choices.options = Rng.numberChoices(answer, param("options", 3), 1, Math.max(param("max", 5) + 2, 5))
    }

    function choose(value, tile) {
        if (locked)
            return
        if (value === answer) {
            say(String(answer))
            roundWon(tile)
        } else {
            miss(tile)
        }
    }

    Keys.onPressed: (event) => {
        if (choices.typed(event.text))
            event.accepted = true
    }

    Rectangle {
        id: board
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: parent.height * 0.66
        radius: act.unit
        color: Theme.alpha(Theme.surface, 0.7)

        Item {
            id: field
            anchors.fill: parent
            anchors.margins: act.unit * 0.6

            Repeater {
                model: act.spots
                delegate: Item {
                    id: thing
                    required property var modelData
                    required property int index
                    property int countedAs: 0
                    readonly property real size: Math.min(field.width, field.height) / (act.answer > 10 ? 5.2 : act.answer > 5 ? 4.2 : 3.4)
                    width: size
                    height: size
                    x: modelData.x - size / 2
                    y: modelData.y - size / 2
                    scale: 0

                    ShapeItem {
                        anchors.fill: parent
                        kind: act.kind
                        color: act.tint
                        depth: thing.size * 0.06
                        opacity: thing.countedAs ? 0.45 : 1
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: thing.countedAs > 0
                        text: thing.countedAs
                        color: Theme.ink
                        font.family: Theme.font
                        font.pixelSize: thing.size * 0.42
                        font.bold: true
                    }

                    SequentialAnimation on scale {
                        PauseAnimation { duration: thing.index * 60 }
                        NumberAnimation { to: 1; duration: 320; easing.type: Easing.OutBack }
                    }
                    TapHandler {
                        onTapped: {
                            if (thing.countedAs)
                                return
                            thing.countedAs = ++act.tapped
                            Sfx.play("pop")
                            act.say(String(thing.countedAs))
                        }
                    }
                }
            }
        }
    }

    ChoiceGrid {
        id: choices
        anchors.top: board.bottom
        anchors.topMargin: act.unit * 0.6
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width * 0.8
        colorFor: (v, i) => Theme.surface
        onChosen: (value, tile) => act.choose(value, tile)
    }
}
