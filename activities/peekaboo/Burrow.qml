import QtQuick
import QtQuick.Shapes
import ClickLearn

// One burrow: a mound of earth with a hole, and a critter that can rise
// out of it. The activity drives `show` (0 hidden .. 1 fully out), `kind`
// and `mood`; a press anywhere on the burrow emits tapped().
Item {
    id: b

    property real show: 0
    property string kind: "bunny"
    property string mood: "peek"
    property color earth: Qt.tint(Theme.surface, Theme.alpha(Theme.accent(1), 0.45))

    signal tapped()

    // width is set by the activity; everything follows it
    height: width * 1.1
    readonly property real holeY: height - width * 0.2

    function shake() { shakeAnim.restart() }
    function hop() { hopAnim.restart() }

    transform: Translate { id: nudge }

    // mound
    Rectangle {
        width: b.width
        height: b.width * 0.36
        y: b.holeY - height * 0.42
        radius: height / 2
        color: b.earth
        border.color: Theme.lip(b.earth)
        border.width: Math.max(2, b.width * 0.025)
    }
    // the hole
    Rectangle {
        id: hole
        width: b.width * 0.74
        height: b.width * 0.24
        anchors.horizontalCenter: parent.horizontalCenter
        y: b.holeY - height / 2
        radius: height / 2
        color: Qt.darker(b.earth, Theme.dark ? 2.6 : 2.2)
    }

    // the critter, cut off at the middle of the hole
    Item {
        id: opening
        width: b.width
        // a little below the middle: the rim hides the straight edge
        height: b.holeY + hole.height * 0.2
        clip: true
        Critter {
            id: critter
            visible: b.show > 0
            kind: b.kind
            mood: b.mood
            width: b.width * 0.56
            anchors.horizontalCenter: parent.horizontalCenter
            y: b.holeY - b.show * height * 0.9
            transform: Translate { id: hopT }
            // a texture: Shapes inside a clipped, moving item leave stale
            // copies outside the clip otherwise
            layer.enabled: visible
            layer.smooth: true
        }
    }

    // front rim of the hole, over the critter's cut edge
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: Theme.lip(b.earth)
            strokeWidth: Math.max(3, b.width * 0.04)
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathSvg {
                path: {
                    const l = hole.x, r = hole.x + hole.width, y = b.holeY
                    return `M ${l} ${y} Q ${b.width / 2} ${y + hole.height * 1.02} ${r} ${y}`
                }
            }
        }
    }

    SequentialAnimation {
        id: shakeAnim
        NumberAnimation { target: nudge; property: "x"; to: b.width * 0.05; duration: 50 }
        NumberAnimation { target: nudge; property: "x"; to: -b.width * 0.05; duration: 90 }
        NumberAnimation { target: nudge; property: "x"; to: 0; duration: 60 }
    }
    SequentialAnimation {
        id: hopAnim
        NumberAnimation { target: hopT; property: "y"; to: -b.width * 0.08; duration: 110; easing.type: Easing.OutQuad }
        NumberAnimation { target: hopT; property: "y"; to: 0; duration: 220; easing.type: Easing.OutBounce }
    }

    TapHandler {
        // react on press, like the bubbles: quicker for small fingers
        onPressedChanged: if (pressed) b.tapped()
    }
}
