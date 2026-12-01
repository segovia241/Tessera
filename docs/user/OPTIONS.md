# Options screen

The options screen lets the player change volumes, the display, the text speed and the language.
It opens from the in-game menu ("Options") and is built from a list of options, so adding or
removing an option never means editing the screen.

## What the player gets

| Section | Option | Notes |
|---|---|---|
| Sound | Master volume, Music, Sound effects, Ambience, Interface, Voices | One slider per kind of sound. Ambience is weather and map loops; Voices is cries. The master volume starts at 10 % |
| Sound | Sound output | Stereo or mono |
| Display | Fullscreen | Computers only (also F11) |
| Display | Window size | Automatic, or 1, 2, 3... times the game's resolution. Computers only |
| Display | Screen scale | Sharp pixels (whole-number scales) or fill the window |
| Game | Text speed | Slow, mid, fast |
| Game | Language | System, or any language your translations have |
| Game | Pokémon following | None to 6 party Pokémon walking behind the player (`FOLLOWERS.md`). Only in Pokémon projects |
| Battle | Battle scene, Battle style | Only in Pokémon projects |

Changes apply at once and are saved for the player on that device (not inside a save slot).
"Reset to defaults" restores everything except the language.

Controls: up and down choose an option, left and right change it, A flips or advances it, B goes
back. Everything also works with the mouse or a finger.

For each sound to follow its slider, set the `Bus` of your audio players to `Music`, `SFX`,
`Ambience`, `UI` or `Voice`.

## Changing how it looks

The screen is a scene: `addons/tessera_runtime/screens/options/options_screen.tscn`. Do not edit
the copy inside the addon (updating Tessera would overwrite it):

1. Duplicate `options_screen.tscn` into your own folder, for example `res://screens/options.tscn`.
   Duplicate the row scenes too if you want to change them (`option_row_slider.tscn`,
   `option_row_toggle.tscn`, `option_row_choice.tscn`, `option_section.tscn`).
2. In Project Settings, add the setting `tessera/screens/options` with the path of your scene.
3. Edit your copy freely: move, resize, restyle, add art, delete what you do not want.

The script finds its nodes through the properties shown in the inspector on the root node (`Rows`,
`Hint Label`, `Reset Button`, `Back Button`, `Cursor`, `Scroll`, and the four row scenes), never by
name. So you can rename and move anything; if you replace a node, assign the new one in the
inspector. Leaving a property empty is fine: delete the reset button and there is no reset.

- Colours, fonts and boxes: `options_theme.tres` (duplicate it and assign your copy to the root's
  `Theme`).
- The selection frame is the `Cursor` node. Keep it outside containers; the screen moves it.
  A row can also show its own highlight: assign a node to the row's `Selected Frame`.
- Rows work with any control of the right kind: the slider can be any slider or progress bar,
  the toggle any button.
- To show only some sections, list their ids in `Only Sections` on the root (`audio`, `display`,
  `game`, `pokebw2.battle`).
- Design at 640x360 (or your project's `tessera/ui/screen_size`); the game scales it to the window.

## Pokémon projects

Projects with the `pokebw2` module get a Black 2 / White 2 styled screen
(`addons/tessera_pokebw2/screens/options/bw2_options_screen.tscn`, art in
`assets/bw2/ui/options/`). It runs the same script, so everything above applies.

- To make your own from it, duplicate that scene and its `bw2_option_*.tscn` rows and point
  `tessera/screens/options` at your copy.
- To go back to the plain screen, set `tessera/screens/options` to
  `res://addons/tessera_runtime/screens/options/options_screen.tscn`.
- Its font, colours and text shadow come from `bw2_options_theme.tres`: cyan text by default,
  the variation `Bw2OptionsWhite` for white text (the selected row, the title, the buttons) and
  `Bw2OptionsSmall` for the small hint. Labels have `Uppercase` on, as in the original.
- A row turns blue when selected because its `Selected Frame` is shown, and its texts turn white
  because they are listed in `Recolored` with `Selected Variation` set to `Bw2OptionsWhite`.
- The cross in the bottom bar (`Exit Button`) closes every menu at once; the pad's menu button
  does the same.

## Adding or removing options

Options are listed by a small boot script. Create `res://addons/my_game/tessera_boot.gd` (any
folder under `res://addons/`, the file must have that name):

```gdscript
extends RefCounted


static func boot() -> void:
	TSettings.define(&"my_game/screen_shake", true)
	TSettings.describe(&"my_game/screen_shake", "GAME_OPTION_SCREEN_SHAKE", TSettings.Kind.TOGGLE, TSettings.SECTION_GAME, 50)
	TSettings.undescribe(TSettings.AUDIO_MONO)
```

- `define(key, default)` creates the option; read it anywhere with `TSettings.value(key)`. A third
  argument is a function called with the value whenever it changes.
- `describe(key, title, kind, section, order)` puts it on the screen. `title` is a key of your
  `game.csv`. Kinds: `TOGGLE` (on/off), `SLIDER` (add `.set_range(0.0, 1.0, 0.1)`) and `CHOICE`
  (add `.add_choice(value, "GAME_KEY")` once per value). `.hint("GAME_KEY")` sets the line shown
  while it is selected.
- `undescribe(key)` takes an option off the screen (it keeps its value). The built-in keys are
  constants of `TSettings`: `AUDIO_MASTER`, `AUDIO_MUSIC`, `AUDIO_SFX`, `AUDIO_AMBIENCE`,
  `AUDIO_UI`, `AUDIO_VOICE`, `AUDIO_MONO`, `DISPLAY_FULLSCREEN`, `DISPLAY_WINDOW_SCALE`,
  `DISPLAY_SCALE`, `TEXT_SPEED`, `LANGUAGE`.
- Your own section: `TSettings.define_section(&"my_section", "GAME_SECTION_TITLE", 35)` and use
  `&"my_section"` in `describe`.

## Debug menu

While you test (and in debug exports) F6 opens a debug menu: save and load, change language, open
any screen, fullscreen, FPS counter. It is not in release exports unless you set the project
setting `tessera/debug/menu` to true. Adding your own entries: `docs/dev/DEBUG_MENU.md`.
