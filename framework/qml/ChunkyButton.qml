import QtQuick
import ClickLearn

// A tactile, rounded button with a darker lip underneath.
// Shows `text`, an `icon`, or any children you give it.
Item {
    id: btn

    property color color: Theme.surface
    property color textColor: Theme.on(color)
    property string text: ""
    property string icon: ""
    property real fontSize: Math.min(height, width) * 0.45
    property string fontFamily: Theme.font
    property real radius: Math.min(height, width) * 0.26
    property real depth: Math.max(3, Math.min(height, width) * 0.08)
    property bool clickSound: true
    readonly property bool down: tap.pressed
    readonly property bool hovered: hover.hovered
    default property alias content: face.data

    signal clicked()

    implicitWidth: Theme.px(64)
    implicitHeight: Theme.px(64)
    opacity: enabled ? 1 : 0.4

    function shake() { shakeAnim.restart() }
    function bounce() { bounceAnim.restart() }

    transform: Translate { id: nudge }

    Rectangle {
        width: parent.width
        height: parent.height - btn.depth
        y: btn.depth
        radius: btn.radius
        color: Theme.lip(btn.color)
    }

    Rectangle {
        id: face
        width: parent.width
        height: parent.height - btn.depth
        radius: btn.radius
        color: btn.color
        y: btn.down ? btn.depth * 0.75 : (btn.hovered && btn.enabled ? -1.5 : 0)
        Behavior on y { NumberAnimation { duration: 70 } }
        Behavior on color { ColorAnimation { duration: Theme.medium } }

        Text {
            anchors.centerIn: parent
            visible: btn.text !== ""
            text: btn.text
            color: btn.textColor
            font.family: btn.fontFamily
            font.pixelSize: Math.max(8, btn.fontSize)
            font.bold: btn.fontFamily === Theme.font
        }
        Icon {
            anchors.centerIn: parent
            visible: btn.icon !== ""
            name: btn.icon
            size: btn.fontSize * 1.15
            color: btn.textColor
        }
    }

    TapHandler {
        id: tap
        // Claim the press: the default policy only watches it, so the
        // same click also reached whatever lay underneath the button.
        gesturePolicy: TapHandler.ReleaseWithinBounds
        onTapped: {
            if (btn.clickSound)
                Sfx.play("click")
            btn.clicked()
        }
    }
    HoverHandler {
        id: hover
        cursorShape: Qt.PointingHandCursor
    }

    SequentialAnimation {
        id: shakeAnim
        NumberAnimation { target: nudge; property: "x"; to: -btn.width * 0.08; duration: 50 }
        NumberAnimation { target: nudge; property: "x"; to: btn.width * 0.08; duration: 80 }
        NumberAnimation { target: nudge; property: "x"; to: -btn.width * 0.04; duration: 70 }
        NumberAnimation { target: nudge; property: "x"; to: 0; duration: 60 }
    }
    SequentialAnimation {
        id: bounceAnim
        NumberAnimation { target: btn; property: "scale"; to: 1.15; duration: 110; easing.type: Easing.OutQuad }
        NumberAnimation { target: btn; property: "scale"; to: 1.0; duration: 320; easing.type: Easing.OutBack }
    }
}
