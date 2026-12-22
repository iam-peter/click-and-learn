// The path model for Garden Path, in plain JavaScript: QML `var` properties
// copy arrays on every read, far too slow for per-move hit tests.
// One instance per importing QML file (no .pragma library).

let t = null

// Catmull-Rom through control points (normalised 0..1), sampled densely.
function smooth(ctrl) {
    const out = []
    const P = [ctrl[0]].concat(ctrl, [ctrl[ctrl.length - 1]])
    for (let i = 1; i < P.length - 2; ++i) {
        const p0 = P[i - 1], p1 = P[i], p2 = P[i + 1], p3 = P[i + 2]
        for (let s = 0; s < 24; ++s) {
            const u = s / 24, u2 = u * u, u3 = u2 * u
            const f = (a, b, c, d) => 0.5 * (2 * b + (-a + c) * u + (2 * a - 5 * b + 4 * c - d) * u2 + (-a + 3 * b - 3 * c + d) * u3)
            out.push([f(p0[0], p1[0], p2[0], p3[0]), f(p0[1], p1[1], p2[1], p3[1])])
        }
    }
    out.push(ctrl[ctrl.length - 1])
    return out
}

// Control points for a path. "wave" crosses left to right with bends;
// "snake" runs back and forth in rows. w, h and road (pixels) keep
// neighbouring arms of the path well apart, so it never touches itself.
function generate(shape, count, rand, w, h, road) {
    const ctrl = []
    const inner = (v) => Math.max(1, v - road * 1.25)
    const W = inner(w), H = inner(h)
    if (shape === "snake") {
        const fit = Math.floor(0.8 * H / (road * 1.45)) + 1
        const rows = Math.max(2, Math.min(count, fit))
        for (let r = 0; r < rows; ++r) {
            const y = 0.1 + r * 0.8 / (rows - 1)
            const ltr = r % 2 === 0
            const xs = ltr ? [0.08, 0.3, 0.5, 0.7, 0.88] : [0.88, 0.7, 0.5, 0.3, 0.08]
            for (let k = 0; k < xs.length; ++k) {
                const wobble = (k === 0 || k === xs.length - 1) ? 0 : (rand() - 0.5) * 0.08 / rows
                ctrl.push([xs[k], y + wobble])
            }
            if (r < rows - 1) {
                // a round U-turn into the next row
                const yn = 0.1 + (r + 1) * 0.8 / (rows - 1)
                ctrl.push([ltr ? 0.95 : 0.05, (y + yn) / 2])
            }
        }
    } else {
        const fit = Math.floor(0.86 * W / (road * 1.45))
        const n = Math.max(2, Math.min(count, fit))
        // how far up and down it swings: less when bends are close together
        const amp = Math.min(0.38, (0.86 * W / n) * 0.95 / H)
        for (let i = 0; i <= n; ++i) {
            const x = 0.07 + 0.86 * i / n
            const base = i % 2 === 0 ? 0.5 - amp : 0.5 + amp   // alternate so it bends
            const y = (i === 0 || i === n) ? 0.5 + (rand() - 0.5) * amp : base + (rand() - 0.5) * amp * 0.3
            ctrl.push([x, y])
        }
    }
    return smooth(ctrl)
}

// Turn a normalised path into evenly spaced pixel points. Pip's progress
// survives a rebuild at a new size (kept as a fraction of the length).
function build(norm, w, h, half) {
    const fraction = t && t.norm === norm && total() > 0 ? t.len[t.idx] / total() : 0
    // keep the whole width of the path (and its lip) inside the board
    const inset = half * 1.25
    const raw = norm.map(p => [inset + p[0] * (w - 2 * inset), inset + p[1] * (h - 2 * inset)])
    const step = Math.max(3, half / 3)
    const pts = [raw[0]]
    const len = [0]
    let carry = 0
    for (let i = 1; i < raw.length; ++i) {
        let ax = raw[i - 1][0], ay = raw[i - 1][1]
        const bx = raw[i][0], by = raw[i][1]
        let seg = Math.hypot(bx - ax, by - ay)
        let pos = step - carry
        while (pos <= seg) {
            const k = pos / seg
            const p = [ax + (bx - ax) * k, ay + (by - ay) * k]
            len.push(len[len.length - 1] + Math.hypot(p[0] - pts[pts.length - 1][0], p[1] - pts[pts.length - 1][1]))
            pts.push(p)
            pos += step
        }
        carry = seg - (pos - step)
    }
    const last = raw[raw.length - 1]
    len.push(len[len.length - 1] + Math.hypot(last[0] - pts[pts.length - 1][0], last[1] - pts[pts.length - 1][1]))
    pts.push(last)
    t = { pts, len, half, idx: 0, norm }
    if (fraction > 0)
        t.idx = indexAt(fraction)
}

// Re-fit the current path to a new board size.
function resize(w, h, half) {
    if (t)
        build(t.norm, w, h, half)
}

function count() { return t ? t.pts.length : 0 }
function point(i) { return t ? t.pts[Math.max(0, Math.min(t.pts.length - 1, i))] : [0, 0] }
function points() { return t ? t.pts : [] }
function index() { return t ? t.idx : 0 }
function setIndex(i) { if (t) t.idx = i }
function lengthAt(i) { return t ? t.len[i] : 0 }
function total() { return t ? t.len[t.len.length - 1] : 0 }
// index of the point at a fraction of the path's length
function indexAt(fraction) {
    if (!t) return 0
    const target = total() * fraction
    let i = 0
    while (i < t.len.length - 1 && t.len[i] < target) ++i
    return i
}

function segDist(px, py, a, b) {
    const dx = b[0] - a[0], dy = b[1] - a[1]
    const l2 = dx * dx + dy * dy
    let k = l2 > 0 ? ((px - a[0]) * dx + (py - a[1]) * dy) / l2 : 0
    k = Math.max(0, Math.min(1, k))
    return Math.hypot(px - (a[0] + dx * k), py - (a[1] + dy * k))
}

// Is (x, y) on the path near point i? Used to start and resume.
function near(x, y, i, radius) {
    const p = point(i)
    return Math.hypot(x - p[0], y - p[1]) <= radius
}

// One pen sample while walking. Only the stretch just behind and a little
// ahead of Pip counts, so cutting across a bend is "off", not progress.
// Returns "ok", "off" or "done".
function step(x, y, tolerance) {
    const from = Math.max(0, t.idx - 3)
    const reach = t.len[t.idx] + t.half * 2.5
    let to = t.idx
    while (to < t.pts.length - 1 && t.len[to] < reach) ++to
    let best = Infinity, bestI = t.idx
    for (let i = from; i < to; ++i) {
        const d = segDist(x, y, t.pts[i], t.pts[i + 1])
        if (d < best) {
            best = d
            bestI = i + 1
        }
    }
    if (from === to)
        best = Math.hypot(x - t.pts[to][0], y - t.pts[to][1])
    if (best > t.half * tolerance)
        return "off"
    // progress only by the closer end of the nearest segment
    const a = t.pts[bestI - 1] || t.pts[bestI], b = t.pts[bestI]
    const i = Math.hypot(x - a[0], y - a[1]) < Math.hypot(x - b[0], y - b[1]) ? bestI - 1 : bestI
    if (i > t.idx)
        t.idx = i
    return t.idx >= t.pts.length - 1 ? "done" : "ok"
}
