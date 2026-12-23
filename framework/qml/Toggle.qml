import QtQuick
import ClickLearn

// A big on/off switch with a label.
Item {
    id: toggle

    property string text
    property string icon
    property bool checked
    signal toggled(bool on)

    implicitHeight: Theme.px(64)
    implicitWidth: Theme.px(360)

    Icon {
        id: ico
        visible: toggle.icon !== ""
        anchors.verticalCenter: parent.verticalCenter
        name: toggle.icon
        size: toggle.height * 0.48
        color: Theme.ink
    }
    Text {
        anchors.left: ico.visible ? ico.right : parent.left
        anchors.leftMargin: ico.visible ? toggle.height * 0.25 : 0
        anchors.verticalCenter: parent.verticalCenter
        text: toggle.text
        color: Theme.ink
        font.family: Theme.font
        font.pixelSize: toggle.height * 0.36
        font.bold: true
    }

    Rectangle {
        id: track
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        height: toggle.height * 0.62
        width: height * 1.8
        radius: height / 2
        color: toggle.checked ? Theme.good : Theme.line
        Behavior on color { ColorAnimation { duration: Theme.fast } }
        Rectangle {
            width: parent.height - 8
            height: width
            radius: width / 2
            y: 4
            x: toggle.checked ? parent.width - width - 4 : 4
            color: "white"
            Behavior on x { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutQuad } }
        }
    }

    TapHandler {
        gesturePolicy: TapHandler.ReleaseWithinBounds  // claim the press, like ChunkyButton
        onTapped: {
            Sfx.play("click")
            toggle.toggled(!toggle.checked)
        }
    }
    HoverHandler { cursorShape: Qt.PointingHandCursor }
}
