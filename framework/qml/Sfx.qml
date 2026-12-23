pragma Singleton
import QtQuick
import ClickLearn

// Sfx.play("pop"). Names map to framework/sounds/<name>.wav.
// The players live in SoundBank.qml, which needs Qt Multimedia; builds
// without it (e.g. some WebAssembly kits) simply stay silent.
Item {
    id: sfx

    readonly property var names: ["pop", "good", "bad", "click", "levelup", "snap", "flip", "plop",
                                  "note0", "note1", "note2", "note3", "note4", "note5"]

    Loader {
        id: bank
        active: Features.sound
        source: "SoundBank.qml"
    }

    // Called once at start-up so the first real sound doesn't hitch.
    function warmUp() {}

    function play(name) {
        if (!Prefs.sound || !bank.item)
            return
        if (names.indexOf(name) < 0) {
            console.warn("Sfx: unknown sound", name)
            return
        }
        bank.item.play(name)
    }
}
