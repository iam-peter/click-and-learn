import QtQuick
import ClickLearn

// A row (or grid) of big answer tiles.
//
//   ChoiceGrid {
//       options: [3, 5, 7]
//       onChosen: (value, tile) => value === answer ? roundWon(tile) : miss(tile)
//   }
//
// Forward key presses with `typed(event.text)` and the grid picks the option
// whose label was typed, so every choice activity gets keyboard play.
Item {
    id: grid

    property var options: []
    // Label shown on a tile; override for custom formatting.
    property var label: function(v) { return String(v) }
    property int columns: Math.min(options.length, 5)
    // Gap between tiles, as a fraction of the tile size.
    property real gap: 0.22
    property real maxTileSize: Infinity
    property real tileSize: Math.min(maxTileSize,
                                     width / Math.max(1, columns + gap * (columns - 1)),
                                     height / Math.max(1, rows + gap * (rows - 1)))
    readonly property real spacing: tileSize * gap
    readonly property int rows: Math.ceil(options.length / Math.max(1, columns))
    property var colorFor: function(v, i) { return Theme.surface }
    // "print" or "script" (see Theme.fontNamed)
    property string fontName: "print"
    // Optional picture for a tile instead of text. Its root gets `value`
    // (the option) and `tile` set, and fills the tile with a margin.
    property Component face: null
    property string _buffer: ""

    signal chosen(var value, Item tile)

    function tileAt(i) { return rep.itemAt(i) }
    function tileFor(value) {
        const i = options.indexOf(value)
        return i < 0 ? null : rep.itemAt(i)
    }

    function typed(text) {
        if (!text || !enabled)
            return false
        const t = text.toLowerCase()
        const match = b => options.filter(o => label(o).toLowerCase().startsWith(b))
        let buf = _buffer + t
        let hits = match(buf)
        if (hits.length === 0) {
            buf = t
            hits = match(buf)
        }
        if (hits.length === 0) {
            _buffer = ""
            return false
        }
        const exact = hits.filter(o => label(o).toLowerCase() === buf)
        if (exact.length === 1 && hits.length === 1) {
            _buffer = ""
            chosen(exact[0], tileFor(exact[0]))
        } else {
            _buffer = buf
            resetBuffer.restart()
        }
        return true
    }

    Timer { id: resetBuffer; interval: 1400; onTriggered: grid._buffer = "" }

    Grid {
        anchors.centerIn: parent
        columns: grid.columns
        spacing: grid.spacing

        Repeater {
            id: rep
            model: grid.options
            delegate: ChunkyButton {
                id: tile
                required property var modelData
                required property int index
                width: grid.tileSize
                height: grid.tileSize
                text: grid.face ? "" : grid.label(modelData)
                fontSize: grid.tileSize * (text.length > 2 ? 0.32 : 0.48) * Theme.fontScale(grid.fontName)
                fontFamily: Theme.fontNamed(grid.fontName)
                color: grid.colorFor(modelData, index)
                clickSound: false
                scale: 0
                Component.onCompleted: popIn.start()
                NumberAnimation on scale {
                    id: popIn
                    running: false
                    from: 0; to: 1
                    duration: 380
                    easing.type: Easing.OutBack
                }
                onClicked: grid.chosen(modelData, tile)

                Loader {
                    anchors.fill: parent
                    anchors.margins: tile.width * 0.16
                    active: grid.face !== null
                    sourceComponent: grid.face
                    onLoaded: {
                        if ("value" in item) item.value = tile.modelData
                        if ("tile" in item) item.tile = tile
                    }
                }
            }
        }
    }
}
