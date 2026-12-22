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
    const fraction = t && t.norm === norm && total() > 0 ? t.pos / total() : 0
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
    t = { pts, len, half, pos: 0, limit: Infinity, norm }
    t.pos = total() * fraction
}

// Re-fit the current path to a new board size.
function resize(w, h, half) {
    if (t)
        build(t.norm, w, h, half)
}

function count() { return t ? t.pts.length : 0 }
function points() { return t ? t.pts : [] }
function total() { return t ? t.len[t.len.length - 1] : 0 }

// Progress is a distance along the path (pixels), not a point index, so
// Pip glides instead of hopping from point to point.
function pos() { return t ? t.pos : 0 }
function setPos(s) { if (t) t.pos = Math.max(0, Math.min(total(), s)) }
// Obstacles cap how far Pip may get; Infinity when the way is clear.
function setLimit(s) { if (t) t.limit = s }

// index of the last point at or before distance s
function indexOf(s) {
    if (!t) return 0
    let lo = 0, hi = t.len.length - 1
    while (lo < hi) {
        const mid = (lo + hi + 1) >> 1
        if (t.len[mid] <= s) lo = mid
        else hi = mid - 1
    }
    return lo
}

// the point at distance s, between path points
function pointAt(s) {
    if (!t) return [0, 0]
    s = Math.max(0, Math.min(total(), s))
    const i = Math.min(indexOf(s), t.pts.length - 2)
    const seg = t.len[i + 1] - t.len[i]
    const k = seg > 0 ? (s - t.len[i]) / seg : 0
    const a = t.pts[i], b = t.pts[i + 1]
    return [a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k]
}

// direction of the path at distance s, in degrees
function angleAt(s) {
    if (!t) return 0
    const i = Math.min(indexOf(s), t.pts.length - 2)
    const a = t.pts[Math.max(0, i - 1)], b = t.pts[Math.min(t.pts.length - 1, i + 2)]
    return Math.atan2(b[1] - a[1], b[0] - a[0]) * 180 / Math.PI
}

// Is (x, y) within radius of Pip? Used to pick him up.
function near(x, y, radius) {
    const p = pointAt(t ? t.pos : 0)
    return Math.hypot(x - p[0], y - p[1]) <= radius
}

// One pen sample while walking. Only the stretch just behind and a little
// ahead of Pip counts, so cutting across a bend is "off", not progress.
// `ahead` (path widths, default 1.25) is how far ahead a sample may land.
// Returns "ok", "off", "blocked" or "done".
function step(x, y, tolerance, ahead) {
    const at = indexOf(t.pos)
    const from = Math.max(0, at - 3)
    const reach = t.pos + t.half * 2 * (ahead || 1.25)
    let to = at + 1
    while (to < t.pts.length - 1 && t.len[to] < reach) ++to
    to = Math.min(to, t.pts.length - 1)
    let best = Infinity, bestS = t.pos
    for (let i = from; i < to; ++i) {
        const a = t.pts[i], b = t.pts[i + 1]
        const dx = b[0] - a[0], dy = b[1] - a[1]
        const l2 = dx * dx + dy * dy
        const k = l2 > 0 ? Math.max(0, Math.min(1, ((x - a[0]) * dx + (y - a[1]) * dy) / l2)) : 0
        const d = Math.hypot(x - (a[0] + dx * k), y - (a[1] + dy * k))
        if (d < best) {
            best = d
            bestS = t.len[i] + (t.len[i + 1] - t.len[i]) * k
        }
    }
    if (best > t.half * tolerance)
        return "off"
    // never more than the search window ahead, so a jump can't count
    const next = Math.min(bestS, reach)
    if (next > t.limit && t.pos <= t.limit) {
        t.pos = Math.max(t.pos, t.limit)
        return "blocked"
    }
    if (next > t.pos)
        t.pos = next
    // close enough to the star counts: the pen rarely lands on the very
    // last pixel of the path
    if (t.pos >= total() - t.half * 0.5) {
        t.pos = total()
        return "done"
    }
    return "ok"
}
