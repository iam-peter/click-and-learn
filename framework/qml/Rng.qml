pragma Singleton
import QtQuick

// Small randomness toolbox used to build puzzles.
QtObject {
    // Not named int/real: Qt 6.10 and older reject those as function names.
    function between(lo, hi) { return lo + Math.floor(Math.random() * (hi - lo + 1)) }
    function uniform(lo, hi) { return lo + Math.random() * (hi - lo) }
    function pick(arr) { return arr[Math.floor(Math.random() * arr.length)] }

    function shuffle(arr) {
        const a = arr.slice()
        for (let i = a.length - 1; i > 0; --i) {
            const j = Math.floor(Math.random() * (i + 1))
            const t = a[i]; a[i] = a[j]; a[j] = t
        }
        return a
    }

    function sample(arr, n) { return shuffle(arr).slice(0, n) }

    // `answer` plus n-1 different distractors from `pool`, shuffled.
    function choices(answer, pool, n) {
        const others = sample(pool.filter(x => x !== answer), n - 1)
        return shuffle([answer].concat(others))
    }

    // Numeric options close to `answer`, inside [lo, hi].
    function numberChoices(answer, n, lo, hi) {
        const pool = []
        for (let d = 1; pool.length < n * 3 && d < 50; ++d) {
            if (answer - d >= lo) pool.push(answer - d)
            if (answer + d <= hi) pool.push(answer + d)
        }
        return choices(answer, pool.slice(0, Math.max(n + 1, 4)), n)
    }

    // n non-overlapping slots in a w x h area, each {x, y} at a cell centre.
    // The cell shrinks if n would not fit; read it back with cellFor().
    function cellFor(n, w, h, cell) {
        while (cell > 2 && Math.floor(w / cell) * Math.floor(h / cell) < n)
            cell *= 0.92
        return cell
    }
    function scatter(n, w, h, cell) {
        cell = cellFor(n, w, h, cell)
        const cols = Math.max(1, Math.floor(w / cell)), rows = Math.max(1, Math.floor(h / cell))
        const cells = []
        for (let r = 0; r < rows; ++r)
            for (let c = 0; c < cols; ++c)
                cells.push({ c: c, r: r })
        const ox = (w - cols * cell) / 2, oy = (h - rows * cell) / 2
        const jitter = cell * 0.12
        return sample(cells, Math.min(n, cells.length)).map(k => ({
            x: ox + (k.c + 0.5) * cell + uniform(-jitter, jitter),
            y: oy + (k.r + 0.5) * cell + uniform(-jitter, jitter)
        }))
    }
}
