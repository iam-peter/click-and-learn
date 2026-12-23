import QtQuick
import QtQuick.Shapes
import ClickLearn

// A paper-cut animal on a 100x120 grid: bunny, squirrel, bird or hedgehog.
// mood: "hungry" (mouth open), "happy" (smile), "sad" (little frown).
Item {
    id: animal

    property string kind: "bunny"
    property string mood: "hungry"

    readonly property real u: width / 100
    implicitHeight: width * 1.2

    // Eyes stay dark on both themes, like Pip's.
    readonly property color eyeColor: Theme.palettes.meadow.ink
    readonly property color fur: kind === "bunny" ? Qt.lighter(Theme.accent(5), 1.08)
                               : kind === "squirrel" ? Qt.tint(Theme.accent(1), Theme.alpha(Theme.accent(0), 0.6))
                               : kind === "bird" ? Theme.accent(3)
                               : Qt.lighter(Theme.accent(1), 1.12)
    readonly property color furLight: Qt.lighter(fur, 1.22)
    readonly property color spikes: Qt.darker(Theme.accent(1), 2.0)

    // the paw that holds the sign's stick, in the animal's own coordinates
    readonly property point paw: Qt.point(84 * u, 88 * u)

    function cheer() { cheerAnim.restart() }
    function shakeHead() { headShake.restart() }

    component Blob: Rectangle {
        property real bx; property real by; property real bw; property real bh
        x: bx * animal.u; y: by * animal.u
        width: bw * animal.u; height: bh * animal.u
        radius: Math.min(width, height) / 2
        border.color: Theme.lip(color)
        border.width: 2.5 * animal.u
    }

    Item {
        id: figure
        width: parent.width
        height: parent.height
        transformOrigin: Item.Bottom

        // ---- behind the body
        // squirrel tail
        Shape {
            visible: animal.kind === "squirrel"
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: animal.furLight
                strokeColor: Theme.lip(animal.fur)
                strokeWidth: 2.5 * animal.u
                scale: Qt.size(animal.u, animal.u)
                PathSvg { path: "M30 116 C-6 116 -16 80 -4 54 C6 30 30 26 30 46 C30 60 10 64 14 84 C16 98 26 104 34 104 Z" }
            }
        }
        // hedgehog spikes
        Shape {
            visible: animal.kind === "hedgehog"
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: animal.spikes
                strokeColor: Theme.lip(animal.spikes)
                strokeWidth: 2 * animal.u
                joinStyle: ShapePath.RoundJoin
                scale: Qt.size(animal.u, animal.u)
                PathSvg {
                    path: {
                        // a spiky oval around head and back
                        let d = ""
                        const n = 22
                        for (let i = 0; i <= n; ++i) {
                            const a = Math.PI * (0.95 + 1.1 * i / n)
                            const r = i % 2 ? 1.0 : 0.8
                            const px = 50 + Math.cos(a) * 50 * r
                            const py = 70 + Math.sin(a) * 62 * r
                            d += (i ? " L" : "M") + px.toFixed(1) + " " + py.toFixed(1)
                        }
                        return d + " L96 118 L4 118 Z"
                    }
                }
            }
        }
        // bunny ears
        Repeater {
            model: animal.kind === "bunny" ? 2 : 0
            delegate: Blob {
                required property int index
                bx: index ? 56 : 30; by: -6; bw: 15; bh: 46
                rotation: index ? 10 : -10
                color: animal.fur
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height * 0.14
                    width: parent.width * 0.48; height: parent.height * 0.62
                    radius: width / 2
                    color: Theme.alpha(Theme.accent(0), 0.35)
                }
            }
        }
        // squirrel ears
        Repeater {
            model: animal.kind === "squirrel" ? 2 : 0
            delegate: ShapeItem {
                required property int index
                kind: "triangle"
                color: animal.fur
                x: (index ? 58 : 20) * animal.u; y: 12 * animal.u
                width: 22 * animal.u; height: width
                rotation: index ? 18 : -18
                roundness: 14
            }
        }
        // bird tuft
        Repeater {
            model: animal.kind === "bird" ? 3 : 0
            delegate: Blob {
                required property int index
                bx: 41 + index * 6; by: 14 + (index === 1 ? -4 : 0); bw: 7; bh: 16
                rotation: (index - 1) * 22
                color: animal.fur
            }
        }

        // ---- body
        Blob {
            bx: 16; by: 68; bw: 68; bh: 52
            color: animal.kind === "hedgehog" ? animal.fur : animal.fur
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * 0.22
                width: parent.width * 0.56; height: parent.height * 0.7
                radius: width / 2
                color: animal.furLight
            }
        }
        // bird wings
        Repeater {
            model: animal.kind === "bird" ? 1 : 0
            delegate: Blob {
                bx: 8; by: 76; bw: 18; bh: 32
                rotation: 24
                color: Theme.lip(animal.fur)
            }
        }
        // paw holding the stick
        Blob {
            bx: 76; by: 80; bw: 16; bh: 16
            color: animal.kind === "hedgehog" ? Qt.darker(animal.fur, 1.1) : animal.fur
        }

        // ---- head
        Item {
            id: head
            width: parent.width
            height: parent.height
            transform: Rotation { id: tilt; origin.x: 50 * animal.u; origin.y: 80 * animal.u; angle: 0 }

            Blob {
                bx: 16; by: 22; bw: 68; bh: 60
                color: animal.fur
            }
            // hedgehog snout and squirrel cheeks share a lighter muzzle
            Blob {
                bx: 32; by: 52; bw: 36; bh: 26
                visible: animal.kind !== "bird"
                color: animal.furLight
                border.width: 0
            }
            Repeater {
                model: 2
                delegate: Item {
                    required property int index
                    x: (index ? 57 : 32) * animal.u
                    y: 38 * animal.u
                    width: 11 * animal.u; height: 13 * animal.u
                    Rectangle {
                        id: eye
                        anchors.fill: parent
                        radius: width / 2
                        color: animal.eyeColor
                        transform: Scale { id: lid; origin.y: eye.height / 2; yScale: animal.mood === "happy" ? 0.35 : 1 }
                        Rectangle {
                            visible: animal.mood !== "happy"
                            x: parent.width * 0.5; y: parent.height * 0.16
                            width: parent.width * 0.36; height: width; radius: width / 2
                            color: "white"
                        }
                    }
                }
            }
            // cheeks
            Repeater {
                model: 2
                delegate: Rectangle {
                    required property int index
                    x: (index ? 68 : 20) * animal.u
                    y: 56 * animal.u
                    width: 12 * animal.u; height: 7 * animal.u
                    radius: height / 2
                    color: Theme.accent(0)
                    opacity: 0.35
                }
            }
            // nose, or a beak for the bird
            Rectangle {
                visible: animal.kind !== "bird"
                x: (animal.kind === "hedgehog" ? 44 : 45.5) * animal.u
                y: 54 * animal.u
                width: (animal.kind === "hedgehog" ? 12 : 9) * animal.u
                height: (animal.kind === "hedgehog" ? 9 : 6.5) * animal.u
                radius: height / 2
                color: animal.kind === "bunny" ? Theme.accent(0) : animal.eyeColor
            }
            ShapeItem {
                visible: animal.kind === "bird"
                kind: "triangle"
                color: Theme.accent(1)
                rotation: 180
                x: 43 * animal.u; y: 53 * animal.u
                width: 14 * animal.u; height: 12 * animal.u
                roundness: 12
            }
            // mouth
            Shape {
                anchors.fill: parent
                visible: animal.mood !== "hungry"
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: animal.eyeColor
                    strokeWidth: 3 * animal.u
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    scale: Qt.size(animal.u, animal.u)
                    PathSvg {
                        path: animal.mood === "happy" ? "M41 66 Q50 76 59 66"
                                                      : "M43 73 Q50 67 57 73"
                    }
                }
            }
            Rectangle {
                visible: animal.mood === "hungry"
                x: 45 * animal.u; y: 65 * animal.u
                width: 10 * animal.u; height: 10 * animal.u
                radius: width / 2
                color: animal.eyeColor
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: parent.height * 0.1
                    width: parent.width * 0.6; height: parent.height * 0.35
                    radius: height / 2
                    color: Theme.accent(0)
                }
            }
        }

        SequentialAnimation on scale {
            running: animal.visible
            loops: Animation.Infinite
            NumberAnimation { to: 1.025; duration: 1000; easing.type: Easing.InOutSine }
            NumberAnimation { to: 1.0; duration: 1000; easing.type: Easing.InOutSine }
        }
    }

    SequentialAnimation {
        id: cheerAnim
        NumberAnimation { target: figure; property: "y"; to: -animal.height * 0.14; duration: 170; easing.type: Easing.OutQuad }
        NumberAnimation { target: figure; property: "y"; to: 0; duration: 420; easing.type: Easing.OutBounce }
    }
    SequentialAnimation {
        id: headShake
        NumberAnimation { target: tilt; property: "angle"; to: -9; duration: 110; easing.type: Easing.InOutSine }
        NumberAnimation { target: tilt; property: "angle"; to: 9; duration: 180; easing.type: Easing.InOutSine }
        NumberAnimation { target: tilt; property: "angle"; to: -6; duration: 160; easing.type: Easing.InOutSine }
        NumberAnimation { target: tilt; property: "angle"; to: 0; duration: 120; easing.type: Easing.InOutSine }
    }
}
