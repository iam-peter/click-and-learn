import QtQuick
import QtQuick.Window
import ClickLearn

Window {
    id: win

    property var launch: ({})
    property var current: null   // manifest of the open activity
    // The running activity, for scripting with --eval.
    readonly property var activity: page.activity

    width: launch.width || 1280
    height: launch.height || 800
    minimumWidth: 720
    minimumHeight: 480
    visible: true
    title: current ? current.title + " · Click & Learn" : "Click & Learn"
    color: Theme.bg
    // In a browser the window is the page: always fill it, no title bar.
    visibility: Features.web ? Window.FullScreen : (Prefs.fullscreen ? Window.FullScreen : Window.Windowed)

    Binding {
        target: Theme
        property: "scale"
        value: Math.max(0.55, Math.min(win.width / 1280, win.height / 800))
    }

    function openActivity(id, level) {
        const info = ActivityRegistry.get(id)
        if (!info.id) {
            console.warn("Unknown activity", id)
            return
        }
        const best = Progress.bestLevel(id)
        const start = level > 0 ? level : Math.min(best + 1, info.levelCount)
        current = info
        page.open(info, start)
    }

    function goHome() {
        page.close()
        current = null
        home.forceActiveFocus()
    }

    Component.onCompleted: {
        // Create the sound singleton now: it opens the audio output, which
        // blocks for a moment, and that belongs at start-up rather than on
        // the first sound in a game.
        Sfx.warmUp()
        if (launch.theme)
            Theme.name = launch.theme
        if (launch.activity)
            openActivity(launch.activity, launch.level || 0)
    }

    Backdrop {
        anchors.fill: parent
        tint: {
            if (!win.current || !win.current.accent)
                return Theme.bgDeep
            const a = Qt.color(win.current.accent)
            return Qt.tint(Theme.bgDeep, Qt.rgba(a.r, a.g, a.b, 0.22))
        }
        shapes: !win.current
    }

    HomeScreen {
        id: home
        anchors.fill: parent
        visible: opacity > 0
        opacity: win.current ? 0 : 1
        enabled: !win.current
        Behavior on opacity { NumberAnimation { duration: Theme.medium } }
        onOpenRequested: (id) => win.openActivity(id, 0)
        onSettingsRequested: settings.open()
    }

    ActivityPage {
        id: page
        anchors.fill: parent
        onHomeRequested: win.goHome()
    }

    SettingsPanel {
        id: settings
        anchors.fill: parent
        onClosed: (win.current && page.activity ? page.activity : home).forceActiveFocus()
    }

    Shortcut {
        sequences: [StandardKey.FullScreen, "F11"]
        onActivated: Prefs.fullscreen = !Prefs.fullscreen
    }
}
