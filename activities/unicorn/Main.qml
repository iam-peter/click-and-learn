import QtQuick
import QtQuick.Shapes
import ClickLearn

// Reaction and timing: Sparkle the unicorn gallops through the meadow to
// the rainbow on her own; the child makes her jump (Space, Up, or a tap
// anywhere). There is no game over: bumping into something only makes her
// stumble and slow down for a moment. Each round is one run to the rainbow.
//
// All world sizes are in layout units, so the game simply scales with the
// window. Positions along the run are units from the start.
//   "speed"   gallop speed (units per second)
//   "length"  distance to the rainbow
//   "kinds"   obstacles to pick from: bush, puddle, log (low), fence (tall)
//   "gapMin" / "gapMax"  distance between obstacles
//   "pairs"   chance that a low obstacle gets a twin "pairGap" behind it
//   "branches" chance of a branch hanging down: running under it is safe,
//              jumping into it is a bump
//   "stars"   chance of a star above an obstacle (just for fun)
ActivityBase {
    id: act

    // ---- tuning (units)
    readonly property real jumpLen: 5.5     // ground covered by one jump
    readonly property real jumpHigh: 3.1    // top of the jump
    readonly property real stride: 2.3      // ground covered by one gallop step
    readonly property real bufferTime: 0.22 // a press just before landing still counts
    readonly property real hurtTime: 1.4    // blinking, can't bump again
    readonly property real slowTime: 1.0    // back to full speed after a bump
    // her body, around the point under her chest; generous to the player
    readonly property real boxBack: -0.65
    readonly property real boxFront: 0.75
    readonly property real boxFoot: 0.15
    readonly property real boxTop: 2.5

    readonly property var shapes: ({
        bush:   { w: 1.5, h: 1.05, low: true },
        puddle: { w: 1.9, h: 0.3,  low: true },
        log:    { w: 1.7, h: 0.85, low: true },
        fence:  { w: 1.2, h: 1.75, low: false },
        branch: { w: 2.2, h: 3.6,  low: false, overhead: true }
    })

    // ---- run state
    property real now: 0
    property real dist: 0           // how far she has run
    property real speedNow: 0
    property real runLength: 100
    property real jumpFrom: -1      // where the jump started, -1 on the ground
    property real wantJumpAt: -10   // when a jump was asked for in the air
    property real hurtAt: -10
    property bool done: false
    property var obstacles: []      // [{kind, at, w, h, hit, passed}]
    property var stars: []          // [{at, y, got}]
    property int rev: 0             // bumped when obstacles or stars change
    // counted for tests and the star badge
    property int hits: 0
    property int cleared: 0
    property int jumps: 0
    property int starsGot: 0
    property int levelStars: 0

    readonly property real air: jumpFrom < 0 ? -1 : Math.min(1, (dist - jumpFrom) / jumpLen)
    readonly property real jumpY: air < 0 ? 0 : 4 * jumpHigh * air * (1 - air)
    readonly property bool hurt: now - hurtAt < hurtTime

    onLevelStarted: levelStars = 0
    onRoundStarted: newRun()

    function newRun() {
        now = 0
        dist = 0
        speedNow = 0
        jumpFrom = -1
        wantJumpAt = -10
        hurtAt = -10
        done = false
        hits = 0
        cleared = 0
        jumps = 0
        starsGot = 0
        runLength = param("length", 100)
        generate()
    }

    function generate() {
        const kinds = param("kinds", ["bush"])
        const low = kinds.filter(k => shapes[k].low)
        const gapMin = param("gapMin", 11), gapMax = param("gapMax", 15)
        const pairs = param("pairs", 0), pairGap = param("pairGap", 7)
        const branches = param("branches", 0), starChance = param("stars", 0.5)
        // keep clear of branches by more than a whole jump
        const branchGap = jumpLen + 3.5
        const obs = [], st = []
        const add = (kind, at) => {
            const s = shapes[kind]
            obs.push({ kind: kind, at: at, w: s.w, h: s.h, hit: false, passed: false })
        }
        let x = 15, last = -100, lastKind = ""
        while (x < runLength - 12) {
            if (lastKind !== "branch" && Math.random() < branches) {
                x = Math.max(x, last + branchGap)
                if (x >= runLength - 12)
                    break
                add("branch", x)
                // a star to pick up by staying low
                st.push({ at: x, y: 1.3, got: false })
                last = x
                lastKind = "branch"
                x += Math.max(branchGap, Rng.uniform(gapMin, gapMax))
                continue
            }
            if (lastKind === "branch")
                x = Math.max(x, last + branchGap)
            const kind = Rng.pick(kinds)
            add(kind, x)
            if (Math.random() < starChance)
                st.push({ at: x, y: 4.1, got: false })
            last = x
            lastKind = kind
            if (low.length > 0 && Math.random() < pairs && x + pairGap < runLength - 12) {
                x += pairGap
                add(Rng.pick(low), x)
                last = x
            } else if (Math.random() < starChance * 0.6) {
                // a star at running height in the gap
                st.push({ at: x + gapMin / 2, y: 1.2, got: false })
            }
            x += Rng.uniform(gapMin, gapMax)
        }
        obstacles = obs
        stars = st
        rev++
    }

    // ---- input

    function jump() {
        if (done || locked)
            return false
        if (jumpFrom >= 0) {
            wantJumpAt = now
            return false
        }
        jumpFrom = dist
        jumps++
        return true
    }

    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_Space || event.key === Qt.Key_Up || event.key === Qt.Key_W) {
            event.accepted = true
            if (!event.isAutoRepeat)
                jump()
        }
    }

    // ---- the game clock

    function tick(dt) {
        dt = Math.min(dt, 0.1)
        // small steps, so nothing can be skipped over
        const steps = Math.max(1, Math.ceil(dt / 0.02))
        for (let i = 0; i < steps; ++i)
            step(dt / steps)
    }

    function step(dt) {
        now += dt
        if (done) {
            speedNow = Math.max(0, speedNow - dt * 6)
            dist += speedNow * dt
            if (jumpFrom >= 0 && dist - jumpFrom >= jumpLen)
                jumpFrom = -1
            return
        }
        const top = param("speed", 4.5)
        // ease in at the start, and after a bump
        const startUp = Math.min(1, now / 1.2)
        const recover = Math.min(1, (now - hurtAt) / slowTime)
        const target = top * startUp * (0.35 + 0.65 * recover)
        speedNow += (target - speedNow) * Math.min(1, dt * 8)
        dist += speedNow * dt

        if (jumpFrom >= 0 && dist - jumpFrom >= jumpLen) {
            jumpFrom = -1
            if (now - wantJumpAt < bufferTime) {
                wantJumpAt = -10
                jump()
            }
        }
        collide()
        if (dist >= runLength) {
            done = true
            roundWon(rainbow)
        }
    }

    function collide() {
        const y0 = jumpY + boxFoot, y1 = jumpY + boxTop
        const x0 = dist + boxBack, x1 = dist + boxFront
        let changed = false
        for (const o of obstacles) {
            if (o.passed)
                continue
            const half = o.w * 0.38
            if (o.at + half < x0) {
                o.passed = true
                if (!o.hit)
                    cleared++
                continue
            }
            if (o.at - half > x1)
                break
            if (o.hit || hurt)
                continue
            const s = shapes[o.kind]
            const touching = s.overhead ? y1 > o.h : y0 < o.h * 0.9
            if (touching) {
                o.hit = true
                hits++
                hurtAt = now
                changed = true
                miss(sparkle)
            }
        }
        for (const s of stars) {
            if (s.got || Math.abs(s.at - (dist + 0.1)) > 0.9)
                continue
            if (s.y > y0 - 0.4 && s.y < y1 + 0.4) {
                s.got = true
                starsGot++
                levelStars++
                changed = true
                Sfx.play("pop")
            }
        }
        if (changed)
            rev++
    }

    FrameAnimation {
        running: act.running || (act.done && act.visible && act.speedNow > 0)
        onTriggered: act.tick(frameTime)
    }

    // ---- for scripted tests: run the whole round in one go.
    // mode "auto": jump when an obstacle is `lead` units ahead (default:
    // so the top of the jump is above it), never under a branch;
    // "never": don't jump at all; "mash": jump every `lead` seconds.
    function simulate(mode, lead, maxSeconds) {
        const dt = 1 / 60
        let t = 0, lastMash = 0
        const ahead = lead === undefined ? jumpLen / 2 : lead
        while (!done && t < (maxSeconds || 120)) {
            if (mode === "auto" && jumpFrom < 0) {
                let go = false, blockedByBranch = false
                for (const o of obstacles) {
                    const d = o.at - dist
                    if (d < -1 || d > jumpLen + 2)
                        continue
                    if (shapes[o.kind].overhead) {
                        if (d > -1.6 && d < jumpLen + 1)
                            blockedByBranch = true
                    } else if (d > 0 && d <= ahead) {
                        go = true
                    }
                }
                if (go && !blockedByBranch)
                    jump()
            } else if (mode === "mash" && t - lastMash >= (lead || 0.4)) {
                lastMash = t
                jump()
            }
            tick(dt)
            t += dt
        }
        return { done: done, seconds: Math.round(t * 10) / 10, obstacles: obstacles.length,
                 hits: hits, cleared: cleared, jumps: jumps,
                 stars: starsGot + "/" + stars.length }
    }
    // run (and keep jumping) until `seconds` of game time have passed
    function advance(seconds, mode) {
        const dt = 1 / 60
        for (let t = 0; t < seconds && !done; t += dt) {
            if (mode === "auto" && jumpFrom < 0) {
                for (const o of obstacles) {
                    const d = o.at - dist
                    if (!shapes[o.kind].overhead && d > 0 && d <= jumpLen / 2) {
                        jump()
                        break
                    }
                }
            }
            tick(dt)
        }
        return dist
    }

    // ---- drawing

    Item {
        id: board
        anchors.fill: parent
        anchors.margins: act.unit * 0.3
        clip: true

        readonly property real u: act.unit
        readonly property real groundY: height - u * 1.7
        readonly property real heroX: Math.max(u * 3, width * 0.2)
        readonly property color sky: Qt.tint(Theme.surface, Theme.alpha(Theme.accent(3), Theme.dark ? 0.18 : 0.2))
        readonly property color cloud: Theme.dark ? Qt.tint(sky, Theme.alpha(Theme.inkSoft, 0.3))
                                                  : Theme.surface
        readonly property color farHill: Qt.tint(sky, Theme.alpha(Theme.leaf, Theme.dark ? 0.3 : 0.3))
        readonly property color nearHill: Qt.tint(sky, Theme.alpha(Theme.leaf, Theme.dark ? 0.5 : 0.52))
        readonly property color grass: Qt.tint(Theme.surface, Theme.alpha(Theme.leaf, Theme.dark ? 0.75 : 0.72))
        readonly property color water: Qt.tint(Theme.surface, Theme.alpha(Theme.accent(3), 0.6))
        readonly property color wood: Qt.tint(Qt.darker(Theme.accent(1), 1.7), Theme.alpha(Theme.accent(0), 0.15))
        // screen x of a place along the run
        function sx(at) { return heroX + (at - act.dist) * u }
        function wrap(v, span) { return ((v % span) + span) % span }

        Rectangle {
            anchors.fill: parent
            radius: board.u * 0.5
            color: board.sky
        }

        // sun by day, moon at dusk
        Rectangle {
            x: board.width * 0.78
            y: board.u * 1.1
            width: board.u * 1.6
            height: width
            radius: width / 2
            color: Theme.dark ? Theme.ink : Theme.accent(1)
            opacity: Theme.dark ? 0.85 : 1
            Rectangle {
                visible: Theme.dark
                x: parent.width * 0.32
                y: -parent.height * 0.1
                width: parent.width
                height: width
                radius: width / 2
                color: board.sky
            }
        }

        // clouds, very slow
        Repeater {
            model: 4
            Item {
                readonly property real span: board.width + board.u * 8
                x: board.wrap(index * span / 4 + index * board.u * 0.7 - act.dist * board.u * 0.08, span) - board.u * 4
                y: board.u * (0.8 + (index % 3) * 0.9)
                width: board.u * 3
                height: board.u
                Rectangle { x: 0; y: parent.height * 0.35; width: parent.width; height: parent.height * 0.65; radius: height / 2; color: board.cloud }
                Rectangle { x: parent.width * 0.18; y: 0; width: parent.height * 0.9; height: width; radius: width / 2; color: board.cloud }
                Rectangle { x: parent.width * 0.45; y: -parent.height * 0.2; width: parent.height * 1.1; height: width; radius: width / 2; color: board.cloud }
            }
        }

        // hills: far ones slow, near ones a bit faster
        Repeater {
            model: 6
            Rectangle {
                readonly property real span: board.width + board.u * 12
                readonly property real r: board.u * (3.2 + (index * 37 % 5) * 0.5)
                x: board.wrap(index * span / 6 - act.dist * board.u * 0.15, span) - board.u * 6
                y: board.groundY - r * 0.7
                width: r * 2
                height: r * 2
                radius: r
                color: board.farHill
            }
        }
        Repeater {
            model: 5
            Rectangle {
                readonly property real span: board.width + board.u * 10
                readonly property real r: board.u * (2.2 + (index * 53 % 4) * 0.45)
                x: board.wrap(index * span / 5 + board.u * 2 - act.dist * board.u * 0.35, span) - board.u * 5
                y: board.groundY - r * 0.55
                width: r * 2
                height: r * 2
                radius: r
                color: board.nearHill
            }
        }

        // the meadow
        Rectangle {
            x: 0
            y: board.groundY
            width: board.width
            height: board.height - board.groundY
            color: board.grass
            radius: board.u * 0.5
            Rectangle {
                width: parent.width
                height: parent.height / 2
                color: board.grass
            }
            Rectangle {
                width: parent.width
                height: Math.max(2, board.u * 0.12)
                color: Theme.lip(board.grass)
                opacity: 0.6
            }
        }
        // tufts and flowers scrolling with the ground, so the speed shows
        Repeater {
            model: 9
            Item {
                readonly property real span: board.width + board.u * 2
                x: board.wrap(index * span / 9 + (index % 2) * board.u * 0.6 - act.dist * board.u, span) - board.u
                y: board.groundY + board.u * (0.35 + (index % 3) * 0.38)
                width: board.u * 0.5
                height: board.u * 0.5
                Rectangle {
                    visible: index % 3 !== 0
                    width: parent.width * 0.5; height: parent.height * 0.5
                    radius: width / 2
                    color: Theme.lip(board.grass)
                    opacity: 0.7
                }
                Rectangle {
                    visible: index % 3 === 0
                    width: parent.width * 0.42; height: width; radius: width / 2
                    color: Theme.accent(index % 2 ? 5 : 1)
                }
            }
        }

        // the rainbow at the finish
        Item {
            id: rainbow
            readonly property real r: board.u * 4.4
            x: board.sx(act.runLength) - r
            y: board.groundY - r
            width: r * 2
            height: r
            visible: x < board.width + board.u && x + width > -board.u
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath { fillColor: "transparent"; strokeColor: Theme.accent(0); strokeWidth: board.u * 0.42; capStyle: ShapePath.FlatCap
                    startX: board.u * 0.21; startY: rainbow.r
                    PathArc { x: rainbow.width - board.u * 0.21; y: rainbow.r; radiusX: rainbow.r - board.u * 0.21; radiusY: rainbow.r - board.u * 0.21 } }
                ShapePath { fillColor: "transparent"; strokeColor: Theme.accent(1); strokeWidth: board.u * 0.42; capStyle: ShapePath.FlatCap
                    startX: board.u * 0.63; startY: rainbow.r
                    PathArc { x: rainbow.width - board.u * 0.63; y: rainbow.r; radiusX: rainbow.r - board.u * 0.63; radiusY: rainbow.r - board.u * 0.63 } }
                ShapePath { fillColor: "transparent"; strokeColor: Theme.accent(2); strokeWidth: board.u * 0.42; capStyle: ShapePath.FlatCap
                    startX: board.u * 1.05; startY: rainbow.r
                    PathArc { x: rainbow.width - board.u * 1.05; y: rainbow.r; radiusX: rainbow.r - board.u * 1.05; radiusY: rainbow.r - board.u * 1.05 } }
                ShapePath { fillColor: "transparent"; strokeColor: Theme.accent(3); strokeWidth: board.u * 0.42; capStyle: ShapePath.FlatCap
                    startX: board.u * 1.47; startY: rainbow.r
                    PathArc { x: rainbow.width - board.u * 1.47; y: rainbow.r; radiusX: rainbow.r - board.u * 1.47; radiusY: rainbow.r - board.u * 1.47 } }
                ShapePath { fillColor: "transparent"; strokeColor: Theme.accent(4); strokeWidth: board.u * 0.42; capStyle: ShapePath.FlatCap
                    startX: board.u * 1.89; startY: rainbow.r
                    PathArc { x: rainbow.width - board.u * 1.89; y: rainbow.r; radiusX: rainbow.r - board.u * 1.89; radiusY: rainbow.r - board.u * 1.89 } }
            }
            // clouds at its feet
            Repeater {
                model: 2
                Item {
                    x: index === 0 ? -board.u * 0.6 : rainbow.width - board.u * 2.0
                    y: rainbow.height - board.u * 0.7
                    width: board.u * 2.6
                    height: board.u * 0.9
                    Rectangle { y: parent.height * 0.3; width: parent.width; height: parent.height * 0.7; radius: height / 2; color: board.cloud; border.color: Theme.alpha(Theme.ink, 0.08) }
                    Rectangle { x: parent.width * 0.2; y: -parent.height * 0.1; width: parent.height; height: width; radius: width / 2; color: board.cloud }
                    Rectangle { x: parent.width * 0.48; y: -parent.height * 0.25; width: parent.height * 1.1; height: width; radius: width / 2; color: board.cloud }
                }
            }
            function shake() {}
        }

        // obstacles
        Repeater {
            model: act.obstacles
            Item {
                id: ob
                required property var modelData
                readonly property string kind: modelData.kind
                readonly property bool knocked: { act.rev; return modelData.hit }
                readonly property real u: board.u
                x: board.sx(modelData.at) - width / 2
                y: kind === "branch" ? -u * 0.2 : board.groundY - height
                width: modelData.w * u
                height: kind === "branch" ? board.groundY - modelData.h * u + u * 0.2 : modelData.h * u
                visible: x < board.width + u && x + width > -u
                // bumped things wobble once
                transformOrigin: kind === "branch" ? Item.Top : Item.Bottom
                rotation: 0
                SequentialAnimation on rotation {
                    running: ob.knocked
                    loops: 1
                    NumberAnimation { to: 9; duration: 110; easing.type: Easing.OutQuad }
                    NumberAnimation { to: -6; duration: 160; easing.type: Easing.InOutQuad }
                    NumberAnimation { to: 0; duration: 220; easing.type: Easing.OutQuad }
                }

                // bush: three leafy puffs with little flowers
                Item {
                    visible: ob.kind === "bush"
                    anchors.fill: parent
                    Repeater {
                        model: [[0.0, 0.3, 0.7], [0.5, 0.25, 0.66], [0.25, 0.0, 0.8]]
                        Rectangle {
                            x: modelData[0] * ob.width
                            y: modelData[1] * ob.height
                            width: modelData[2] * ob.width
                            height: ob.height - y
                            radius: width / 2
                            color: Qt.darker(board.grass, Theme.dark ? 1.15 : 1.22)
                            border.color: Theme.lip(color)
                            border.width: Math.max(1, ob.u * 0.05)
                        }
                    }
                    Repeater {
                        model: [[0.25, 0.3], [0.62, 0.42], [0.45, 0.12], [0.8, 0.62]]
                        Rectangle {
                            x: modelData[0] * ob.width
                            y: modelData[1] * ob.height
                            width: ob.u * 0.2; height: width; radius: width / 2
                            color: Theme.accent(index % 2 ? 0 : 5)
                        }
                    }
                }

                // puddle: a flat pool with a shine
                Rectangle {
                    visible: ob.kind === "puddle"
                    width: parent.width
                    height: parent.height
                    y: parent.height * 0.3
                    radius: height / 2
                    color: board.water
                    border.color: Theme.lip(board.water)
                    border.width: Math.max(1, ob.u * 0.05)
                    Rectangle {
                        x: parent.width * 0.2; y: parent.height * 0.25
                        width: parent.width * 0.3; height: parent.height * 0.25
                        radius: height / 2
                        color: Theme.alpha(Theme.surface, 0.7)
                    }
                }

                // log: lying on its side, rings at the cut end
                Item {
                    visible: ob.kind === "log"
                    anchors.fill: parent
                    Rectangle {
                        anchors.fill: parent
                        radius: height / 2
                        color: board.wood
                        border.color: Theme.lip(board.wood)
                        border.width: Math.max(1, ob.u * 0.05)
                    }
                    Rectangle {
                        x: parent.width - parent.height * 0.85
                        width: parent.height * 0.85; height: parent.height
                        radius: width / 2
                        color: Qt.tint(board.wood, Theme.alpha(Theme.accent(1), 0.45))
                        border.color: Theme.lip(board.wood)
                        border.width: Math.max(1, ob.u * 0.05)
                        Rectangle {
                            anchors.centerIn: parent
                            width: parent.width * 0.45; height: parent.height * 0.45
                            radius: width / 2
                            color: "transparent"
                            border.color: Theme.lip(board.wood)
                            border.width: Math.max(1, ob.u * 0.04)
                        }
                    }
                    Rectangle {
                        x: parent.width * 0.3; y: -ob.u * 0.25
                        width: ob.u * 0.14; height: ob.u * 0.35
                        radius: width / 2
                        color: Theme.leaf
                        rotation: 20
                    }
                }

                // fence: three pickets and two rails
                Item {
                    visible: ob.kind === "fence"
                    anchors.fill: parent
                    readonly property color paint: Theme.accent(0)
                    Repeater {
                        model: 2
                        Rectangle {
                            x: -ob.u * 0.1
                            y: ob.height * (index === 0 ? 0.3 : 0.65)
                            width: ob.width + ob.u * 0.2
                            height: ob.u * 0.22
                            radius: height / 2
                            color: Qt.darker(parent.paint, 1.12)
                            border.color: Theme.lip(parent.paint)
                            border.width: Math.max(1, ob.u * 0.04)
                        }
                    }
                    Repeater {
                        model: 3
                        Rectangle {
                            x: index * (ob.width - width) / 2
                            width: ob.u * 0.32
                            height: ob.height
                            radius: width / 2
                            color: parent.paint
                            border.color: Theme.lip(parent.paint)
                            border.width: Math.max(1, ob.u * 0.05)
                        }
                    }
                }

                // branch: hangs down from above, with a leafy end
                Item {
                    visible: ob.kind === "branch"
                    anchors.fill: parent
                    Rectangle {
                        x: parent.width * 0.42
                        width: ob.u * 0.4
                        height: parent.height - ob.u * 0.5
                        radius: width / 2
                        color: board.wood
                        border.color: Theme.lip(board.wood)
                        border.width: Math.max(1, ob.u * 0.05)
                    }
                    Repeater {
                        model: [[0.0, 0.55, 0.55], [0.32, 0.75, 0.6], [0.6, 0.5, 0.5], [0.2, 0.35, 0.45]]
                        Rectangle {
                            width: modelData[2] * ob.width
                            height: width * 0.9
                            x: modelData[0] * ob.width
                            y: ob.height - ob.u * 1.25 + modelData[1] * ob.u - height / 2
                            radius: width / 2
                            color: Qt.darker(Theme.leaf, Theme.dark ? 1.05 : 1.12)
                            border.color: Theme.lip(Theme.leaf)
                            border.width: Math.max(1, ob.u * 0.05)
                        }
                    }
                }
            }
        }

        // stars to catch
        Repeater {
            model: act.stars
            ShapeItem {
                id: star
                required property var modelData
                required property int index
                readonly property bool got: { act.rev; return modelData.got }
                kind: "star"
                color: Theme.accent(1)
                depth: board.u * 0.06
                width: board.u * 0.9
                height: width
                x: board.sx(modelData.at) - width / 2
                y: board.groundY - modelData.y * board.u - height / 2 - (got ? board.u * 1.2 : 0)
                visible: x < board.width + board.u && x + width > -board.u
                // as a layer, so the board's clip holds (moving Shapes can
                // otherwise paint past it)
                layer.enabled: visible
                opacity: got ? 0 : 1
                scale: got ? 1.6 : 1
                rotation: 8 * Math.sin(act.now * 3 + index)
                Behavior on y { NumberAnimation { duration: 350; easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { duration: 350 } }
                Behavior on scale { NumberAnimation { duration: 350 } }
            }
        }

        // Sparkle herself
        Unicorn {
            id: sparkle
            u: board.u
            x: board.heroX - 1.65 * u
            y: board.groundY - height
            phase: act.dist / act.stride * Math.PI * 2
            air: act.air
            liftPx: act.jumpY * u
            hurt: act.hurt && Math.floor(act.now * 8) % 2 === 0

            function shake() { stumble.restart() }
            SequentialAnimation {
                id: stumble
                NumberAnimation { target: sparkle; property: "rotation"; to: -8; duration: 90; easing.type: Easing.OutQuad }
                NumberAnimation { target: sparkle; property: "rotation"; to: 4; duration: 140 }
                NumberAnimation { target: sparkle; property: "rotation"; to: 0; duration: 160 }
            }
        }

        // tap anywhere to jump
        MouseArea {
            anchors.fill: parent
            onPressed: act.jump()
        }

        // how far to the rainbow
        Item {
            id: progress
            x: board.width * 0.3
            y: board.u * 0.45
            width: board.width * 0.4
            height: board.u * 0.5
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: parent.height * 0.4
                radius: height / 2
                color: Theme.alpha(Theme.ink, 0.12)
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(height, parent.width * Math.min(1, act.dist / act.runLength))
                height: parent.height * 0.4
                radius: height / 2
                color: act.accent
            }
            Rectangle {
                x: parent.width * Math.min(1, act.dist / act.runLength) - width / 2
                anchors.verticalCenter: parent.verticalCenter
                width: parent.height
                height: width
                radius: width / 2
                color: Theme.surface
                border.color: act.accent
                border.width: Math.max(2, board.u * 0.08)
            }
            // a little rainbow at the end
            Item {
                x: parent.width + board.u * 0.2
                y: parent.height * 0.5 - height
                width: board.u * 1.0
                height: width / 2
                clip: true
                Repeater {
                    model: 3
                    Rectangle {
                        x: index * board.u * 0.13
                        y: index * board.u * 0.13
                        width: board.u * 1.0 - 2 * x
                        height: width
                        radius: width / 2
                        color: "transparent"
                        border.color: Theme.accent(index * 2)
                        border.width: board.u * 0.13
                    }
                }
            }
        }

        // stars caught in this level
        Row {
            x: board.u * 0.4
            y: board.u * 0.3
            spacing: board.u * 0.15
            visible: act.stars.length > 0 || act.levelStars > 0
            ShapeItem {
                kind: "star"
                color: Theme.accent(1)
                depth: board.u * 0.05
                width: board.u * 0.75
                height: width
            }
            Text {
                text: act.levelStars
                font.family: Theme.font
                font.bold: true
                font.pixelSize: board.u * 0.6
                color: Theme.ink
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
}
