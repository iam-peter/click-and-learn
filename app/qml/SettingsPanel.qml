import QtQuick
import Sprout

Panel {
    id: settings

    Column {
        width: parent.width
        spacing: Theme.px(14)

        Text {
            text: "Settings"
            color: Theme.ink
            font.family: Theme.font
            font.pixelSize: Theme.px(38)
            font.bold: true
        }

        Toggle {
            width: parent.width
            visible: Features.sound
            icon: "speaker"
            text: "Sounds"
            checked: Prefs.sound
            onToggled: (on) => Prefs.sound = on
        }
        Toggle {
            width: parent.width
            visible: Features.speech
            icon: "help"
            text: "Voice"
            checked: Prefs.voice
            onToggled: (on) => Prefs.voice = on
        }
        Toggle {
            width: parent.width
            icon: "moon"
            text: "Night colours"
            checked: Theme.name === "dusk"
            onToggled: (on) => Prefs.theme = on ? "dusk" : "meadow"
        }
        Toggle {
            width: parent.width
            visible: !Features.web
            icon: "expand"
            text: "Full screen"
            checked: Prefs.fullscreen
            onToggled: (on) => Prefs.fullscreen = on
        }

        // Grown-ups only: press and hold to wipe progress.
        Item {
            width: parent.width
            height: Theme.px(72)

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Hold to reset stars"
                color: Theme.inkSoft
                font.family: Theme.font
                font.pixelSize: Theme.px(22)
            }
            ChunkyButton {
                id: reset
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.px(150); height: Theme.px(60)
                color: Theme.surfaceAlt
                clickSound: false
                property real hold: 0
                Rectangle {
                    width: parent.width * reset.hold
                    height: parent.height
                    radius: parent.radius
                    color: Theme.alpha(Theme.bad, 0.35)
                }
                Text {
                    anchors.centerIn: parent
                    text: reset.hold >= 1 ? "Done" : "Reset"
                    color: Theme.ink
                    font.family: Theme.font
                    font.pixelSize: Theme.px(22)
                    font.bold: true
                }
                NumberAnimation on hold {
                    id: holdAnim
                    running: reset.down && reset.hold < 1
                    to: 1
                    duration: 2000
                    onFinished: if (reset.hold >= 1) { Progress.resetAll(); Sfx.play("plop") }
                }
                onDownChanged: if (!down && hold < 1) hold = 0
            }
        }

        ChunkyButton {
            anchors.right: parent.right
            width: Theme.px(160); height: Theme.px(64)
            color: Theme.good
            text: "Done"
            fontSize: Theme.px(28)
            onClicked: settings.close()
        }
    }
    onShownChanged: if (shown) reset.hold = 0
}
