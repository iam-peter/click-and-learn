pragma Singleton
import QtQuick
import ClickLearn

// All visual decisions live here. Activities never hard-code colours or
// fonts; they ask the theme, so a new look is a new palette entry.
QtObject {
    id: theme

    readonly property var palettes: ({
        meadow: {
            dark: false,
            bg: "#FFF4E4", bgDeep: "#FBE4C6", surface: "#FFFFFF", surfaceAlt: "#FFF9F0",
            ink: "#2A2B47", inkSoft: "#7D7F96", line: "#EED9BC",
            accents: ["#FF6B5B", "#FFB830", "#34B67A", "#3D9BE9", "#9B6BF2", "#FF7EB3"],
            good: "#34B67A", bad: "#FF6B5B", leaf: "#34B67A"
        },
        dusk: {
            dark: true,
            bg: "#1C1F3B", bgDeep: "#252A50", surface: "#2F3563", surfaceAlt: "#383F72",
            ink: "#F6F1E7", inkSoft: "#A7AACB", line: "#3B4277",
            accents: ["#FF7D6E", "#FFC34D", "#43CC8C", "#5AAEF5", "#AE86FF", "#FF92C2"],
            good: "#43CC8C", bad: "#FF7D6E", leaf: "#43CC8C"
        }
    })
    readonly property var names: Object.keys(palettes)

    property string name: Prefs.theme in palettes ? Prefs.theme : "meadow"
    readonly property var p: palettes[name]

    readonly property bool dark: p.dark
    readonly property color bg: p.bg
    readonly property color bgDeep: p.bgDeep
    readonly property color surface: p.surface
    readonly property color surfaceAlt: p.surfaceAlt
    readonly property color ink: p.ink
    readonly property color inkSoft: p.inkSoft
    readonly property color line: p.line
    readonly property color good: p.good
    readonly property color bad: p.bad
    readonly property color leaf: p.leaf
    readonly property var accents: p.accents

    // Typeface: Andika (SIL, OFL), designed for children learning to read:
    // single-storey a and g, clearly distinct I, l and 1. Bundled in fonts/.
    readonly property FontLoader _regular: FontLoader { source: "../fonts/Andika-Regular.ttf" }
    readonly property FontLoader _bold: FontLoader { source: "../fonts/Andika-Bold.ttf" }
    readonly property string font: _regular.status === FontLoader.Ready ? _regular.name : "Ubuntu"
    // School cursive: Playwrite DE SAS (TypeTogether, OFL), the German
    // Schulausgangsschrift. Swap the file for another Playwrite DE variant
    // (VA, LA, Grund) to match what a school teaches.
    readonly property FontLoader _script: FontLoader { source: "../fonts/PlaywriteDESAS.ttf" }
    readonly property string script: _script.status === FontLoader.Ready ? _script.name : font
    // "print" -> font, "script" -> script, so level data can pick a font.
    function fontNamed(name) { return name === "script" ? script : font }
    // Cursive runs wide and tall: scale it down to sit like print.
    function fontScale(name) { return name === "script" ? 0.72 : 1.0 }

    // Window-relative scale, written by the app window; 1.0 at 1280x800.
    property real scale: 1.0
    function px(v) { return Math.round(v * scale) }

    function accent(i) {
        const n = accents.length
        return accents[((i % n) + n) % n]
    }
    // `c` (colour or string) with alpha `a`.
    function alpha(c, a) {
        const k = Qt.color(c)
        return Qt.rgba(k.r, k.g, k.b, a)
    }
    // The darker "lip" under chunky elements.
    function lip(c) { return Qt.darker(c, dark ? 1.45 : 1.25) }
    // Readable text on top of a colour.
    function on(c) {
        const k = Qt.color(c)
        return (0.299 * k.r + 0.587 * k.g + 0.114 * k.b) > 0.62 ? "#2A2B47" : "#FFFFFF"
    }

    readonly property int fast: 120
    readonly property int medium: 260
    readonly property int slow: 600
}
