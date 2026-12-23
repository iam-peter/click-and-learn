import QtQuick
import ClickLearn

// Root type of every activity.
//
// The host sets `manifest` and calls startLevel(n). The activity reacts to
// two signals and reports back through three functions:
//
//   onLevelStarted  - reset per-level state (clear the board, start timers)
//   onRoundStarted  - build the next puzzle
//
//   roundWon(item)  - the puzzle is solved: celebrate, then next round
//   point(item)     - a single score in a continuous game (no pause)
//   miss(item)      - a wrong answer: gentle feedback, no penalty
//
// When `round` reaches `roundsPerLevel`, levelCompleted() fires and the host
// takes over. Level parameters come from the manifest's `levels` array,
// falling back to `defaults`: read them with param("key", fallback).
FocusScope {
    id: activity

    // ---- set by the host
    property var manifest: ({})
    property int level: 1

    // ---- derived
    readonly property int levelCount: Math.max(1, (manifest.levels || []).length)
    readonly property var levelData: (manifest.levels && manifest.levels[level - 1]) || ({})
    property int roundsPerLevel: param("rounds", manifest.roundsPerLevel || 5)
    property int round: 0
    // True while feedback plays; ignore input when set.
    property bool locked: false
    readonly property bool running: visible && !locked
    property color accent: manifest.accent || Theme.accent(0)
    // A layout unit that follows the play area: use it for all sizes.
    readonly property real unit: Math.max(6, Math.min(width / 16, height / 10))
    // Rebuild the current round when the play area is resized. Set this in
    // activities that place things at absolute positions.
    property bool relayoutOnResize: false
    property bool _pending: false

    signal levelStarted()
    signal roundStarted()
    signal levelCompleted()

    function param(key, fallback) {
        if (levelData[key] !== undefined)
            return levelData[key]
        if (manifest.defaults && manifest.defaults[key] !== undefined)
            return manifest.defaults[key]
        return fallback
    }

    function startLevel(n) {
        nextTimer.stop()
        finishTimer.stop()
        level = Math.max(1, Math.min(n, levelCount))
        round = 0
        locked = false
        // Puzzles are laid out from the play area's size: wait for one.
        if (width <= 0 || height <= 0) {
            _pending = true
            return
        }
        levelStarted()
        roundStarted()
    }

    function _sizeChanged() {
        if (width <= 0 || height <= 0)
            return
        if (_pending) {
            _pending = false
            levelStarted()
            roundStarted()
        } else if (relayoutOnResize && !locked) {
            relayout.restart()
        }
    }
    onWidthChanged: _sizeChanged()
    onHeightChanged: _sizeChanged()

    Timer {
        id: relayout
        interval: 250
        onTriggered: if (!activity.locked) activity.roundStarted()
    }

    function roundWon(item) {
        if (locked)
            return
        locked = true
        round++
        Sfx.play("good")
        _burst(item)
        if (round >= roundsPerLevel)
            finishTimer.start()
        else
            nextTimer.start()
    }

    function point(item) {
        if (locked)
            return
        round++
        if (item)
            _burst(item, 4)
        if (round >= roundsPerLevel) {
            locked = true
            finishTimer.start()
        }
    }

    function miss(item) {
        Sfx.play("bad")
        if (item && item.shake)
            item.shake()
    }

    // A little star burst on `item` that doesn't count as a point: for
    // progress inside a round (a sorted sock, a found difference).
    function sparkle(item, count) {
        _burst(item, count || 4)
    }

    function _burst(item, count) {
        let p = Qt.point(width / 2, height / 2)
        if (item && item.mapToItem)
            p = item.mapToItem(activity, item.width / 2, item.height / 2)
        feedback.burst(p.x, p.y, count || 8)
    }

    Timer {
        id: nextTimer
        interval: 1000
        onTriggered: {
            activity.locked = false
            activity.roundStarted()
        }
    }
    Timer {
        id: finishTimer
        interval: 900
        onTriggered: activity.levelCompleted()
    }

    Feedback {
        id: feedback
        anchors.fill: parent
        z: 1000
    }
}
