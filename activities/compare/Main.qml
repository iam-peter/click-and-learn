import QtQuick
import Sprout

// Comparing: tap the side with more/fewer, or choose <, = or >.
//   show "things"  - scattered shapes      show "numbers" - numerals
//   show "both"    - numeral above shapes
ActivityBase {
    id: act

    readonly property string mode: param("mode", "more")
    readonly property string show: param("show", "things")
    readonly property bool signs: mode === "signs"
    property int leftCount: 1
    property int rightCount: 2
    property string ask: "more"
    property string kind: "star"

    onRoundStarted: {
        const max = param("max", 5)
        leftCount = Rng.between(1, max)
        do {
            rightCount = Rng.between(1, max)
        } while (rightCount === leftCount && !(signs && Math.random() < 0.2))
        ask = mode === "mixed" ? Rng.pick(["more", "fewer"]) : (mode === "fewer" ? "fewer" : "more")
        kind = Rng.pick(Content.shapes)
        leftPanel.relayout()
        rightPanel.relayout()
        if (signs) {
            sign.text = "?"
            say(leftCount + " and " + rightCount)
        } else {
            say(prompt.text)
        }
    }

    function pickSide(isLeft, panel) {
        if (locked || signs)
            return
        const mine = isLeft ? leftCount : rightCount, other = isLeft ? rightCount : leftCount
        const ok = ask === "more" ? mine > other : mine < other
        if (ok) {
            panel.bounce()
            roundWon(panel)
        } else {
            miss(panel)
        }
    }

    function pickSign(value, tile) {
        if (locked)
            return
        const answer = leftCount < rightCount ? "<" : leftCount > rightCount ? ">" : "="
        if (value === answer) {
            sign.text = value
            say(leftCount + (value === "<" ? " is less than " : value === ">" ? " is more than " : " equals ") + rightCount)
            roundWon(tile)
        } else {
            miss(tile)
        }
    }

    Keys.onPressed: (event) => {
        if (signs && grid.typed(event.text))
            event.accepted = true
        else if (!signs && event.key === Qt.Key_Left) { pickSide(true, leftPanel); event.accepted = true }
        else if (!signs && event.key === Qt.Key_Right) { pickSide(false, rightPanel); event.accepted = true }
    }

    Text {
        id: prompt
        anchors.horizontalCenter: parent.horizontalCenter
        y: act.height * 0.01
        text: act.signs ? "Which sign fits?" : (act.ask === "more" ? (act.show === "numbers" ? "Which is bigger?" : "Which has more?")
                                                                   : "Which has fewer?")
        color: Theme.ink
        font.family: Theme.font
        font.pixelSize: act.unit * 1.1
        font.bold: true
    }

    component Panel: ChunkyButton {
        id: panel
        property int count: 1
        property var spots: []
        property string kind: "star"
        property color tint: Theme.accent(0)
        property string show: "things"
        property real cell: 10
        clickSound: false

        function relayout() {
            const pad = width * 0.1
            const topSpace = show === "both" ? height * 0.3 : 0
            const w = width - 2 * pad, h = height - 2 * pad - topSpace - depth
            cell = Rng.cellFor(count, w, h, Math.min(w, h) / (count > 6 ? 3 : 2.2))
            spots = Rng.scatter(count, w, h, cell).map(p => Qt.point(p.x + pad, p.y + pad + topSpace))
        }

        Text {
            visible: panel.show !== "things"
            anchors.horizontalCenter: parent.horizontalCenter
            y: panel.show === "both" ? panel.height * 0.02 : (panel.height - panel.depth - height) / 2
            text: panel.count
            color: Theme.ink
            font.family: Theme.font
            font.pixelSize: panel.show === "both" ? panel.height * 0.24 : panel.height * 0.5
            font.bold: true
        }
        Repeater {
            model: panel.show === "numbers" ? [] : panel.spots
            delegate: ShapeItem {
                required property var modelData
                required property int index
                readonly property real s: panel.cell * 0.72
                width: s
                height: s
                x: modelData.x - s / 2
                y: modelData.y - s / 2
                kind: panel.kind
                color: panel.tint
                depth: s * 0.06
                scale: 0
                SequentialAnimation on scale {
                    PauseAnimation { duration: index * 40 }
                    NumberAnimation { to: 1; duration: 260; easing.type: Easing.OutBack }
                }
            }
        }
    }

    Row {
        id: panels
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: prompt.bottom
        anchors.topMargin: act.height * 0.03
        spacing: act.width * 0.04
        readonly property real panelW: Math.min(act.width * 0.4, act.height * 0.62)
        readonly property real panelH: act.signs ? act.height * 0.5 : act.height * 0.78

        Panel {
            id: leftPanel
            width: panels.panelW
            height: panels.panelH
            count: act.leftCount
            kind: act.kind
            tint: Theme.accent(3)
            show: act.show
            onClicked: act.pickSide(true, leftPanel)
        }
        Text {
            id: sign
            visible: act.signs
            anchors.verticalCenter: parent.verticalCenter
            text: "?"
            color: Theme.ink
            font.family: Theme.font
            font.pixelSize: act.unit * 2.6
            font.bold: true
        }
        Panel {
            id: rightPanel
            width: panels.panelW
            height: panels.panelH
            count: act.rightCount
            kind: act.kind
            tint: Theme.accent(0)
            show: act.show
            onClicked: act.pickSide(false, rightPanel)
        }
    }

    ChoiceGrid {
        id: grid
        visible: act.signs
        enabled: act.signs
        anchors.top: panels.bottom
        anchors.topMargin: act.height * 0.04
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width * 0.6
        options: ["<", "=", ">"]
        onChosen: (value, tile) => act.pickSign(value, tile)
    }
}
