.pragma library

// Scene generator for Spot the Difference. Pure JS, no QML, so it can be
// exercised over thousands of rounds by the self test.
//
// A scene is 4 x 3 "scene units" (W x H). Every object is a box
// {id, kind, x, y (box centre), w, h, c (accent index), flip}. No two boxes
// in either picture ever overlap, so nothing hides behind anything else.

var W = 4, H = 3
var HORIZON = 1.5
var GAP = 0.08          // free space kept around every object
var MIN_HIT = 0.6       // smallest tap target, in scene units
var HIT_PAD = 0.1       // extra tap slack around a difference

// zone: "sky" (box inside the sky), "air" (anywhere, flying), "ground"
// (stands on the grass). h: height in scene units at scale 1.
// colours: accent indices it may wear (empty: not colourable).
var KINDS = {
    sun:       { aspect: 1.0,  h: 0.70, zone: "sky",    colours: [],              flip: false, max: 1 },
    cloud:     { aspect: 1.7,  h: 0.48, zone: "sky",    colours: [],              flip: false, max: 3 },
    bird:      { aspect: 1.3,  h: 0.34, zone: "sky",    colours: [0, 3, 4, 5],    flip: true,  max: 3 },
    butterfly: { aspect: 1.2,  h: 0.32, zone: "air",    colours: [0, 1, 3, 4, 5], flip: false, max: 3 },
    tree:      { aspect: 0.75, h: 1.15, zone: "ground", colours: [2, 1, 0, 5],    flip: false, max: 3 },
    house:     { aspect: 1.0,  h: 1.00, zone: "ground", colours: [1, 3, 5, 2],    flip: true,  max: 1 },
    flower:    { aspect: 0.5,  h: 0.50, zone: "ground", colours: [0, 3, 4, 5],    flip: false, max: 4 },
    fence:     { aspect: 2.0,  h: 0.40, zone: "ground", colours: [1, 3, 5, 0],    flip: false, max: 2 },
    pond:      { aspect: 2.2,  h: 0.40, zone: "ground", colours: [],              flip: false, max: 1 },
    pip:       { aspect: 0.83, h: 0.66, zone: "ground", colours: [1, 0, 3, 4, 2], flip: false, max: 1 },
    mushroom:  { aspect: 1.0,  h: 0.36, zone: "ground", colours: [0, 1, 3, 4],    flip: false, max: 3 },
    snail:     { aspect: 1.4,  h: 0.30, zone: "ground", colours: [1, 0, 3, 4, 5], flip: true,  max: 2 },
    bush:      { aspect: 1.6,  h: 0.46, zone: "ground", colours: [],              flip: false, max: 2 },
    duck:      { aspect: 1.1,  h: 0.36, zone: "ground", colours: [1, 3, 0, 5],    flip: true,  max: 2 }
}
var NAMES = Object.keys(KINDS)

// Colour families: a colour change always jumps to another family, so it
// is never red-to-pink subtle.
function family(c) { return c === 2 ? 1 : (c === 3 || c === 4 ? 2 : 0) }

function rnd(lo, hi) { return lo + Math.random() * (hi - lo) }
function pick(a) { return a[Math.floor(Math.random() * a.length)] }
function shuffle(a) {
    a = a.slice()
    for (var i = a.length - 1; i > 0; --i) {
        var j = Math.floor(Math.random() * (i + 1)), t = a[i]
        a[i] = a[j]; a[j] = t
    }
    return a
}

function box(o) { return { x0: o.x - o.w / 2, y0: o.y - o.h / 2, x1: o.x + o.w / 2, y1: o.y + o.h / 2 } }
function grow(b, d) { return { x0: b.x0 - d, y0: b.y0 - d, x1: b.x1 + d, y1: b.y1 + d } }
function hits(a, b) { return a.x0 < b.x1 && b.x0 < a.x1 && a.y0 < b.y1 && b.y0 < a.y1 }
function inside(b, x, y) { return x >= b.x0 && x <= b.x1 && y >= b.y0 && y <= b.y1 }
// A generous tap target around a box.
function hitBox(b) {
    var cx = (b.x0 + b.x1) / 2, cy = (b.y0 + b.y1) / 2
    var hw = Math.max(MIN_HIT, b.x1 - b.x0) / 2 + HIT_PAD
    var hh = Math.max(MIN_HIT, b.y1 - b.y0) / 2 + HIT_PAD
    return { x0: cx - hw, y0: cy - hh, x1: cx + hw, y1: cy + hh }
}

