import QtQuick
import Sprout

// Hosts one activity: top bar, level switching, help, celebration.
FocusScope {
    id: page

    property var info: null
    property int level: 1
    readonly property var activity: loader.item
    readonly property bool active: info !== null
    readonly property color accent: info ? (info.accent || Theme.accent(0)) : Theme.accent(0)

    signal homeRequested()

    visible: opacity > 0
    opacity: active ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Theme.medium } }

    function open(manifest, startLevel) {
        info = manifest
        level = startLevel
        celebration.hide()
        help.close()
        loader.setSource(manifest.source, { manifest: manifest })
    }

    function close() {
        Speech.stop()
        loader.source = ""
        info = null
    }

    function startLevel(n) {
        level = Math.max(1, Math.min(n, levelCount()))
        celebration.hide()
        if (activity) {
            activity.startLevel(level)
            activity.forceActiveFocus()
        }
        const hint = activity ? activity.param("hint", "") : ""
        if (hint !== "")
            toast.show(hint)
    }

    function levelCount() { return info ? info.levelCount : 1 }

    function onLevelCompleted() {
        Progress.completeLevel(info.id, level)
        celebration.show(level, level >= levelCount())
    }

    // ---- top bar
    Item {
        id: bar
        width: parent.width
        height: Theme.px(96)
        z: 10

        readonly property real btn: Theme.px(64)

        Row {
            anchors.left: parent.left
            anchors.leftMargin: Theme.px(24)
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.px(16)

            ChunkyButton {
                width: bar.btn; height: bar.btn
                icon: "home"
                onClicked: page.homeRequested()
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: page.info ? page.info.title : ""
                color: Theme.ink
                font.family: Theme.font
                font.pixelSize: Theme.px(30)
                font.bold: true
            }
        }

        // level switcher
        Row {
            anchors.centerIn: parent
            spacing: Theme.px(10)
            visible: page.levelCount() > 1

            ChunkyButton {
                width: bar.btn * 0.8; height: width
                icon: "left"
                enabled: page.level > 1
                onClicked: page.startLevel(page.level - 1)
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: levelText.implicitWidth + Theme.px(36)
                height: bar.btn * 0.8
                radius: height / 2
                color: page.accent
                Text {
                    id: levelText
                    anchors.centerIn: parent
                    text: "Level " + page.level
                    color: Theme.on(page.accent)
                    font.family: Theme.font
                    font.pixelSize: Theme.px(24)
                    font.bold: true
                }
            }
            ChunkyButton {
                width: bar.btn * 0.8; height: width
                icon: "right"
                enabled: page.level < page.levelCount()
                onClicked: page.startLevel(page.level + 1)
            }
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: Theme.px(24)
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.px(16)

            Pips {
                anchors.verticalCenter: parent.verticalCenter
                height: Theme.px(18)
                count: page.activity ? page.activity.roundsPerLevel : 0
                done: page.activity ? page.activity.round : 0
                color: page.accent
            }
            ChunkyButton {
                width: bar.btn; height: bar.btn
                icon: "restart"
                onClicked: page.startLevel(page.level)
            }
            ChunkyButton {
                width: bar.btn; height: bar.btn
                icon: "help"
                onClicked: help.open(page.info)
            }
        }
    }

    // ---- the activity
    Loader {
        id: loader
        anchors.top: bar.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Theme.px(16)
        anchors.topMargin: 0
        asynchronous: false
        onLoaded: {
            item.levelCompleted.connect(page.onLevelCompleted)
            page.startLevel(page.level)
        }
        onStatusChanged: if (status === Loader.Error) console.warn("Could not load", source)
    }

    Text {
        anchors.centerIn: loader
        visible: loader.status === Loader.Error
        text: "This activity could not be loaded."
        color: Theme.inkSoft
        font.family: Theme.font
        font.pixelSize: Theme.px(28)
    }

    // ---- level hint toast
    Rectangle {
        id: toast
        anchors.horizontalCenter: parent.horizontalCenter
        y: bar.height + Theme.px(8)
        z: 20
        width: toastText.implicitWidth + Theme.px(48)
        height: Theme.px(56)
        radius: height / 2
        color: Theme.ink
        opacity: 0
        visible: opacity > 0
        function show(text) {
            toastText.text = text
            toastAnim.restart()
            // UI hints are in the app's language, not the level's
            if (Prefs.voice) Speech.say(text)
        }
        Text {
            id: toastText
            anchors.centerIn: parent
            color: Theme.bg
            font.family: Theme.font
            font.pixelSize: Theme.px(24)
            font.bold: true
        }
        SequentialAnimation {
            id: toastAnim
            NumberAnimation { target: toast; property: "opacity"; to: 1; duration: 200 }
            PauseAnimation { duration: 2600 }
            NumberAnimation { target: toast; property: "opacity"; to: 0; duration: 400 }
        }
    }

    Celebration {
        id: celebration
        anchors.fill: parent
        z: 30
        accent: page.accent
        onNextRequested: page.startLevel(page.level + 1)
        onReplayRequested: page.startLevel(page.level)
        onHomeRequested: page.homeRequested()
    }

    HelpPanel {
        id: help
        anchors.fill: parent
        z: 40
        onClosed: if (page.activity) page.activity.forceActiveFocus()
    }

    Keys.onEscapePressed: {
        if (help.shown) help.close()
        else page.homeRequested()
    }
}
