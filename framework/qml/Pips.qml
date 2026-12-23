import QtQuick
import ClickLearn

// Round progress: a row of pips, or a bar when there are many rounds.
Item {
    id: pips

    property int count: 5
    property int done: 0
    property color color: Theme.accent(2)
    readonly property bool asBar: count > 10

    implicitHeight: Theme.px(22)
    implicitWidth: asBar ? Theme.px(200) : row.implicitWidth

    Row {
        id: row
        visible: !pips.asBar
        anchors.verticalCenter: parent.verticalCenter
        spacing: pips.height * 0.35
        Repeater {
            model: pips.asBar ? 0 : pips.count
            delegate: Rectangle {
                required property int index
                readonly property bool lit: index < pips.done
                width: pips.height
                height: width
                radius: width / 2
                color: lit ? pips.color : Theme.line
                scale: lit ? 1 : 0.7
                Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutBack } }
                Behavior on color { ColorAnimation { duration: 200 } }
            }
        }
    }

    Rectangle {
        visible: pips.asBar
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: pips.height * 0.8
        radius: height / 2
        color: Theme.line
        Rectangle {
            width: Math.max(height, parent.width * pips.done / Math.max(1, pips.count))
            height: parent.height
            radius: height / 2
            color: pips.color
            visible: pips.done > 0
            Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
        }
    }
}
