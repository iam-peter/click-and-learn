import QtQuick
import QtQuick.Shapes
import ClickLearn

// One treat, drawn on a 100x100 grid: carrot, acorn, berry or apple.
Item {
    id: treat

    property string kind: "carrot"

    readonly property color orange: Qt.tint(Theme.accent(1), Theme.alpha(Theme.accent(0), 0.55))
    readonly property color brown: Qt.darker(Theme.accent(1), 1.7)
    readonly property color cap: Qt.darker(Theme.accent(1), 2.5)

    // A filled path on the 100x100 grid with a darker paper-cut edge.
    component Part: Shape {
        property color tint
        property string d
        property real edge: 4
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: tint
            strokeColor: Theme.lip(tint)
            strokeWidth: edge * treat.width / 100
            joinStyle: ShapePath.RoundJoin
            capStyle: ShapePath.RoundCap
            scale: Qt.size(treat.width / 100, treat.height / 100)
            PathSvg { path: d }
        }
    }

    // carrot
    Item {
        anchors.fill: parent
        visible: treat.kind === "carrot"
        Part { tint: Theme.leaf; d: "M50 34 C38 22 30 12 34 4 C44 6 50 18 50 34 Z" }
        Part { tint: Theme.leaf; d: "M50 34 C62 22 70 12 66 4 C56 6 50 18 50 34 Z" }
        Part { tint: Theme.leaf; d: "M50 34 C46 20 46 8 50 2 C54 8 54 20 50 34 Z" }
        Part { tint: treat.orange; d: "M28 34 Q50 26 72 34 Q70 50 54 94 Q50 100 46 94 Q30 50 28 34 Z" }
        Part { tint: Theme.lip(treat.orange); edge: 3; d: "M38 48 L50 46 M42 64 L54 62 M45 78 L52 77" }
    }

    // acorn
    Item {
        anchors.fill: parent
        visible: treat.kind === "acorn"
        Part { tint: treat.brown; d: "M24 46 Q22 86 50 96 Q78 86 76 46 Z" }
        Part { tint: treat.cap; d: "M14 50 Q14 20 50 18 Q86 20 86 50 Q50 58 14 50 Z" }
        Part { tint: treat.cap; d: "M47 20 Q46 10 52 4 L56 7 Q52 12 53 20 Z" }
        Rectangle {
            x: treat.width * 0.34; y: treat.height * 0.62
            width: treat.width * 0.1; height: treat.height * 0.16
            radius: width / 2
            color: Theme.alpha("white", 0.35)
        }
    }

    // berries
    Item {
        anchors.fill: parent
        visible: treat.kind === "berry"
        Part { tint: Theme.leaf; d: "M50 30 C40 10 56 2 70 6 C70 20 62 28 50 30 Z" }
        Part { tint: Theme.accent(4); d: "M30 34 A20 20 0 1 1 29.99 34 Z" }
        Part { tint: Theme.accent(4); d: "M70 34 A20 20 0 1 1 69.99 34 Z" }
        Part { tint: Theme.accent(4); d: "M50 58 A20 20 0 1 1 49.99 58 Z" }
        Repeater {
            model: [[24, 40], [64, 40], [44, 64]]
            delegate: Rectangle {
                required property var modelData
                x: treat.width * modelData[0] / 100; y: treat.height * modelData[1] / 100
                width: treat.width * 0.08; height: width; radius: width / 2
                color: Theme.alpha("white", 0.55)
            }
        }
    }

    // apple
    Item {
        anchors.fill: parent
        visible: treat.kind === "apple"
        Part { tint: Theme.lip(Theme.leaf); edge: 2; d: "M48 28 Q46 14 54 6 L58 9 Q52 16 53 28 Z" }
        Part { tint: Theme.leaf; d: "M55 20 C60 6 76 4 84 10 C78 22 66 24 55 20 Z" }
        Part { tint: Theme.accent(0); d: "M50 30 C40 20 10 22 10 54 C10 80 32 98 50 90 C68 98 90 80 90 54 C90 22 60 20 50 30 Z" }
        Rectangle {
            x: treat.width * 0.22; y: treat.height * 0.42
            width: treat.width * 0.11; height: treat.height * 0.2
            radius: width / 2
            rotation: 15
            color: Theme.alpha("white", 0.45)
        }
    }
}
