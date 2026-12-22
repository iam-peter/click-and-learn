pragma Singleton
import QtQuick

// Shared learning content and vector shape data.
QtObject {
    readonly property string upper: "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
    readonly property string lower: "abcdefghijklmnopqrstuvwxyz"
    readonly property var shapes: ["circle", "square", "triangle", "star", "heart", "diamond", "hexagon", "drop"]
    // Named paint colours: content, so they stay the same in every theme.
    readonly property var colors: ({
        red: "#E8483B", orange: "#FF9A2E", yellow: "#FFD23F", green: "#3BB273",
        blue: "#3A86E8", purple: "#8E5CE6", pink: "#FF8FC0", brown: "#9A6A43",
        black: "#2A2B47", white: "#FFFFFF", grey: "#A3A8B4"
    })
    readonly property var colorNames: Object.keys(colors)
    readonly property var keyboardRows: ["qwertyuiop", "asdfghjkl", "zxcvbnm"]

    // "A-E" -> ["A","B","C","D","E"], "fjdk" -> ["f","j","d","k"], "0-9" ...
    function chars(spec) {
        const out = []
        for (let i = 0; i < spec.length; ++i) {
            if (spec[i + 1] === "-" && i + 2 < spec.length) {
                const a = spec.charCodeAt(i), b = spec.charCodeAt(i + 2)
                for (let c = a; c <= b; ++c)
                    out.push(String.fromCharCode(c))
                i += 2
            } else {
                out.push(spec[i])
            }
        }
        return out
    }

    function _poly(n, cx, cy, outer, inner) {
        const pts = []
        const steps = inner > 0 ? n * 2 : n
        for (let i = 0; i < steps; ++i) {
            const r = (inner > 0 && i % 2) ? inner : outer
            const a = -Math.PI / 2 + i * 2 * Math.PI / steps
            pts.push((cx + r * Math.cos(a)).toFixed(2) + " " + (cy + r * Math.sin(a)).toFixed(2))
        }
        return "M" + pts.join(" L") + " Z"
    }

    // SVG path data in a 100x100 box, kept inside 6..94 so a rounding
    // stroke still fits.
    function shapePath(kind) {
        switch (kind) {
        case "circle":   return "M50 7 A43 43 0 1 1 49.99 7 Z"
        case "square":   return "M22 9 H78 Q91 9 91 22 V78 Q91 91 78 91 H22 Q9 91 9 78 V22 Q9 9 22 9 Z"
        case "triangle": return "M50 11 L91 87 H9 Z"
        case "star":     return _poly(5, 50, 54, 45, 20)
        case "heart":    return "M50 89 C22 68 7 52 7 33 C7 17 19 9 31 9 C40 9 46 14 50 22 C54 14 60 9 69 9 C81 9 93 17 93 33 C93 52 78 68 50 89 Z"
        case "diamond":  return "M50 7 L88 50 L50 93 L12 50 Z"
        case "hexagon":  return _poly(6, 50, 50, 44, 0)
        case "drop":     return "M50 7 C50 7 83 44 83 63 A33 33 0 0 1 17 63 C17 44 50 7 50 7 Z"
        case "pentagon": return _poly(5, 50, 53, 44, 0)
        }
        return ""
    }
}
