# Writing an activity

An activity is a folder with three files:

```
activities/colors/
  activity.json   manifest: metadata and level data
  Main.qml        the game, rooted in ActivityBase
  icon.svg        white-ish artwork, drawn on the accent colour
```

Every folder under `activities/` is compiled in. A folder passed with
`--activities <dir>`, `$CLICKLEARN_ACTIVITY_PATH` or put into
`~/.local/share/ClickLearn/ClickLearn/activities` is found at run time, no rebuild
needed.

## Manifest

```json
{
    "id": "colors",
    "title": "Colour Match",
    "category": "mouse",
    "order": 25,
    "accent": "#FF7EB3",
    "description": "One line for the card.",
    "instructions": "What the help panel shows.",
    "skills": ["colours"],
    "ageMin": 3, "ageMax": 6,
    "defaults": { "options": 3 },
    "levels": [
        { "rounds": 5, "options": 2, "hint": "Shown when the level starts" },
        { "rounds": 6, "options": 4 }
    ]
}
```

The `levels` entries are free form. The framework only reads `rounds` (how
many wins finish the level, default 5) and `hint`. Every other key is yours:
read it with `param("options", 3)`, which looks in the level first, then in
`defaults`, then uses the fallback. So the difficulty curve lives in data, and
one engine can serve very different levels: memory uses the same QML for
shapes, letters and sums.

## Main.qml

```qml
import QtQuick
import ClickLearn

ActivityBase {
    id: act
    property color answer

    onRoundStarted: {
        const opts = Rng.sample(Theme.accents, param("options", 3))
        answer = Rng.pick(opts)
        grid.options = opts
    }

    Rectangle {
        id: swatch
        anchors.horizontalCenter: parent.horizontalCenter
        width: act.unit * 4; height: width; radius: width / 4
        color: act.answer
    }

    ChoiceGrid {
        id: grid
        anchors { top: swatch.bottom; bottom: parent.bottom; left: parent.left; right: parent.right }
        label: v => ""
        colorFor: v => v
        onChosen: (value, tile) => value === act.answer ? act.roundWon(tile) : act.miss(tile)
    }
}
```

### The ActivityBase contract

| | |
| --- | --- |
| `onLevelStarted` | reset per-level state: clear spawned items, restart timers |
| `onRoundStarted` | build a fresh puzzle |
| `roundWon(item)` | solved: sound, star burst at `item`, pause, next round |
| `point(item)` | one score in a continuous game (bubbles, typing), no pause; counts towards `rounds` |
| `sparkle(item)` | a star burst for progress inside a round (a sorted item, a found difference); counts nothing |
| `miss(item)` | wrong: soft sound and a shake, never a penalty |
| `param(key, fallback)` | level data |
| `unit` | layout unit that follows the play area; size everything with it |
| `locked` / `running` | ignore input while feedback plays; run timers only while `running` |
| `relayoutOnResize` | set to true if you place things at absolute positions |

The host draws the top bar, shows the rounds, switches levels, stores
progress and runs the celebration. An activity never needs to know about it.

### Building blocks in `ClickLearn`

- `Theme`: palette (`accent(i)`, `ink`, `surface`, ...), `font`, `lip(c)`,
  `on(c)` for readable text, `alpha(c, a)`
- `Rng`: `between` (whole number, inclusive), `uniform`, `pick`, `shuffle`, `sample`, `choices`, `numberChoices`,
  `scatter` (non-overlapping positions, always exactly n) and `cellFor`
  (the cell size `scatter` used, to size items to fit)
- `Content`: `chars("A-F")`, `shapes`, `colors` / `colorNames` (paint
  colours that don't change with the theme), `keyboardRows`, `shapePath(kind)`
- `Sfx.play(name)`: pop, good, bad, click, levelup, snap, flip, plop, and
  the musical notes note0 to note5 (C D E G A C)
- `ChunkyButton`, `ChoiceGrid` (with keyboard typing via `typed(text)`, and
  a `face` component to show pictures instead of text on the tiles),
  `ShapeItem`, `Dots`, `Mascot`, `Icon`, `Pips`, `Toggle`, `Confetti`
- `Prefs`, `Progress`, `ActivityRegistry`
- `Features`: `sound` and `web` say what this build can do. `Sfx.play` is
  safe to call regardless (it stays silent without sound)
- `Theme.script` is the Schreibschrift font (Playwrite DE SAS);
  `Theme.fontNamed("script"|"print")` and `Theme.fontScale(name)` let level
  data pick a font. `ChoiceGrid.fontName` and `ChunkyButton.fontFamily`
  take them

## Themes

`framework/qml/Theme.qml` holds the palettes. A new look is a new entry in
`palettes`, plus new vector art if wanted. Activities only ever ask the
theme, so they follow along.
