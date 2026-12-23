import QtQuick
import QtQuick.Shapes
import ClickLearn

// One piece of clothing, paper-cut style: a flat silhouette with a darker
// copy underneath and lighter details (cuffs, collar, stripes, dots).
// All paths live in a 100 x 100 box and are scaled to fit.
Item {
    id: g

    // sock, shirt, hat, pants, mitten
    property string kind: "sock"
    property color color: Theme.accent(0)
    // "", "stripes" or "dots"
    property string pattern: ""
    // Darker copy offset below, in pixels.
    property real depth: 0
    // Draw details (cuffs, patterns). Off for flat rule silhouettes.
    property bool details: true

    implicitWidth: Theme.px(80)
    implicitHeight: Theme.px(80)

    readonly property real side: Math.min(width, height)

    function bodyPath(k) {
        switch (k) {
        case "sock":
            return "M34 8 H64 V54 L84 66 Q97 74 91 86 Q85 97 70 90 L44 78 Q34 72 34 61 Z"
        case "shirt":
            return "M36 12 L18 20 L5 40 L20 51 L28 45 V90 H72 V45 L80 51 L95 40 L82 20 L64 12 Q50 24 36 12 Z"
        case "hat":
            return "M18 70 Q18 28 50 28 Q82 28 82 70 Z M14 64 H86 V84 H14 Z "
                 + "M39 19 A11 11 0 1 0 61 19 A11 11 0 1 0 39 19 Z"
        case "pants":
            return "M22 10 H78 L85 92 H58 L50 42 L42 92 H15 Z"
        case "mitten":
            return "M28 88 V44 Q28 12 53 12 Q76 12 76 42 V88 Z "
                 + "M74 58 Q86 44 93 51 Q99 58 88 70 L74 82 Z M25 74 H79 V93 H25 Z"
        }
        return ""
    }

    function trimPath(k) {
        switch (k) {
        case "sock":   return "M34 8 H64 V19 H34 Z M80 72 Q91 76 89 86 Q86 92 79 91 Q84 82 80 72 Z"
        case "shirt":  return "M38 13 Q50 23 62 13 Q50 29 38 13 Z M8 39 L19 47 L22 43 L11 36 Z M92 39 L81 47 L78 43 L89 36 Z"
        case "hat":    return "M14 64 H86 V84 H14 Z"
        case "pants":  return "M22 10 H78 V19 H22 Z"
        case "mitten": return "M25 74 H79 V93 H25 Z"
        }
        return ""
    }

    function dot(x, y, r) {
        return "M" + (x - r) + " " + y + " A" + r + " " + r + " 0 1 0 " + (x + r) + " " + y
             + " A" + r + " " + r + " 0 1 0 " + (x - r) + " " + y + " Z "
    }

    function patternPath(k, p) {
        if (p === "stripes") {
            switch (k) {
            case "sock":   return "M34 29 H64 V36 H34 Z M34 44 H64 V51 H34 Z M50 64 L61 70 L57 77 L44 70 Z"
            case "shirt":  return "M28 54 H72 V61 H28 Z M28 70 H72 V77 H28 Z"
            case "hat":    return "M22 46 H78 V53 H22 Z"
            case "pants":  return "M24 30 H76 V36 H24 Z"
            case "mitten": return "M30 40 H74 V47 H30 Z M30 56 H74 V63 H30 Z"
            }
        } else if (p === "dots") {
            switch (k) {
            case "sock":   return dot(44, 31, 4) + dot(55, 43, 4) + dot(44, 56, 4) + dot(60, 72, 4) + dot(75, 80, 4)
            case "shirt":  return dot(40, 52, 4.5) + dot(60, 52, 4.5) + dot(50, 66, 4.5) + dot(38, 80, 4.5) + dot(62, 80, 4.5)
            case "hat":    return dot(36, 48, 4) + dot(52, 40, 4) + dot(66, 52, 4)
            case "pants":  return dot(36, 32, 4) + dot(62, 32, 4) + dot(30, 62, 4) + dot(70, 62, 4)
            case "mitten": return dot(42, 34, 4) + dot(60, 44, 4) + dot(44, 58, 4)
            }
        }
        return ""
    }

    component Layer: Shape {
        id: layer
        property color tint
        property string path
        property real stroke: 7
        width: 100
        height: 100
        transformOrigin: Item.TopLeft
        scale: g.side / 100
        x: (g.width - g.side) / 2
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: tint
            fillRule: ShapePath.WindingFill
            strokeColor: stroke > 0 ? tint : "transparent"
            strokeWidth: stroke
            joinStyle: ShapePath.RoundJoin
            capStyle: ShapePath.RoundCap
            PathSvg { path: layer.path }
        }
    }

    readonly property real y0: (height - side) / 2

    Layer {
        visible: g.depth > 0
        tint: Theme.lip(g.color)
        path: g.bodyPath(g.kind)
        y: g.y0 + g.depth
    }
    Layer {
        tint: g.color
        path: g.bodyPath(g.kind)
        y: g.y0
    }
    Layer {
        visible: g.details
        tint: Theme.alpha("#FFFFFF", 0.42)
        stroke: 0
        path: g.trimPath(g.kind)
        y: g.y0
    }
    Layer {
        visible: g.details && g.pattern !== ""
        tint: Theme.alpha("#FFFFFF", 0.62)
        stroke: 0
        path: g.patternPath(g.kind, g.pattern)
        y: g.y0
    }
}
