import QtQuick
import ClickLearn

// Modal sheet: dims the screen and pops a rounded card in the middle.
Item {
    id: panel

    property bool shown: false
    property real cardWidth: Math.min(width * 0.86, Theme.px(640))
    property real cardHeight: Math.min(height * 0.86, content.childrenRect.height + Theme.px(80))
    property bool dismissable: true
    default property alias content: content.data

    signal closed()

    function open() { shown = true }
    function close() {
        if (!shown)
            return
        shown = false
        closed()
    }

    visible: opacity > 0
    opacity: shown ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Theme.fast } }

    // Modal: keys go to the panel, not the game behind it.
    onShownChanged: if (shown) forceActiveFocus()
    Keys.onEscapePressed: if (dismissable) close()
    Keys.onPressed: (event) => event.accepted = true

    Rectangle {
        anchors.fill: parent
        color: Theme.dark ? "#B0000000" : "#702A2B47"
        // A MouseArea, not a TapHandler: handlers only watch, so the click
        // also reached whatever lay underneath. This one swallows presses,
        // hover and the wheel.
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onWheel: (wheel) => wheel.accepted = true
            onClicked: if (panel.dismissable) panel.close()
        }
    }

    Item {
        anchors.centerIn: parent
        width: panel.cardWidth
        height: panel.cardHeight
        scale: panel.shown ? 1 : 0.85
        Behavior on scale { NumberAnimation { duration: Theme.medium; easing.type: Easing.OutBack } }

        Rectangle {
            anchors.fill: parent
            anchors.topMargin: Theme.px(8)
            radius: Theme.px(36)
            color: Theme.lip(Theme.surface)
        }
        Rectangle {
            anchors.fill: parent
            anchors.bottomMargin: Theme.px(8)
            radius: Theme.px(36)
            color: Theme.surface
            MouseArea { anchors.fill: parent }  // taps on the card don't close it
        }
        Item {
            id: content
            anchors.fill: parent
            anchors.margins: Theme.px(40)
        }
    }
}
