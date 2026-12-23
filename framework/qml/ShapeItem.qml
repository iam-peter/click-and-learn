import QtQuick
import QtQuick.Shapes
import ClickLearn

// A flat vector shape (see Content.shapes) with optional chunky depth.
Item {
    id: s

    property string kind: "circle"
    property color color: Theme.accent(0)
    // Draw only an outline: for targets and slots.
    property bool outlined: false
    // Darker copy offset below, in pixels.
    property real depth: 0
    // Corner rounding, in 1/100 of the size.
    property real roundness: 7

    implicitWidth: Theme.px(80)
    implicitHeight: Theme.px(80)

    readonly property real side: Math.min(width, height)

    component Body: Shape {
        property color tint
        property bool hollow: false
        property string kind
        property real roundness
        width: 100
        height: 100
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: hollow ? "transparent" : tint
            strokeColor: tint
            strokeWidth: hollow ? 5 : roundness
            joinStyle: ShapePath.RoundJoin
            capStyle: ShapePath.RoundCap
            PathSvg { path: Content.shapePath(kind) }
        }
    }

    Body {
        visible: s.depth > 0 && !s.outlined
        kind: s.kind
        roundness: s.roundness
        tint: Theme.lip(s.color)
        scale: s.side / 100
        x: (s.width - s.side) / 2
        y: (s.height - s.side) / 2 + s.depth
    }
    Body {
        kind: s.kind
        roundness: s.roundness
        tint: s.color
        hollow: s.outlined
        scale: s.side / 100
        x: (s.width - s.side) / 2
        y: (s.height - s.side) / 2
    }
}