function clone(o) {
    return { id: o.id, kind: o.kind, x: o.x, y: o.y, w: o.w, h: o.h, c: o.c, flip: o.flip }
}

function legal(b, zone) {
    if (b.x0 < 0.06 || b.x1 > W - 0.06 || b.y0 < 0.06 || b.y1 > H - 0.06)
        return false
    if (zone === "sky")
        return b.y1 <= HORIZON - 0.02
    if (zone === "ground")
        return b.y1 >= HORIZON + 0.2      // feet on the grass
    return true
}

// Resize keeping the feet on the ground (or the centre, when flying).
function resized(o, f) {
    var n = clone(o)
    n.w = o.w * f; n.h = o.h * f
    if (KINDS[o.kind].zone === "ground")
        n.y = o.y + o.h / 2 - n.h / 2
    return n
}

function Builder(opts) {
    this.opts = opts
    this.taken = []        // every box in either picture, padded by GAP
    this.nextId = 1
}

Builder.prototype.free = function (b) {
    var g = grow(b, GAP)
    for (var i = 0; i < this.taken.length; ++i)
        if (hits(g, this.taken[i].b))
            return false
    return true
}
Builder.prototype.freeExcept = function (b, id) {
    var g = grow(b, GAP)
    for (var i = 0; i < this.taken.length; ++i)
        if (this.taken[i].id !== id && hits(g, this.taken[i].b))
            return false
    return true
}
Builder.prototype.take = function (o) { this.taken.push({ id: o.id, b: box(o) }) }

// A new object of `kind`, placed somewhere free, or null.
Builder.prototype.place = function (kind, small) {
    var k = KINDS[kind]
    var s = (this.opts.scale || 1) * rnd(0.9, 1.1) * (small ? 0.8 : 1)
    var h = k.h * s, w = h * k.aspect
    for (var tries = 0; tries < 80; ++tries) {
        var x = rnd(w / 2 + 0.06, W - w / 2 - 0.06), y
        if (k.zone === "sky")
            y = rnd(h / 2 + 0.06, HORIZON - 0.02 - h / 2)
        else if (k.zone === "air")
            y = rnd(h / 2 + 0.3, H - 0.3 - h / 2)
        else
            y = rnd(HORIZON + 0.2, H - 0.06) - h / 2
        var o = { id: this.nextId, kind: kind, x: x, y: y, w: w, h: h,
                  c: k.colours.length ? pick(k.colours) : 0, flip: Math.random() < 0.5 }
        var b = box(o)
        if (legal(b, k.zone) && this.free(b)) {
            this.nextId++
            this.take(o)
            return o
        }
    }
    return null
}

function count(list, kind) {
    var n = 0
    for (var i = 0; i < list.length; ++i)
        if (list[i].kind === kind) n++
    return n
}

// Kinds to draw from, honouring each kind's maximum.
function kindPool(list, exclude) {
    return NAMES.filter(function (n) {
        return count(list, n) < KINDS[n].max && (!exclude || exclude.indexOf(n) < 0)
    })
}

