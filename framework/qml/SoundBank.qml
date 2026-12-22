import QtQuick
import QtQml.Models
import QtMultimedia
import Sprout

// The actual players behind Sfx. Each sound gets a small pool so quick
// repeats overlap instead of cutting each other off.
Item {
    id: bank

    readonly property int voices: 3
    property var _next: ({})

    Instantiator {
        id: players
        model: Sfx.names.length * bank.voices
        delegate: SoundEffect {
            required property int index
            source: Qt.resolvedUrl("../sounds/" + Sfx.names[Math.floor(index / bank.voices)] + ".wav")
            volume: 0.8
        }
    }

    function play(name) {
        const i = Sfx.names.indexOf(name)
        const v = (_next[name] || 0) % voices
        _next[name] = v + 1
        const fx = players.objectAt(i * voices + v)
        if (fx)
            fx.play()
    }
}
