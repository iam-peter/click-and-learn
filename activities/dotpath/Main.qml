import QtQuick
import QtQuick.Shapes
import Sprout

// Number order: tap dots in sequence; the joined dots draw a picture.
// Pictures are polygons in a unit square; extra dots are added along the
// longest edges, so any `dots` count still traces the outline.
ActivityBase {
    id: act

    readonly property var pictures: ({
        gem:    [[0.3, 0.12], [0.7, 0.12], [0.94, 0.38], [0.5, 0.94], [0.06, 0.38]],
        house:  [[0.5, 0.05], [0.95, 0.45], [0.82, 0.45], [0.82, 0.95], [0.18, 0.95], [0.18, 0.45], [0.05, 0.45]],
        fish:   [[0.04, 0.5], [0.24, 0.26], [0.52, 0.18], [0.76, 0.36], [0.96, 0.16], [0.96, 0.84], [0.76, 0.64], [0.52, 0.82], [0.24, 0.74]],
        rocket: [[0.5, 0.02], [0.66, 0.24], [0.66, 0.68], [0.84, 0.9], [0.6, 0.84], [0.5, 0.96], [0.4, 0.84], [0.16, 0.9], [0.34, 0.68], [0.34, 0.24]],
        boat:   [[0.52, 0.04], [0.86, 0.52], [0.52, 0.52], [0.52, 0.6], [0.96, 0.6], [0.78, 0.92], [0.22, 0.92], [0.04, 0.6], [0.47, 0.6], [0.47, 0.04]],
        star:   starPoints(),
        heart:  heartPoints()
    })
    readonly property var pictureNames: ({ gem: "a jewel", house: "a house", fish: "a fish", rocket: "a rocket",
                                           boat: "a boat", star: "a star", heart: "a heart" })

    property var points: []      // normalised dot positions
    property var labels: []
    property int next: 0         // index of the dot to tap
    property bool done: false
    property string picture: "gem"
    property color ink: Theme.accent(4)

    function starPoints() {
        const p = []
        for (let i = 0; i < 10; ++i) {
            const r = i % 2 ? 0.2 : 0.47, a = -Math.PI / 2 + i * Math.PI / 5
            p.push([0.5 + r * Math.cos(a), 0.53 + r * Math.sin(a)])
        }
        return p
    }
    function heartPoints() {
        const p = []
        for (let i = 0; i < 16; ++i) {
            const t = Math.PI + i * 2 * Math.PI / 16
            const x = 16 * Math.pow(Math.sin(t), 3)
            const y = 13 * Math.cos(t) - 5 * Math.cos(2 * t) - 2 * Math.cos(3 * t) - Math.cos(4 * t)
            p.push([0.5 + x / 36, 0.45 - y / 34])
        }
        return p
    }

    // Insert points on the longest edges until there are n.
    function densify(poly, n) {
        const p = poly.slice()
        while (p.length < n) {
            let best = 0, bestLen = -1
            for (let i = 0; i < p.length; ++i) {
                const a = p[i], b = p[(i + 1) % p.length]
                const len = Math.hypot(a[0] - b[0], a[1] - b[1])
                if (len > bestLen) { bestLen = len; best = i }
            }
            const a = p[best], b = p[(best + 1) % p.length]
            p.splice(best + 1, 0, [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2])
        }
        return p
    }

    function makeLabels(kind, n) {
        const out = []
        for (let i = 0; i < n; ++i) {
            switch (kind) {
            case "letters": out.push(Content.upper[i % 26]); break
            case "down":    out.push(String(n - i)); break
            case "twos":    out.push(String(2 * (i + 1))); break
            case "tens":    out.push(String(10 * (i + 1))); break
            default:        out.push(String(i + 1))
            }
        }
        return out
    }

    onRoundStarted: {
        const n = param("dots", 8)
        const fits = Object.keys(pictures).filter(k => pictures[k].length <= n && k !== picture)
        picture = Rng.pick(fits.length ? fits : ["gem"])
        points = densify(pictures[picture], n)
        labels = makeLabels(param("labels", "numbers"), points.length)
        ink = Theme.accent(Rng.between(0, 5))
        next = 0
        done = false
        idle.restart()
        say("Start at " + labels[0])
    }

    function tap(i, dot) {
        if (locked || done)
            return
        if (i !== next) {
            miss(dot)
            return
        }
        Sfx.play("pop")
        next++
        idle.restart()
        if (next === points.length) {
            done = true
            say(pictureNames[picture])
            roundWon(board)
        }
    }

    // after a pause, the next dot starts to wiggle
    Timer { id: idle; interval: 5000 }

    Item {
        id: board
        anchors.centerIn: parent
        width: Math.min(parent.width, parent.height) * 0.95
        height: width

        function pos(p) { return Qt.point(p[0] * width, p[1] * height) }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: act.ink
                strokeWidth: Math.max(4, board.width * 0.014)
                fillColor: act.done ? Theme.alpha(act.ink, 0.28) : "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathPolyline {
                    path: {
                        const pts = act.points.slice(0, act.next).map(p => board.pos(p))
                        if (act.done && pts.length)
                            pts.push(pts[0])
                        return pts
                    }
                }
            }
        }

        Repeater {
            model: act.points.length
            delegate: Item {
                id: dot
                required property int index
                readonly property bool joined: index < act.next
                readonly property bool isNext: index === act.next && !act.done
                readonly property real size: Math.max(Theme.px(26), board.width * (act.points.length > 14 ? 0.036 : 0.045))
                x: act.points[index][0] * board.width - size / 2
                y: act.points[index][1] * board.height - size / 2
                width: size
                height: size

                function shake() { wiggle.restart() }

                Rectangle {
                    id: disc
                    anchors.fill: parent
                    radius: width / 2
                    color: dot.joined ? act.ink : Theme.surface
                    border.color: dot.joined ? act.ink : Theme.ink
                    border.width: Math.max(2, dot.size * 0.1)
                    scale: dot.isNext && !idle.running ? 1.3 : 1
                    Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutBack } }
                }
                Text {
                    // keep labels off the line: push them away from the centre
                    readonly property real dx: act.points[dot.index][0] - 0.5
                    readonly property real dy: act.points[dot.index][1] - 0.5
                    readonly property real d: Math.max(0.001, Math.hypot(dx, dy))
                    x: dot.size / 2 + dx / d * dot.size * 1.05 - width / 2
                    y: dot.size / 2 + dy / d * dot.size * 1.05 - height / 2
                    text: act.labels[dot.index] || ""
                    color: dot.joined ? Theme.inkSoft : Theme.ink
                    font.family: Theme.font
                    font.pixelSize: dot.size * 0.85
                    font.bold: true
                }
                SequentialAnimation {
                    id: wiggle
                    NumberAnimation { target: disc; property: "rotation"; to: 25; duration: 60 }
                    NumberAnimation { target: disc; property: "rotation"; to: -25; duration: 90 }
                    NumberAnimation { target: disc; property: "rotation"; to: 0; duration: 60 }
                }
                // generous hit area for small fingers
                TapHandler {
                    margin: dot.size * 0.6
                    onTapped: act.tap(dot.index, dot)
                }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }
        }
    }
}