// One round. opts: {objects, diffs, kinds: [...], scale, subtle}
// Returns {left, right, diffs: [{type, id, ringL, ringR, boxes}]}
// or null if this attempt could not fit everything (caller retries).
function attempt(opts) {
    var B = new Builder(opts)
    var objs = []
    // Always a sun or clouds, at least one tree and some flowers, so it
    // reads as a garden; then a varied fill.
    var starters = ["sun", "tree", "flower", "cloud"]
    for (var i = 0; i < starters.length && objs.length < opts.objects; ++i) {
        var o0 = B.place(starters[i])
        if (o0) objs.push(o0)
    }
    var guard = 0
    while (objs.length < opts.objects && guard++ < 60) {
        var pool = kindPool(objs)
        // prefer kinds the scene has fewest of
        pool = shuffle(pool).sort(function (a, b) { return count(objs, a) - count(objs, b) })
        var o = B.place(pool[Math.floor(Math.random() * Math.min(4, pool.length))], opts.small)
        if (o) objs.push(o)
    }
    if (objs.length < opts.objects - 1)
        return null

    var right = objs.map(clone)
    var left = objs.map(clone)
    var diffs = []
    var used = {}

    function findIn(list, id) {
        for (var j = 0; j < list.length; ++j)
            if (list[j].id === id) return j
        return -1
    }
    function separate(boxes) {
        for (var d = 0; d < diffs.length; ++d)
            for (var a = 0; a < boxes.length; ++a)
                for (var b = 0; b < diffs[d].boxes.length; ++b)
                    if (hits(boxes[a], diffs[d].boxes[b]))
                        return false
        return true
    }
    function add(type, id, bl, br) {
        var boxes = [hitBox(bl)]
        if (br.x0 !== bl.x0 || br.y0 !== bl.y0 || br.x1 !== bl.x1 || br.y1 !== bl.y1)
            boxes.push(hitBox(br))
        if (!separate(boxes))
            return false
        diffs.push({ type: type, id: id, ringL: bl, ringR: br, boxes: boxes })
        used[id] = true
        return true
    }
    // Candidates for changing: not used yet; in subtle levels small first.
    function candidates(filter) {
        var c = shuffle(objs.filter(function (o) { return !used[o.id] && filter(o) }))
        if (opts.subtle)
            c.sort(function (a, b) { return a.h - b.h })
        return c
    }

    function tryType(type) {
        var c, n, o, b
        switch (type) {
        case "missing":
            c = candidates(function (o) { return true })
            for (n = 0; n < c.length; ++n) {
                b = box(c[n])
                if (add("missing", c[n].id, b, b)) {
                    right.splice(findIn(right, c[n].id), 1)
                    return true
                }
            }
            return false
        case "extra":
            var kinds = shuffle(kindPool(objs.concat(right), ["sun"]))
            for (n = 0; n < kinds.length; ++n) {
                o = B.place(kinds[n], opts.subtle)
                if (!o) continue
                b = box(o)
                if (add("extra", o.id, b, b)) {
                    right.push(o)
                    return true
                }
                B.taken.pop()        // give the spot back
            }
            return false
        case "colour":
            c = candidates(function (o) { return KINDS[o.kind].colours.length > 1 })
            for (n = 0; n < c.length; ++n) {
                var fam = family(c[n].c)
                var other = KINDS[c[n].kind].colours.filter(function (k) { return family(k) !== fam })
                if (!other.length) continue
                b = box(c[n])
                if (add("colour", c[n].id, b, b)) {
                    right[findIn(right, c[n].id)].c = pick(other)
                    return true
                }
            }
            return false
        case "size":
            c = candidates(function (o) { return true })
            for (n = 0; n < c.length; ++n) {
                o = c[n]
                var zone = KINDS[o.kind].zone
                // big things shrink; small ones grow when there is room
                var fs = (o.h > 0.7 || Math.random() < 0.4) ? [0.6, 1.5] : [1.5, 0.6]
                if (opts.subtle) fs = fs.map(function (f) { return f > 1 ? 1.4 : 0.66 })
                for (var fi = 0; fi < fs.length; ++fi) {
                    var r = resized(o, fs[fi])
                    var rb = box(r)
                    if (!legal(rb, zone) || !B.freeExcept(rb, o.id))
                        continue
                    if (add("size", o.id, box(o), rb)) {
                        right[findIn(right, o.id)] = r
                        B.taken.push({ id: o.id, b: rb })
                        return true
                    }
                }
            }
            return false
        case "moved":
            c = candidates(function (o) { return o.kind !== "sun" && o.kind !== "house" && o.kind !== "pond" })
            for (n = 0; n < c.length; ++n) {
                o = c[n]
                var z = KINDS[o.kind].zone
                var step = Math.max(o.w * (opts.subtle ? 0.9 : 1.3), 0.45)
                var dirs = shuffle([[1, 0], [-1, 0], [0, 1], [0, -1]])
                for (var di = 0; di < dirs.length; ++di) {
                    var m = clone(o)
                    m.x += dirs[di][0] * step
                    m.y += dirs[di][1] * Math.max(o.h * 1.2, 0.4)
                    var mb = box(m)
                    if (!legal(mb, z) || !B.freeExcept(mb, o.id))
                        continue
                    if (add("moved", o.id, box(o), mb)) {
                        right[findIn(right, o.id)] = m
                        B.taken.push({ id: o.id, b: mb })
                        return true
                    }
                }
            }
            return false
        case "flip":
            c = candidates(function (o) { return KINDS[o.kind].flip })
            for (n = 0; n < c.length; ++n) {
                b = box(c[n])
                if (add("flip", c[n].id, b, b)) {
                    var ri = findIn(right, c[n].id)
                    right[ri].flip = !right[ri].flip
                    return true
                }
            }
            return false
        }
        return false
    }

    // Cycle through the level's kinds of difference so each shows up.
    var order = shuffle(opts.kinds)
    var fails = 0
    for (var step = 0; diffs.length < opts.diffs && fails < 12; ++step) {
        var want = order[step % order.length]
        if (!tryType(want)) {
            // fall back to another kind this level allows
            var ok = false
            var alts = shuffle(opts.kinds)
            for (var a = 0; a < alts.length && !ok; ++a)
                ok = tryType(alts[a])
            if (!ok) fails++
        }
    }
    if (diffs.length !== opts.diffs)
        return null
    return { left: left, right: right, diffs: diffs }
}

