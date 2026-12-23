import QtQuick
import QtQuick.Shapes
import ClickLearn

// Sparkle, a paper-cut unicorn seen from the side, facing right.
// The item is 3.6 x 3.2 units; the hooves touch its bottom edge.
Item {
    id: uni

    property real u: 40
    // gallop phase in radians: follows the distance run, so the legs match
    // the speed and stop when she stops
    property real phase: 0
    // jump progress 0..1, or -1 on the ground
    property real air: -1
    property bool hurt: false

    width: 3.6 * u
    height: 3.2 * u

    readonly property bool flying: air >= 0
    readonly property color coat: Theme.dark ? Theme.ink : Theme.surface
    readonly property color coatShade: Qt.darker(coat, Theme.dark ? 1.18 : 1.1)
    readonly property color edge: Qt.darker(coat, Theme.dark ? 1.5 : 1.28)
    readonly property color eye: Theme.on(coat)
    readonly property color hoof: Theme.accent(4)
    readonly property color horn: Theme.accent(1)
    readonly property var maneColors: [Theme.accent(5), Theme.accent(4), Theme.accent(3), Theme.accent(1), Theme.accent(5)]
    readonly property real bob: flying ? 0 : Math.abs(Math.sin(phase)) * 0.1 * u

    function legAngle(offset, tucked) {
        if (flying)
            return tucked
        return 34 * Math.sin(phase + offset)
    }

    component Leg: Item {
        id: leg
        property real hipX
        property real offset
        property real tucked     // angle while jumping
        property bool far
        x: hipX * uni.u - width / 2
        y: 1.95 * uni.u
        width: 0.34 * uni.u
        height: 1.25 * uni.u
        transformOrigin: Item.Top
        rotation: uni.legAngle(offset, tucked)
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: leg.far ? uni.coatShade : uni.coat
            border.color: uni.edge
            border.width: Math.max(1, 0.05 * uni.u)
        }
        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: 0.26 * uni.u
            radius: width / 2.4
            color: leg.far ? Qt.darker(uni.hoof, 1.15) : uni.hoof
        }
    }

    component Puff: Rectangle {
        property real cx
        property real cy
        property real r
        x: (cx - r) * uni.u
        y: (cy - r) * uni.u
        width: 2 * r * uni.u
        height: width
        radius: width / 2
        border.color: Theme.lip(color)
        border.width: Math.max(1, 0.04 * uni.u)
    }

    // soft shadow on the ground, smaller while she is up in the air
    Rectangle {
        readonly property real lift: uni.flying ? 4 * uni.air * (1 - uni.air) : 0
        width: (2.2 - lift * 0.9) * uni.u
        height: 0.3 * uni.u
        radius: height / 2
        x: 1.65 * uni.u - width / 2
        y: uni.height - height * 0.5
        color: Theme.alpha(Theme.dark ? Theme.bg : Theme.ink, Theme.dark ? 0.4 : 0.12)
    }
    // how high she is off the ground, in pixels (the shadow stays down)
    property real liftPx: 0

    Item {
        id: figure
        // a unit of room on every side, so the faded copy keeps the horn
        // and tail
        x: -uni.u
        y: -uni.u - uni.bob - uni.liftPx
        width: uni.width + 2 * uni.u
        height: uni.height + 2 * uni.u
        transformOrigin: Item.Center
        rotation: uni.flying ? -14 * (1 - 2 * uni.air) : 0
        opacity: uni.hurt ? 0.5 : 1
        // fade as one sheet, so overlapping parts don't show through
        layer.enabled: uni.hurt
        layer.smooth: true

        Item {
            x: uni.u
            y: uni.u
            width: uni.width
            height: uni.height

            // far legs, behind the body
            Leg { hipX: 0.95; offset: Math.PI + 0.7; tucked: 62; far: true }
            Leg { hipX: 2.3; offset: 0.7; tucked: -70; far: true }

            // tail
            Item {
                x: 0.62 * uni.u
                y: 1.35 * uni.u
                rotation: uni.flying ? -25 : 8 * Math.sin(uni.phase * 0.5)
                Puff { cx: 0; cy: 0; r: 0.3; color: uni.maneColors[1] }
                Puff { cx: -0.28; cy: 0.26; r: 0.28; color: uni.maneColors[0] }
                Puff { cx: -0.42; cy: 0.6; r: 0.25; color: uni.maneColors[2] }
                Puff { cx: -0.4; cy: 0.9; r: 0.2; color: uni.maneColors[3] }
            }

            // body
            Rectangle {
                x: 0.6 * uni.u
                y: 1.12 * uni.u
                width: 2.05 * uni.u
                height: 1.12 * uni.u
                radius: height / 2
                color: uni.coat
                border.color: uni.edge
                border.width: Math.max(1, 0.05 * uni.u)
            }

            // neck
            Rectangle {
                x: 2.05 * uni.u
                y: 0.55 * uni.u
                width: 0.72 * uni.u
                height: 1.3 * uni.u
                radius: width / 2.2
                color: uni.coat
                border.color: uni.edge
                border.width: Math.max(1, 0.05 * uni.u)
                transformOrigin: Item.Bottom
                rotation: 22
            }
            // hide the seam where the neck meets the body
            Rectangle {
                x: 1.95 * uni.u
                y: 1.2 * uni.u
                width: 0.8 * uni.u
                height: 0.7 * uni.u
                radius: width / 2
                color: uni.coat
            }

            // near legs, in front of the body
            Leg { hipX: 0.8; offset: Math.PI; tucked: 35; far: false }
            Leg { hipX: 2.15; offset: 0; tucked: -40; far: false }

            // head, with ear, horn, eye and snout
            Item {
                id: head
                x: 2.32 * uni.u
                y: 0.28 * uni.u
                width: 1.05 * uni.u
                height: 0.74 * uni.u
                rotation: 14

                Rectangle {   // ear
                    x: 0.08 * uni.u
                    y: -0.3 * uni.u
                    width: 0.3 * uni.u
                    height: 0.5 * uni.u
                    radius: width / 2
                    rotation: -18
                    color: uni.coat
                    border.color: uni.edge
                    border.width: Math.max(1, 0.05 * uni.u)
                }
                Shape {       // horn
                    x: 0.34 * uni.u
                    y: -0.86 * uni.u
                    width: 0.4 * uni.u
                    height: 0.92 * uni.u
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        fillColor: uni.horn
                        strokeColor: Theme.lip(uni.horn)
                        strokeWidth: Math.max(1, 0.04 * uni.u)
                        joinStyle: ShapePath.RoundJoin
                        startX: 0; startY: 0.92 * uni.u
                        PathLine { x: 0.16 * uni.u; y: 0 }
                        PathLine { x: 0.4 * uni.u; y: 0.9 * uni.u }
                        PathLine { x: 0; y: 0.92 * uni.u }
                    }
                    ShapePath {
                        fillColor: "transparent"
                        strokeColor: Theme.lip(uni.horn)
                        strokeWidth: Math.max(1, 0.05 * uni.u)
                        capStyle: ShapePath.RoundCap
                        startX: 0.06 * uni.u; startY: 0.66 * uni.u
                        PathLine { x: 0.31 * uni.u; y: 0.56 * uni.u }
                        PathMove { x: 0.1 * uni.u; y: 0.42 * uni.u }
                        PathLine { x: 0.26 * uni.u; y: 0.34 * uni.u }
                    }
                }
                Rectangle {   // skull
                    anchors.fill: parent
                    radius: height / 2
                    color: uni.coat
                    border.color: uni.edge
                    border.width: Math.max(1, 0.05 * uni.u)
                }
                Rectangle {   // snout
                    x: 0.5 * uni.u
                    y: 0.2 * uni.u
                    width: 0.72 * uni.u
                    height: 0.56 * uni.u
                    radius: height / 2
                    color: uni.coat
                    border.color: uni.edge
                    border.width: Math.max(1, 0.05 * uni.u)
                }
                Rectangle {   // cover the snout's edge on the skull side
                    x: 0.42 * uni.u
                    y: 0.24 * uni.u
                    width: 0.4 * uni.u
                    height: 0.44 * uni.u
                    radius: height / 2
                    color: uni.coat
                }
                Rectangle {   // nostril
                    x: 1.0 * uni.u
                    y: 0.4 * uni.u
                    width: 0.08 * uni.u
                    height: 0.1 * uni.u
                    radius: width / 2
                    color: uni.edge
                }
                Rectangle {   // blush
                    x: 0.52 * uni.u
                    y: 0.42 * uni.u
                    width: 0.26 * uni.u
                    height: 0.16 * uni.u
                    radius: height / 2
                    color: Theme.alpha(Theme.accent(5), 0.55)
                }
                Rectangle {   // eye
                    x: 0.42 * uni.u
                    y: 0.16 * uni.u
                    width: 0.17 * uni.u
                    height: uni.hurt ? 0.05 * uni.u : 0.2 * uni.u
                    radius: width / 2
                    color: uni.eye
                    Rectangle {
                        visible: !uni.hurt
                        x: parent.width * 0.5
                        y: parent.height * 0.15
                        width: parent.width * 0.36
                        height: width
                        radius: width / 2
                        color: uni.coat
                    }
                }
            }

            // rainbow mane down the back of the neck, and a forelock
            Puff { cx: 2.07; cy: 1.5; r: 0.22; color: uni.maneColors[4] }
            Puff { cx: 2.15; cy: 1.24; r: 0.25; color: uni.maneColors[3] }
            Puff { cx: 2.25; cy: 0.96; r: 0.27; color: uni.maneColors[2] }
            Puff { cx: 2.36; cy: 0.66; r: 0.28; color: uni.maneColors[1] }
            Puff { cx: 2.5; cy: 0.38; r: 0.27; color: uni.maneColors[0] }
            Puff { cx: 2.74; cy: 0.24; r: 0.17; color: uni.maneColors[1] }
    }
    }
}
