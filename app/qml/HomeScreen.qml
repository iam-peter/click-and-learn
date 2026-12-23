import QtQuick
import ClickLearn

FocusScope {
    id: home

    signal openRequested(string id)
    signal settingsRequested()

    property string category: ""
    readonly property var labels: ({
        mouse: "Mouse", keyboard: "Keyboard", letters: "Letters",
        numbers: "Numbers", memory: "Memory", logic: "Logic",
        world: "World", other: "More"
    })
    function labelFor(c) { return labels[c] || (c.charAt(0).toUpperCase() + c.slice(1)) }

    readonly property real margin: Theme.px(40)

    // ---- header
    Item {
        id: header
        x: home.margin
        width: parent.width - 2 * home.margin
        height: Theme.px(150)

        Mascot {
            id: pip
            width: Theme.px(86)
            height: width * 1.2
            anchors.verticalCenter: parent.verticalCenter
            TapHandler { onTapped: { pip.cheer(); Sfx.play("pop") } }
        }
        Column {
            anchors.left: pip.right
            anchors.leftMargin: Theme.px(20)
            anchors.verticalCenter: parent.verticalCenter
            Text {
                text: "Click & Learn"
                color: Theme.ink
                font.family: Theme.font
                font.pixelSize: Theme.px(56)
                font.bold: true
            }
            Text {
                text: "What shall we play?"
                color: Theme.inkSoft
                font.family: Theme.font
                font.pixelSize: Theme.px(24)
            }
        }
        ChunkyButton {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: Theme.px(64); height: width
            icon: "settings"
            onClicked: home.settingsRequested()
        }
    }

    // ---- category chips
    Flow {
        id: chips
        anchors.top: header.bottom
        x: home.margin
        width: parent.width - 2 * home.margin
        spacing: Theme.px(12)

        Repeater {
            model: [""].concat(ActivityRegistry.categories)
            delegate: ChunkyButton {
                id: chip
                required property var modelData
                required property int index
                readonly property bool active: home.category === modelData
                height: Theme.px(54)
                width: chipText.implicitWidth + Theme.px(44)
                radius: height / 2
                color: active ? Theme.accent(index + 2) : Theme.surface
                Text {
                    id: chipText
                    anchors.centerIn: parent
                    text: chip.modelData === "" ? "All" : home.labelFor(chip.modelData)
                    color: chip.active ? Theme.on(chip.color) : Theme.ink
                    font.family: Theme.font
                    font.pixelSize: Theme.px(22)
                    font.bold: true
                }
                onClicked: home.category = modelData
            }
        }
    }

    // ---- activity grid
    GridView {
        id: grid
        anchors.top: chips.bottom
        anchors.topMargin: Theme.px(24)
        anchors.bottom: parent.bottom
        x: home.margin - Theme.px(10)
        width: parent.width - 2 * home.margin + Theme.px(20)
        clip: true
        readonly property int columns: Math.max(2, Math.min(5, Math.floor(width / Theme.px(250))))
        cellWidth: width / columns
        cellHeight: cellWidth * 1.02
        boundsBehavior: Flickable.StopAtBounds
        model: { ActivityRegistry.count; return ActivityRegistry.list(home.category) }

        delegate: Item {
            required property var modelData
            required property int index
            width: grid.cellWidth
            height: grid.cellHeight
            ActivityCard {
                anchors.fill: parent
                anchors.margins: Theme.px(10)
                info: parent.modelData
                onClicked: home.openRequested(parent.modelData.id)
            }
        }

        add: Transition { NumberAnimation { property: "scale"; from: 0.6; to: 1; duration: 300; easing.type: Easing.OutBack } }
    }

    Text {
        anchors.centerIn: grid
        visible: ActivityRegistry.count === 0
        text: "No activities found."
        color: Theme.inkSoft
        font.family: Theme.font
        font.pixelSize: Theme.px(28)
    }
}