function generate(opts) {
    for (var t = 0; t < 200; ++t) {
        var r = attempt(opts)
        if (r) return r
    }
    // Last resort: fewer objects, which always leaves room.
    var o = {}
    for (var k in opts) o[k] = opts[k]
    o.objects = Math.max(4, opts.objects - 3)
    o.scale = (opts.scale || 1) * 0.85
    return generate(o)
}

// Index of the not-yet-found difference at (x, y), -1 for none, -2 when
// the spot is a difference that was already found.
function diffAt(diffs, found, x, y) {
    for (var i = 0; i < diffs.length; ++i)
        for (var j = 0; j < diffs[i].boxes.length; ++j)
            if (inside(diffs[i].boxes[j], x, y))
                return found[i] ? -2 : i
    return -1
}

// Checks one generated round; returns a list of problems (empty if fine).
function validate(r, wanted) {
    var bad = []
    if (r.diffs.length !== wanted)
        bad.push("diffs " + r.diffs.length + " != " + wanted)
    function overlapIn(list, name) {
        for (var i = 0; i < list.length; ++i) {
            var bi = box(list[i])
            if (bi.x0 < 0 || bi.y0 < 0 || bi.x1 > W || bi.y1 > H)
                bad.push(name + " out of scene " + list[i].kind)
            for (var j = i + 1; j < list.length; ++j)
                if (hits(bi, box(list[j])))
                    bad.push(name + " overlap " + list[i].kind + "/" + list[j].kind)
        }
    }
    overlapIn(r.left, "left")
    overlapIn(r.right, "right")
    for (var a = 0; a < r.diffs.length; ++a)
        for (var b = a + 1; b < r.diffs.length; ++b)
            for (var p = 0; p < r.diffs[a].boxes.length; ++p)
                for (var q = 0; q < r.diffs[b].boxes.length; ++q)
                    if (hits(r.diffs[a].boxes[p], r.diffs[b].boxes[q]))
                        bad.push("diff boxes overlap " + r.diffs[a].type + "/" + r.diffs[b].type)
    // the two pictures differ exactly in the listed objects
    var ids = {}
    r.diffs.forEach(function (d) { ids[d.id] = true })
    var L = {}, R = {}
    r.left.forEach(function (o) { L[o.id] = o })
    r.right.forEach(function (o) { R[o.id] = o })
    var all = {}
    for (var k1 in L) all[k1] = true
    for (var k2 in R) all[k2] = true
    for (var id in all) {
        var l = L[id], rr = R[id]
        var same = l && rr && l.x === rr.x && l.y === rr.y && l.w === rr.w && l.c === rr.c
                   && (l.flip === rr.flip || !KINDS[l.kind].flip)
        if (same && ids[id]) bad.push("listed difference looks the same: " + l.kind)
        if (!same && !ids[id]) bad.push("unlisted difference: " + (l || rr).kind)
    }
    return bad
}
