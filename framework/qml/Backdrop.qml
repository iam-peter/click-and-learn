import QtQuick
import QtQuick.Shapes
import ClickLearn

// Paper-cut background: a soft sky, two rolling hills and a few floating
// shapes. `tint` lets an activity colour the hills.
Item {
    id: bd

    property color tint: Theme.bgDeep
    property bool shapes: true

    Rectangle {
        anchors.fill: parent
        color: Theme.bg
        Behavior on color { ColorAnimation { duration: Theme.slow } }
    }

    Repeater {
        model: bd.shapes ? 5 : 0
        delegate: ShapeItem {
            required property int index
            readonly property var spots: [[0.07, 0.16, 0.07], [0.9, 0.12, 0.05], [0.8, 0.42, 0.035],
                                          [0.16, 0.5, 0.03], [0.55, 0.08, 0.025]]
            kind: ["circle", "star", "heart", "triangle", "circle"][index]
            color: Theme.accent(index)
            opacity: Theme.dark ? 0.18 : 0.14
            width: bd.width * spots[index][2]
            height: width
            x: bd.width * spots[index][0]
            y: bd.height * spots[index][1]
            SequentialAnimation on y {
                loops: Animation.Infinite
                running: bd.visible
                NumberAnimation { to: bd.height * spots[index][1] - 10; duration: 3000 + index * 700; easing.type: Easing.InOutSine }
                NumberAnimation { to: bd.height * spots[index][1]; duration: 3000 + index * 700; easing.type: Easing.InOutSine }
            }
        }
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        readonly property real w: width
        readonly property real h: height

        ShapePath {
            strokeColor: "transparent"
            fillColor: Qt.tint(bd.tint, Theme.dark ? "#10FFFFFF" : "#0A000000")
            PathSvg {
                path: `M 0 ${bd.height * 0.82} C ${bd.width * 0.25} ${bd.height * 0.72} ${bd.width * 0.45} ${bd.height * 0.9} ${bd.width * 0.7} ${bd.height * 0.8} S ${bd.width} ${bd.height * 0.76} ${bd.width} ${bd.height * 0.76} L ${bd.width} ${bd.height} L 0 ${bd.height} Z`
            }
        }
        ShapePath {
            strokeColor: "transparent"
            fillColor: bd.tint
            PathSvg {
                path: `M 0 ${bd.height * 0.9} C ${bd.width * 0.3} ${bd.height * 0.84} ${bd.width * 0.6} ${bd.height * 0.97} ${bd.width} ${bd.height * 0.87} L ${bd.width} ${bd.height} L 0 ${bd.height} Z`
            }
        }
    }
}
