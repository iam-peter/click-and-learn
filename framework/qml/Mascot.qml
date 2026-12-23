import QtQuick
import QtQuick.Shapes
import ClickLearn

// Pip, the seed. A friendly face for menus, help and celebrations.
Item {
    id: pip

    property color color: Theme.accent(1)
    // "happy", "wow", "calm"
    property string mood: "happy"
    property bool idle: true

    implicitWidth: Theme.px(120)
    implicitHeight: implicitWidth * 1.2

    readonly property real u: width / 100

    function cheer() { cheerAnim.restart() }

    Item {
        id: figure
        width: parent.width
        height: parent.height
        transformOrigin: Item.Bottom

        // stem and leaf
        Rectangle {
            x: 48 * pip.u; y: 6 * pip.u
            width: 4.5 * pip.u; height: 22 * pip.u
            radius: width / 2
            color: Theme.lip(Theme.leaf)
        }
        ShapeItem {
            kind: "drop"
            color: Theme.leaf
            width: 30 * pip.u; height: 30 * pip.u
            x: 50 * pip.u; y: -4 * pip.u
            rotation: 55
            roundness: 4
        }

        Rectangle {
            id: body
            y: 20 * pip.u
            width: 100 * pip.u
            height: 98 * pip.u
            radius: width * 0.47
            color: pip.color

            // soft belly
            Rectangle {
                width: parent.width * 0.62; height: parent.height * 0.46
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * 0.48
                radius: width / 2
                color: Qt.lighter(pip.color, 1.18)
            }

            Repeater {
                model: 2
                delegate: Item {
                    required property int index
                    x: (index ? 62 : 26) * pip.u
                    y: 34 * pip.u
                    width: 13 * pip.u; height: 15 * pip.u
                    Rectangle {
                        id: eye
                        anchors.fill: parent
                        radius: width / 2
                        color: "#2A2B47"
                        transform: Scale { id: lid; origin.y: eye.height / 2; yScale: 1 }
                        Rectangle {
                            x: parent.width * 0.5; y: parent.height * 0.18
                            width: parent.width * 0.34; height: width; radius: width / 2
                            color: "white"
                        }
                        Connections {
                            target: blink
                            function onTriggered() { blinkAnim.restart() }
                        }
                        SequentialAnimation {
                            id: blinkAnim
                            NumberAnimation { target: lid; property: "yScale"; to: 0.1; duration: 70 }
                            NumberAnimation { target: lid; property: "yScale"; to: 1; duration: 110 }
                        }
                    }
                }
            }

            // cheeks
            Repeater {
                model: 2
                delegate: Rectangle {
                    required property int index
                    x: (index ? 74 : 12) * pip.u
                    y: 52 * pip.u
                    width: 13 * pip.u; height: 8 * pip.u
                    radius: height / 2
                    color: "#FF7E8E"
                    opacity: 0.45
                }
            }

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                visible: pip.mood !== "wow"
                ShapePath {
                    strokeColor: "#2A2B47"
                    strokeWidth: 3.2 * pip.u
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    PathSvg {
                        path: pip.mood === "calm"
                              ? `M ${42 * pip.u} ${60 * pip.u} Q ${50 * pip.u} ${64 * pip.u} ${58 * pip.u} ${60 * pip.u}`
                              : `M ${40 * pip.u} ${58 * pip.u} Q ${50 * pip.u} ${70 * pip.u} ${60 * pip.u} ${58 * pip.u}`
                    }
                }
            }
            Rectangle {
                visible: pip.mood === "wow"
                x: 44 * pip.u; y: 57 * pip.u
                width: 12 * pip.u; height: 13 * pip.u
                radius: width / 2
                color: "#2A2B47"
            }
        }

        SequentialAnimation on scale {
            running: pip.idle && pip.visible
            loops: Animation.Infinite
            NumberAnimation { to: 1.03; duration: 1100; easing.type: Easing.InOutSine }
            NumberAnimation { to: 1.0; duration: 1100; easing.type: Easing.InOutSine }
        }
    }

    Timer {
        id: blink
        // idle: false keeps Pip still, blinks included (e.g. a picture
        // that must not change, as in Spot the Difference)
        running: pip.visible && pip.idle
        repeat: true
        interval: 2600 + Math.random() * 2000
    }

    SequentialAnimation {
        id: cheerAnim
        NumberAnimation { target: figure; property: "y"; to: -pip.height * 0.18; duration: 180; easing.type: Easing.OutQuad }
        NumberAnimation { target: figure; property: "y"; to: 0; duration: 420; easing.type: Easing.OutBounce }
    }
}
