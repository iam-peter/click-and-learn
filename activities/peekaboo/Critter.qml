import QtQuick
import QtQuick.Shapes
import ClickLearn

// A garden critter peeking out of a burrow, drawn in a 100 x 160 box
// (scaled by `u`). Only the top shows: the burrow clips the rest.
//   kind: "bunny", "mouse", "frog", "chick" (tap them) or "hedgehog"
//         (sleepy: leave it be)
//   mood: "peek", "happy" (caught) or "woke" (a hedgehog that was tapped)
Item {
    id: c

    property string kind: "bunny"
    property string mood: "peek"

    readonly property real u: width / 100
    height: width * 1.6

    readonly property color fur: kind === "bunny" ? Theme.accent(5)
                               : kind === "mouse" ? Theme.accent(3)
                               : kind === "frog" ? Theme.accent(2)
                               : kind === "chick" ? Theme.accent(1)
                               : Qt.tint(Theme.accent(1), Theme.alpha(Theme.accent(0), 0.45))
    readonly property color furLight: Qt.lighter(fur, 1.22)
    readonly property color furDark: Theme.lip(fur)
    readonly property color eyeInk: Theme.dark ? Theme.bg : Theme.ink
    readonly property color shine: Theme.dark ? Theme.ink : Theme.surface
    readonly property color blush: Theme.accent(0)
    readonly property bool sleepy: kind === "hedgehog" && mood !== "woke"
    readonly property bool happy: mood === "happy"

    // ---- ears and the like, behind the body

    // bunny: long ears
    Repeater {
        model: c.kind === "bunny" ? 2 : 0
        delegate: Rectangle {
            required property int index
            x: (index ? 58 : 20) * c.u
            y: 2 * c.u
            width: 22 * c.u; height: 62 * c.u
            radius: width / 2
            rotation: index ? 9 : -9
            transformOrigin: Item.Bottom
            color: c.fur
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 8 * c.u
                width: 10 * c.u; height: 44 * c.u
                radius: width / 2
                color: Qt.tint(c.furLight, Theme.alpha(c.blush, 0.25))
            }
        }
    }
    // mouse: big round ears
    Repeater {
        model: c.kind === "mouse" ? 2 : 0
        delegate: Rectangle {
            required property int index
            x: (index ? 56 : 0) * c.u
            y: 24 * c.u
            width: 44 * c.u; height: width
            radius: width / 2
            color: c.fur
            Rectangle {
                anchors.centerIn: parent
                width: parent.width * 0.6; height: width
                radius: width / 2
                color: Qt.lighter(c.fur, 1.3)
            }
        }
    }
    // frog: eye bumps
    Repeater {
        model: c.kind === "frog" ? 2 : 0
        delegate: Rectangle {
            required property int index
            x: (index ? 54 : 6) * c.u
            y: 30 * c.u
            width: 40 * c.u; height: width
            radius: width / 2
            color: c.fur
        }
    }
    // chick: a tuft
    Repeater {
        model: c.kind === "chick" ? 3 : 0
        delegate: ShapeItem {
            required property int index
            kind: "drop"
            color: c.furDark
            roundness: 3
            width: 22 * c.u; height: width
            x: (39 + (index - 1) * 11) * c.u
            y: 32 * c.u
            rotation: (index - 1) * 28
            transformOrigin: Item.Bottom
        }
    }
    // hedgehog: a crown of spikes
    Shape {
        visible: c.kind === "hedgehog"
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: c.furDark
            strokeColor: c.furDark
            strokeWidth: 3 * c.u
            joinStyle: ShapePath.RoundJoin
            PathSvg {
                path: {
                    const u = c.u
                    let d = ""
                    const n = 9
                    for (let k = 0; k <= n; ++k) {
                        const a = Math.PI * (1 + k / n)
                        const tipR = 64, baseR = 44
                        const cx = 50, cy = 98
                        const tx = cx + Math.cos(a) * 49, ty = cy + Math.sin(a) * tipR * 1.02
                        const a0 = a - Math.PI / n / 2, a1 = a + Math.PI / n / 2
                        const bx0 = cx + Math.cos(a0) * baseR * 0.8, by0 = cy + Math.sin(a0) * baseR
                        const bx1 = cx + Math.cos(a1) * baseR * 0.8, by1 = cy + Math.sin(a1) * baseR
                        d += `M ${bx0 * u} ${by0 * u} L ${tx * u} ${ty * u} L ${bx1 * u} ${by1 * u} Z `
                    }
                    return d
                }
            }
        }
    }

    // ---- body
    Rectangle {
        id: body
        y: 50 * c.u
        width: 100 * c.u
        height: 120 * c.u
        radius: width / 2
        color: c.kind === "hedgehog" ? c.furDark : c.fur

        // belly / face patch
        Rectangle {
            visible: c.kind !== "frog"
            anchors.horizontalCenter: parent.horizontalCenter
            y: (c.kind === "hedgehog" ? 22 : 34) * c.u
            width: (c.kind === "hedgehog" ? 72 : 60) * c.u
            height: (c.kind === "hedgehog" ? 100 : 70) * c.u
            radius: width / 2
            color: c.kind === "hedgehog" ? c.furLight : Qt.lighter(c.fur, 1.15)
        }
    }

    // ---- face (coordinates in the 100 x 160 box)
    readonly property real eyeY: kind === "frog" ? 40 : kind === "hedgehog" ? 86 : 78
    readonly property real eyeL: kind === "frog" ? 20 : 27
    readonly property real eyeR: kind === "frog" ? 68 : 61

    // open eyes
    Repeater {
        model: !c.sleepy && !c.happy ? 2 : 0
        delegate: Rectangle {
            required property int index
            x: (index ? c.eyeR : c.eyeL) * c.u
            y: c.eyeY * c.u
            width: (c.mood === "woke" ? 14 : 12) * c.u
            height: (c.mood === "woke" ? 14 : 15) * c.u
            radius: width / 2
            color: c.eyeInk
            Rectangle {
                x: parent.width * 0.5; y: parent.height * 0.16
                width: parent.width * 0.36; height: width
                radius: width / 2
                color: c.shine
            }
        }
    }
    // closed eyes: sleepy (down) or happy (up)
    Shape {
        visible: c.sleepy || c.happy
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: c.eyeInk
            strokeWidth: 3.6 * c.u
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathSvg {
                path: {
                    const u = c.u, y = (c.eyeY + 8) * u, dy = (c.happy ? -6 : 5) * u
                    const l = (c.eyeL - 1) * u, r = (c.eyeR - 1) * u, w = 14 * u
                    return `M ${l} ${y} Q ${l + w / 2} ${y + dy * 2} ${l + w} ${y} `
                         + `M ${r} ${y} Q ${r + w / 2} ${y + dy * 2} ${r + w} ${y}`
                }
            }
        }
    }
    // cheeks
    Repeater {
        model: 2
        delegate: Rectangle {
            required property int index
            x: (index ? 72 : 13) * c.u
            y: (c.eyeY + 17) * c.u
            width: 14 * c.u; height: 8 * c.u
            radius: height / 2
            color: c.blush
            opacity: c.happy ? 0.6 : 0.35
        }
    }
    // nose / beak
    Rectangle {
        visible: c.kind === "bunny" || c.kind === "mouse" || c.kind === "hedgehog"
        x: (c.kind === "hedgehog" ? 43 : 44) * c.u
        y: (c.eyeY + 13) * c.u
        width: (c.kind === "hedgehog" ? 14 : 12) * c.u
        height: (c.kind === "hedgehog" ? 11 : 8) * c.u
        radius: height / 2
        color: c.kind === "hedgehog" ? c.eyeInk : Qt.tint(c.blush, Theme.alpha(Theme.accent(5), 0.5))
    }
    ShapeItem {
        visible: c.kind === "chick"
        kind: "diamond"
        color: Theme.accent(0)
        roundness: 6
        width: 18 * c.u; height: width
        x: 41 * c.u
        y: (c.eyeY + 11) * c.u
        transform: Scale { yScale: 0.75; origin.y: 9 * c.u }
    }
    // mouth
    Shape {
        visible: c.kind !== "chick"
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: c.eyeInk
            strokeWidth: 3.2 * c.u
            fillColor: c.happy ? Theme.alpha(c.eyeInk, 0.85) : "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg {
                path: {
                    const u = c.u
                    const frog = c.kind === "frog"
                    const y = (frog ? c.eyeY + 34 : c.eyeY + (c.kind === "hedgehog" ? 28 : 25)) * u
                    const half = (frog ? 22 : c.happy ? 9 : 7) * u
                    const dip = (c.happy ? 12 : c.mood === "woke" ? 0 : 6) * u
                    if (c.mood === "woke")
                        return `M ${50 * u - half * 0.6} ${y + 2 * u} Q ${50 * u} ${y - 3 * u} ${50 * u + half * 0.6} ${y + 2 * u}`
                    return `M ${50 * u - half} ${y} Q ${50 * u} ${y + dip * 2} ${50 * u + half} ${y}`
                         + (c.happy ? ` Z` : ``)
                }
            }
        }
    }
    // sleepy z's
    Text {
        visible: c.sleepy
        x: 70 * c.u
        y: 10 * c.u
        text: "z"
        font.family: Theme.font
        font.bold: true
        font.pixelSize: 26 * c.u
        color: Theme.ink
        opacity: 0.75
        SequentialAnimation on y {
            running: c.sleepy && c.visible
            loops: Animation.Infinite
            NumberAnimation { from: 24 * c.u; to: 4 * c.u; duration: 1400; easing.type: Easing.InOutSine }
            NumberAnimation { from: 4 * c.u; to: 24 * c.u; duration: 1400; easing.type: Easing.InOutSine }
        }
    }
    Text {
        visible: c.sleepy
        x: 86 * c.u
        y: -4 * c.u
        text: "z"
        font.family: Theme.font
        font.bold: true
        font.pixelSize: 18 * c.u
        color: Theme.ink
        opacity: 0.55
    }
}
