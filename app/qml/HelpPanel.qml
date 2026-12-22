import QtQuick
import Sprout

Panel {
    id: help

    property var info: null

    function open(manifest) {
        info = manifest
        shown = true
        if (Prefs.voice && manifest)
            Speech.say(manifest.instructions || manifest.description || "")
    }

    Column {
        width: parent.width
        spacing: Theme.px(20)

        Row {
            spacing: Theme.px(20)
            Mascot {
                width: Theme.px(90)
                height: width * 1.2
                mood: "wow"
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: help.info ? help.info.title : ""
                color: Theme.ink
                font.family: Theme.font
                font.pixelSize: Theme.px(38)
                font.bold: true
            }
        }
        Text {
            width: parent.width
            text: help.info ? (help.info.instructions || help.info.description || "") : ""
            color: Theme.ink
            wrapMode: Text.WordWrap
            font.family: Theme.font
            font.pixelSize: Theme.px(26)
            lineHeight: 1.15
        }
        Text {
            width: parent.width
            visible: text !== ""
            text: help.info && help.info.skills ? "Practises: " + help.info.skills.join(", ") : ""
            color: Theme.inkSoft
            wrapMode: Text.WordWrap
            font.family: Theme.font
            font.pixelSize: Theme.px(18)
        }
        Row {
            anchors.right: parent.right
            spacing: Theme.px(16)
            ChunkyButton {
                width: Theme.px(64); height: width
                icon: "speaker"
                visible: Prefs.voice && Features.speech
                onClicked: Speech.say(help.info.instructions || help.info.description || "")
            }
            ChunkyButton {
                width: Theme.px(160); height: Theme.px(64)
                color: Theme.good
                text: "OK"
                fontSize: Theme.px(28)
                onClicked: help.close()
            }
        }
    }
}
