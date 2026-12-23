import QtQuick
import ClickLearn

// Logic and arrow keys: walk Pip through a generated maze to the flower.
// Mazes come from a depth-first "recursive backtracker", so there is always
// exactly one route. Tapping walks Pip straight towards the tap.
ActivityBase {
    id: act

    readonly property int cols: param("cols", 5)
    readonly property int rows: param("rows", 4)
    property var east: []    // east[r][c]: wall on the right of cell (r, c)
    property var south: []   // south[r][c]: wall below cell (r, c)
    property var walls: []   // segments in cell units, for drawing
    property var trail: []
    property int pr: 0
    property int pc: 0

    function generate() {
        const e = [], s = [], seen = []
        for (let r = 0; r < rows; ++r) {
            e.push(Array(cols).fill(true))
            s.push(Array(cols).fill(true))
            seen.push(Array(cols).fill(false))
        }
        const stack = [[0, 0]]
        seen[0][0] = true
        while (stack.length) {
            const [r, c] = stack[stack.length - 1]
            const options = [[r - 1, c], [r + 1, c], [r, c - 1], [r, c + 1]]
                .filter(([y, x]) => y >= 0 && y < rows && x >= 0 && x < cols && !seen[y][x])
            if (!options.length) {
                stack.pop()
                continue
            }
            const [y, x] = Rng.pick(options)
            if (y > r) s[r][c] = false
            else if (y < r) s[y][x] = false
            else if (x > c) e[r][c] = false
            else e[y][x] = false
            seen[y][x] = true
            stack.push([y, x])
        }
        const segs = []
        for (let r = 0; r < rows; ++r) {
            for (let c = 0; c < cols; ++c) {
                if (e[r][c] && c < cols - 1) segs.push({ x: c + 1, y: r, w: 0, h: 1 })
                if (s[r][c] && r < rows - 1) segs.push({ x: c, y: r + 1, w: 1, h: 0 })
            }
        }
        east = e
        south = s
        walls = segs
    }

    function open(r, c, dr, dc) {
        if (dr === 1) return r < rows - 1 && !south[r][c]
        if (dr === -1) return r > 0 && !south[r - 1][c]
        if (dc === 1) return c < cols - 1 && !east[r][c]
        if (dc === -1) return c > 0 && !east[r][c - 1]
        return false
    }

    // Walk up to `steps` cells in one direction, stopping at walls.
    function walk(dr, dc, steps) {
        if (locked)
            return
        let moved = 0
        const t = trail.slice()
        while (moved < steps && open(pr, pc, dr, dc)) {
            t.push(pr * cols + pc)
            pr += dr
            pc += dc
            moved++
        }
        trail = t
        if (moved === 0) {
            Sfx.play("plop")
            pip.nudge(dc, dr)
            return
        }
        Sfx.play("click")
        if (pr === rows - 1 && pc === cols - 1) {
            pip.cheer()
            roundWon(goal)
        }
    }

    onRoundStarted: {
        generate()
        pr = 0
        pc = 0
        trail = []
    }

    Keys.onPressed: (event) => {
        const dirs = {
            [Qt.Key_Up]: [-1, 0], [Qt.Key_Down]: [1, 0], [Qt.Key_Left]: [0, -1], [Qt.Key_Right]: [0, 1],
            [Qt.Key_W]: [-1, 0], [Qt.Key_S]: [1, 0], [Qt.Key_A]: [0, -1], [Qt.Key_D]: [0, 1]
        }
        const d = dirs[event.key]
        if (d) {
            event.accepted = true
            walk(d[0], d[1], 1)
        }
    }

    Item {
        id: board
        anchors.centerIn: parent
        readonly property real cell: Math.min(act.width * 0.96 / act.cols, act.height * 0.96 / act.rows)
        readonly property real wall: Math.max(4, cell * 0.12)
        width: cell * act.cols
        height: cell * act.rows

        Rectangle {
            anchors.fill: parent
            anchors.margins: -board.wall
            anchors.topMargin: -board.wall + board.cell * 0.06
            radius: board.cell * 0.3
            color: Theme.lip(act.accent)
        }
        Rectangle {
            anchors.fill: parent
            anchors.margins: -board.wall
            radius: board.cell * 0.3
            color: act.accent
            Rectangle {
                anchors.fill: parent
                anchors.margins: board.wall
                radius: board.cell * 0.15
                color: Theme.surface
            }
        }

        // trail
        Repeater {
            model: act.trail
            delegate: Rectangle {
                required property var modelData
                width: board.cell * 0.18
                height: width
                radius: width / 2
                color: Theme.alpha(Theme.accent(1), 0.55)
                x: (modelData % act.cols + 0.5) * board.cell - width / 2
                y: (Math.floor(modelData / act.cols) + 0.5) * board.cell - height / 2
            }
        }

        Repeater {
            model: act.walls
            delegate: Rectangle {
                required property var modelData
                x: modelData.x * board.cell - board.wall / 2
                y: modelData.y * board.cell - board.wall / 2
                width: modelData.w * board.cell + board.wall
                height: modelData.h * board.cell + board.wall
                radius: board.wall / 2
                color: act.accent
            }
        }

        // the flower
        Item {
            id: goal
            width: board.cell * 0.8
            height: width
            x: (act.cols - 0.5) * board.cell - width / 2
            y: (act.rows - 0.5) * board.cell - height / 2
            Repeater {
                model: 5
                delegate: Rectangle {
                    required property int index
                    width: goal.width * 0.42
                    height: width
                    radius: width / 2
                    color: Theme.accent(5)
                    x: goal.width / 2 + Math.cos(index * 1.2566) * goal.width * 0.26 - width / 2
                    y: goal.height / 2 + Math.sin(index * 1.2566) * goal.width * 0.26 - height / 2
                }
            }
            Rectangle {
                anchors.centerIn: parent
                width: goal.width * 0.32
                height: width
                radius: width / 2
                color: Theme.accent(1)
            }
            SequentialAnimation on rotation {
                loops: Animation.Infinite
                NumberAnimation { to: 12; duration: 900; easing.type: Easing.InOutSine }
                NumberAnimation { to: -12; duration: 900; easing.type: Easing.InOutSine }
            }
        }

        Mascot {
            id: pip
            height: board.cell * 0.86
            width: height / 1.2
            x: (act.pc + 0.5) * board.cell - width / 2
            y: (act.pr + 0.5) * board.cell - height / 2
            Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutQuad } }
            Behavior on y { NumberAnimation { duration: 140; easing.type: Easing.OutQuad } }
            transform: Translate { id: bump }
            function nudge(dx, dy) {
                bumpX.to = dx * board.cell * 0.12
                bumpY.to = dy * board.cell * 0.12
                bumpAnim.restart()
            }
            SequentialAnimation {
                id: bumpAnim
                ParallelAnimation {
                    NumberAnimation { id: bumpX; target: bump; property: "x"; duration: 70 }
                    NumberAnimation { id: bumpY; target: bump; property: "y"; duration: 70 }
                }
                ParallelAnimation {
                    NumberAnimation { target: bump; property: "x"; to: 0; duration: 120 }
                    NumberAnimation { target: bump; property: "y"; to: 0; duration: 120 }
                }
            }
        }

        TapHandler {
            onTapped: (point) => {
                const c = Math.floor(point.position.x / board.cell)
                const r = Math.floor(point.position.y / board.cell)
                const dr = r - act.pr, dc = c - act.pc
                if (dr === 0 && dc === 0)
                    return
                if (Math.abs(dc) >= Math.abs(dr))
                    act.walk(0, Math.sign(dc), Math.abs(dc))
                else
                    act.walk(Math.sign(dr), 0, Math.abs(dr))
            }
        }
    }
}
