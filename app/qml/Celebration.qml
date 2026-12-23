import QtQuick
import ClickLearn

// Shown when a level is finished.
Item {
    id: cel

    property color accent: Theme.accent(1)
    property bool shown: false
    property bool finale: false
    property int level: 1

    signal nextRequested()
    signal replayRequested()
    signal homeRequested()

    function show(lvl, isLast) {
        level = lvl
        finale = isLast
        shown = true
        Sfx.play("levelup")
        confetti.rain()
        pip.cheer()
        autoNext.restart()
    }
    function hide() {
        shown = false
        autoNext.stop()
    }

    visible: opacity > 0
    opacity: shown ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Theme.medium } }

    // Swallow input so nothing behind the celebration reacts.
    onShownChanged: if (shown) forceActiveFocus()
    Keys.onPressed: (event) => event.accepted = true

    Rectangle {
        anchors.fill: parent
        color: Theme.alpha(Theme.bg, 0.82)
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onWheel: (wheel) => wheel.accepted = true
        }
    }

    Confetti {
        id: confetti
        anchors.fill: parent
    }

    Column {
        anchors.centerIn: parent
        spacing: Theme.px(24)
        scale: cel.shown ? 1 : 0.6
        Behavior on scale { NumberAnimation { duration: 450; easing.type: Easing.OutBack } }

        Mascot {
            id: pip
            anchors.horizontalCenter: parent.horizontalCenter
            width: Theme.px(150)
            height: width * 1.2
            mood: "wow"
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: cel.finale ? "You did it all!" : "Level " + cel.level + " done!"
            color: Theme.ink
            font.family: Theme.font
            font.pixelSize: Theme.px(56)
            font.bold: true
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.px(20)
            ChunkyButton {
                width: Theme.px(90); height: width
                icon: "restart"
                onClicked: cel.replayRequested()
            }
            ChunkyButton {
                width: Theme.px(90); height: width
                icon: cel.finale ? "home" : "play"
                color: cel.accent
                onClicked: cel.finale ? cel.homeRequested() : cel.nextRequested()
                // progress ring for the auto-advance
                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: parent.height * 0.12
                    anchors.horizontalCenter: parent.horizontalCenter
                    height: Theme.px(5)
                    radius: height / 2
                    width: (parent.width * 0.6) * autoNext.progress
                    color: Theme.on(cel.accent)
                    opacity: 0.6
                    visible: !cel.finale
                }
            }
        }
    }

    // Move on by itself after a while, so small kids aren't stuck.
    Timer {
        id: autoNext
        property real progress: 0
        interval: 60
        repeat: true
        onRunningChanged: if (running) progress = 0
        onTriggered: {
            if (cel.finale) { stop(); return }
            progress += interval / 6000
            if (progress >= 1) {
                stop()
                cel.nextRequested()
            }
        }
    }
}
