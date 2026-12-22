// Coverage grid for tracing, kept in plain JavaScript: QML `var` properties
// copy arrays on every read, which is far too slow for per-move updates.
// One instance per importing QML file (no .pragma library).

let g = null

function init(target, allowed, gridW, gridH, cell, trackWidth) {
    let count = 0
    for (let i = 0; i < target.length; ++i)
        if (target[i]) count++
    g = { target, allowed, gridW, gridH, cell, trackWidth,
          marked: new Uint8Array(target.length), inked: new Uint8Array(target.length),
          targetCount: count, markedCount: 0, outsideCount: 0 }
}

function clear() {
    if (!g) return
    g.marked.fill(0)
    g.inked.fill(0)
    g.markedCount = 0
    g.outsideCount = 0
}

function brush(x, y) {
    const r = g.trackWidth / 2, cell = g.cell
    const c0 = Math.max(0, Math.floor((x - r) / cell)), c1 = Math.min(g.gridW - 1, Math.floor((x + r) / cell))
    const r0 = Math.max(0, Math.floor((y - r) / cell)), r1 = Math.min(g.gridH - 1, Math.floor((y + r) / cell))
    for (let gy = r0; gy <= r1; ++gy) {
        for (let gx = c0; gx <= c1; ++gx) {
            const cx = (gx + 0.5) * cell - x, cy = (gy + 0.5) * cell - y
            if (cx * cx + cy * cy > r * r)
                continue
            const i = gy * g.gridW + gx
            if (g.target[i] && !g.marked[i]) {
                g.marked[i] = 1
                g.markedCount++
            }
        }
    }
    // the pen tip decides whether ink is off the track
    const pc = Math.floor(x / cell), pr = Math.floor(y / cell)
    if (pc >= 0 && pc < g.gridW && pr >= 0 && pr < g.gridH) {
        const i = pr * g.gridW + pc
        if (!g.inked[i]) {
            g.inked[i] = 1
            if (!g.allowed[i])
                g.outsideCount++
        }
    }
}

// Trace a segment; returns { covered: 0..1, outside: cells of ink off track }.
function stroke(x0, y0, x1, y1) {
    if (!g || g.targetCount === 0)
        return { covered: 0, outside: 0 }
    const steps = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0) / (g.cell * 0.5)))
    for (let s = 1; s <= steps; ++s)
        brush(x0 + (x1 - x0) * s / steps, y0 + (y1 - y0) * s / steps)
    return { covered: g.markedCount / g.targetCount, outside: g.outsideCount }
}

function targetCount() { return g ? g.targetCount : 0 }
function trackWidth() { return g ? g.trackWidth : 20 }
// centres of all letter cells, for scripted tests
function targetPoints() {
    const pts = []
    if (!g) return pts
    for (let i = 0; i < g.target.length; ++i)
        if (g.target[i])
            pts.push([(i % g.gridW + 0.5) * g.cell, (Math.floor(i / g.gridW) + 0.5) * g.cell])
    return pts
}
function size() { return g ? [g.gridW * g.cell, g.gridH * g.cell] : [0, 0] }
