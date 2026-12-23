import QtQuick
import ClickLearn

ChunkyButton {
    id: card

    property var info: ({})
    readonly property color accent: info.accent || Theme.accent(0)
    readonly property int best: { Progress.revision; return Progress.bestLevel(info.id) }
    readonly property int levels: info.levelCount || 1

    radius: Theme.px(28)
    depth: Theme.px(7)
    color: Theme.surface

    Rectangle {
        id: art
        x: parent.width * 0.08
        y: x
        width: parent.width - 2 * x
        height: parent.height * 0.56
        radius: Theme.px(22)
        color: card.accent

        Image {
            anchors.centerIn: parent
            width: Math.min(parent.width, parent.height) * 0.78
            height: width
            sourceSize: Qt.size(width * 2, height * 2)
            source: card.info.icon || ""
            fillMode: Image.PreserveAspectFit
            scale: card.hovered ? 1.07 : 1
            rotation: card.hovered ? -3 : 0
            Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
            Behavior on rotation { NumberAnimation { duration: 200 } }
        }
    }

    Text {
        id: title
        anchors.top: art.bottom
        anchors.topMargin: card.height * 0.04
        x: art.x
        width: art.width
        text: card.info.title || ""
        color: Theme.ink
        font.family: Theme.font
        font.pixelSize: Theme.px(24)
        font.bold: true
        elide: Text.ElideRight
    }

    Row {
        anchors.top: title.bottom
        anchors.topMargin: card.height * 0.02
        x: art.x
        spacing: Theme.px(4)
        Repeater {
            model: card.levels
            delegate: Icon {
                required property int index
                name: "star"
                size: Theme.px(card.levels > 6 ? 16 : 20)
                stroke: 2
                color: index < card.best ? Theme.accent(1) : Theme.line
            }
        }
    }
}
