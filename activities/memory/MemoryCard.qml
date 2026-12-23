import QtQuick
import ClickLearn

// A card that flips around its vertical axis.
Item {
    id: card

    property var face: ({})
    property color back: Theme.accent(5)
    property bool faceUp: false
    property bool matched: false

    signal tapped()

    readonly property bool showingFront: flipAngle > 90
    property real flipAngle: faceUp ? 180 : 0
    Behavior on flipAngle { NumberAnimation { duration: 320; easing.type: Easing.InOutQuad } }

    transform: Rotation {
        origin.x: card.width / 2
        origin.y: card.height / 2
        axis { x: 0; y: 1; z: 0 }
        angle: card.flipAngle
    }

    // lip
    Rectangle {
        anchors.fill: parent
        anchors.topMargin: card.height * 0.05
        radius: card.width * 0.16
        color: Theme.lip(card.showingFront ? Theme.surface : card.back)
    }

    // back
    Rectangle {
        visible: !card.showingFront
        width: parent.width
        height: parent.height * 0.95
        radius: card.width * 0.16
        color: card.back
        Repeater {
            model: 4
            delegate: Rectangle {
                required property int index
                width: card.width * 0.14
                height: width
                radius: width / 2
                color: "white"
                opacity: 0.35
                x: card.width * (index % 2 ? 0.62 : 0.24)
                y: card.height * (index < 2 ? 0.25 : 0.55)
            }
        }
        ShapeItem {
            anchors.centerIn: parent
            width: card.width * 0.3
            height: width
            kind: "heart"
            color: "white"
            opacity: 0.85
        }
    }

    // front (mirrored so it reads correctly after the flip)
    Rectangle {
        visible: card.showingFront
        width: parent.width
        height: parent.height * 0.95
        radius: card.width * 0.16
        color: card.matched ? Qt.tint(Theme.surface, Theme.alpha(card.face.color, 0.18)) : Theme.surface
        transform: Scale { origin.x: card.width / 2; xScale: -1 }

        ShapeItem {
            visible: !!card.face.shape
            anchors.centerIn: parent
            width: card.width * 0.66
            height: width
            kind: card.face.shape || "circle"
            color: card.face.color || Theme.accent(0)
            depth: width * 0.05
        }
        Text {
            visible: !!card.face.text
            anchors.centerIn: parent
            text: card.face.text || ""
            color: card.face.color || Theme.ink
            font.family: Theme.fontNamed(card.face.font || "print")
            font.pixelSize: card.width * ((card.face.text || "").length > 2 ? 0.3 : 0.5) * Theme.fontScale(card.face.font || "print")
            font.bold: !card.face.font
        }
        Dots {
            visible: !!card.face.dots
            anchors.centerIn: parent
            width: card.width * 0.78
            height: width
            count: card.face.dots || 0
            color: card.face.color || Theme.accent(0)
        }
    }

    TapHandler {
        enabled: !card.faceUp
        onTapped: card.tapped()
    }
    HoverHandler { cursorShape: card.faceUp ? Qt.ArrowCursor : Qt.PointingHandCursor }
}
