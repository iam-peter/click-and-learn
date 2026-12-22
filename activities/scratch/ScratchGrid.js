// Coverage bookkeeping for Scratch Card, in plain JavaScript: QML `var`
// arrays are copied on every read, far too slow for per-move updates.
// One instance per importing QML file (no .pragma library).

let fields = []      // [{ cells: Uint8Array, cols, rows, w, h, done }]

// One coverage grid per scratch field, cells about `cell` pixels square.
function init(sizes, cell) {
    fields = sizes.map(s => {
        const cols = Math.max(4, Math.round(s.w / cell))
        const rows = Math.max(3, Math.round(s.h / cell))
        return { cells: new Uint8Array(cols * rows), cols, rows, w: s.w, h: s.h, cleared: 0 }
    })
}

function count() { return fields.length }

// Scratch along a segment (field-local pixels) with radius r. Returns how
// many new cells came clear.
function stroke(f, x0, y0, x1, y1, r) {
    const g = fields[f]
    if (!g)
        return 0
    const cw = g.w / g.cols, ch = g.h / g.rows
    const minX = Math.max(0, Math.floor((Math.min(x0, x1) - r) / cw))
    const maxX = Math.min(g.cols - 1, Math.floor((Math.max(x0, x1) + r) / cw))
    const minY = Math.max(0, Math.floor((Math.min(y0, y1) - r) / ch))
    const maxY = Math.min(g.rows - 1, Math.floor((Math.max(y0, y1) + r) / ch))
    const dx = x1 - x0, dy = y1 - y0, l2 = dx * dx + dy * dy
    let fresh = 0
    for (let cy = minY; cy <= maxY; ++cy) {
        for (let cx = minX; cx <= maxX; ++cx) {
            const i = cy * g.cols + cx
            if (g.cells[i])
                continue
            // a cell counts once its centre is under the brush
            const px = (cx + 0.5) * cw, py = (cy + 0.5) * ch
            let k = l2 > 0 ? ((px - x0) * dx + (py - y0) * dy) / l2 : 0
            k = Math.max(0, Math.min(1, k))
            const ex = x0 + dx * k - px, ey = y0 + dy * k - py
            if (ex * ex + ey * ey <= r * r) {
                g.cells[i] = 1
                fresh++
            }
        }
    }
    g.cleared += fresh
    return fresh
}

// Fraction of field f scratched clear, 0..1.
function coverage(f) {
    const g = fields[f]
    return g ? g.cleared / (g.cols * g.rows) : 0
}

// Mark a whole field clear (when it is revealed by the game).
function clearAll(f) {
    const g = fields[f]
    if (!g)
        return
    g.cells.fill(1)
    g.cleared = g.cols * g.rows
}
