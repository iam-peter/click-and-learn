pragma Singleton
import QtQuick
import QtQml.Models
import QtMultimedia
import Sprout

// Sfx.play("pop"). Names map to framework/sounds/<name>.wav.
// Frequent sounds get a small pool so quick repeats overlap.
Item {
    id: sfx

    readonly property var names: ["pop", "good", "bad", "click", "levelup", "snap", "flip", "plop",
                                  "note0", "note1", "note2", "note3", "note4", "note5"]
    readonly property int voices: 3
    property var _next: ({})

    Instantiator {
        id: bank
        model: sfx.names.length * sfx.voices
        delegate: SoundEffect {
            required property int index
            source: Qt.resolvedUrl("../sounds/" + sfx.names[Math.floor(index / sfx.voices)] + ".wav")
            volume: 0.8
        }
    }

    function play(name) {
        if (!Prefs.sound)
            return
        const i = names.indexOf(name)
        if (i < 0) {
            console.warn("Sfx: unknown sound", name)
            return
        }
        const v = (_next[name] || 0) % voices
        _next[name] = v + 1
        const fx = bank.objectAt(i * voices + v)
        if (fx)
            fx.play()
    }
}
