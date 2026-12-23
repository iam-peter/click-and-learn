import QtQuick
import ClickLearn

// One of the two pictures: a framed garden of scene objects, with rings
// around the differences found so far. Scene units are 4 x 3; `k` is
// pixels per unit.
Item {
    id: view

    property var objects: []
    property var diffs: []
    property var found: []
    property bool second: false        // the right (or lower) picture

    readonly property real k: scene.height / 3
    readonly property real frame: Math.max(3, height * 0.025)

    signal tapped(real sx, real sy)

    // Ring item of difference i, for star bursts.
    function ring(i) { return rings.itemAt(i) }

    // photo frame with a paper lip
    Rectangle {
        y: view.frame * 0.8
        width: parent.width; height: parent.height
        radius: view.frame
        color: Theme.lip(Theme.surface)
    }
    Rectangle {
        anchors.fill: parent
        radius: view.frame
        color: Theme.surface
    }

    Item {
        id: scene
        anchors.fill: parent
        anchors.margins: view.frame
        clip: true

        readonly property color sky: Qt.tint(Theme.surface, Theme.alpha(Theme.accent(3), Theme.dark ? 0.32 : 0.26))
        readonly property color grass: Qt.tint(Theme.surface, Theme.alpha(Theme.leaf, Theme.dark ? 0.5 : 0.48))
        readonly property color hill: Qt.tint(Theme.surface, Theme.alpha(Theme.leaf, Theme.dark ? 0.34 : 0.3))

        Rectangle { anchors.fill: parent; color: scene.sky }
        // two soft hills behind the horizon
        Rectangle {
            x: -0.8 * view.k; y: 1.05 * view.k
            width: 3.4 * view.k; height: 1.2 * view.k
            radius: height / 2
            color: scene.hill
        }
        Rectangle {
            x: 1.6 * view.k; y: 1.2 * view.k
            width: 3.2 * view.k; height: 1.0 * view.k
            radius: height / 2
            color: scene.hill
        }
        Rectangle {
            y: 1.5 * view.k
            width: parent.width; height: parent.height - y
            color: scene.grass
        }
        Rectangle {
            y: 1.5 * view.k
            width: parent.width; height: Math.max(1, view.k * 0.03)
            color: Theme.lip(scene.grass)
        }

        Repeater {
            model: view.objects
            delegate: SceneObject {
                required property var modelData
                o: modelData
                k: view.k
            }
        }

        Repeater {
            id: rings
            model: view.diffs
            delegate: Item {
                id: ringItem
                required property var modelData
                required property int index
                readonly property var b: view.second ? modelData.ringR : modelData.ringL
                readonly property bool lit: !!view.found[index]
                readonly property real pad: 0.12
                x: (b.x0 - pad) * view.k
                y: (b.y0 - pad) * view.k
                width: (b.x1 - b.x0 + 2 * pad) * view.k
                height: (b.y1 - b.y0 + 2 * pad) * view.k
                visible: lit
                scale: lit ? 1 : 1.6
                Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutBack } }
                readonly property real stroke: Math.max(3, view.k * 0.07)
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: -ringItem.stroke * 0.4
                    radius: Math.min(width, height) / 2
                    color: "transparent"
                    border.width: ringItem.stroke * 1.8
                    border.color: Theme.alpha("#FFFFFF", 0.6)
                }
                Rectangle {
                    anchors.fill: parent
                    radius: Math.min(width, height) / 2
                    color: "transparent"
                    border.width: ringItem.stroke
                    border.color: Theme.bad
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            onPressed: mouse => view.tapped(mouse.x / view.k, mouse.y / view.k)
        }
    }
}
