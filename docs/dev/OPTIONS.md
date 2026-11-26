# Options

The player's options: the model (`TSettings`, `TAudio`), the options screen (screen id `options`)
and the options the `pokebw2` module adds. Code: `addons/tessera_runtime/settings/`, `audio/`,
`screens/options/`; `addons/tessera_pokebw2/options/`, `addons/tessera_pokebw2/screens/options/`.
Test: `tests/ui/test_options.gd`. Captures: `tests/ui/scene_lib/capture_options.gd`. For game
makers: `docs/user/OPTIONS.md`. The shell these build on: `GAME_SHELL.md`.

## What Black 2 / White 2 has

From pokebw2: the saved `Config` (`include/save/config.h`) and the options app
(`src/ov140/config_panel.c`, texts in `res/text/system/config_panel.txt`).

| B2W2 option | Values | In Tessera |
|---|---|---|
| TEXT SPEED | SLOW, MID, FAST | `TSettings.TEXT_SPEED` (runtime, every RPG has text): `TEXT_SLOW` 0, `TEXT_MID` 1 (default), `TEXT_FAST` 2, the saved values of B2W2 |
| BATTLE SCENE | ON, OFF | `TBw2Options.BATTLE_SCENE` (module), bool, default on |
| BATTLE STYLE | SHIFT, SET | `TBw2Options.BATTLE_STYLE` (module): `STYLE_SHIFT` 0 (default), `STYLE_SET` 1 |
| SOUND | STEREO, MONO | `TSettings.AUDIO_MONO` (runtime), bool, default stereo |
| SAVE BEFORE IR | SAVE, NO SAVE | left out: there is no infrared |
| CHARACTERS (kana or kanji) | Japanese version only | left out: the language option covers it |
| C-Gear on (`cgearOn`) | asked when continuing, not in the options app | left out: no C-Gear |

B2W2 has no button mode (Diamond/Pearl and HeartGold/SoulSilver did). Buttons are remapped in the
controls menu (`docs/user/CONTROLS.md`), which is not part of this screen.

Added for PC and mobile, all runtime: one volume per kind of sound (`AUDIO_MASTER`, `AUDIO_MUSIC`,
`AUDIO_SFX`, `AUDIO_AMBIENCE`, `AUDIO_UI`, `AUDIO_VOICE`, 0..1), `DISPLAY_FULLSCREEN`,
`DISPLAY_WINDOW_SCALE` (the window measures N times the base resolution; `WINDOW_SCALE_AUTO` 0
leaves the window alone and is the default), `DISPLAY_SCALE` (`TesseraScreenHost.ScaleMode`:
whole-number scales or fit) and `LANGUAGE`.

Not in B2W2, added by the module: `TBw2Followers.COUNT` (`pokebw2/followers`, 0..6, default 1),
how many party Pokémon follow the player (NoomEngine's `followers` flag), a choice row in the game
section (order 40). Changing it rebuilds the line at once (`docs/dev/FOLLOWERS.md`).

The module's options are defined and readable (`TBw2Options.battle_animations()`,
`TBw2Options.battle_style()`), and `TEXT_SPEED` is stored, but nothing reads them yet: the battle
scene and the message box have to.

## Model: `TSettings`

Everything in `GAME_SHELL.md` still holds (`define`, `value`, `set_value`, `reset`, `reset_all`,
`keys`, `events().changed`, `user_path`). On top of it:

- `describe(key, title_key, kind, section, order) -> Option`: how an options screen shows a defined
  option. `kind` is `TSettings.Kind.TOGGLE`, `SLIDER` or `CHOICE`. Complete the returned `Option`:
  `set_range(min, max, step)` (slider, 0..1 by 0.1 by default), `add_choice(value, label_key,
  label_args)` and `add_named_choice(value, label)` (a name that is not translated), `hint(key)`
  (the line shown while the option is selected), `choices_from` (a `Callable` returning
  `Array[TSettings.Choice]`, for values known only at run time) and `visible_when` (a `Callable`
  returning bool). `undescribe(key)`, `option(key)`.
- `define_section(id, title_key, order) -> OptionSection`, `section(id)`. Runtime sections:
  `SECTION_AUDIO` 10, `SECTION_DISPLAY` 20, `SECTION_GAME` 30. The module's `pokebw2.battle` is 40.
  An option in a section nobody defined is listed last under the section id.
- `sections(only_visible)` and `options(section_id, only_visible)` return what a screen lists,
  sorted by `order`. An option is listed when it is both defined and described.
- `bind(key, getter, setter)`: the option's value lives somewhere else. `LANGUAGE` is bound to
  `TLocale` (`current`, `set_locale`), so the language keeps being saved in the locale file and the
  options file never holds it. `reset_all` and `reset_described` leave bound options alone;
  `reset(key)` writes the default through the setter.
- `reset_described()`: resets the described, visible options and saves once (the screen's reset
  button). `reset(key, save)` gained the `save` argument.
- `has_window()` (desktop: not mobile, not web) hides fullscreen and window size elsewhere;
  `max_window_scale()` is the largest multiple that fits the screen the window is on (1..6).
- `set_value(key, value, false)` applies without writing the file (a slider being dragged);
  `save_user()` writes it.

`TAudio` gained `set_mono(on)` and `is_mono()`: an `AudioEffectStereoEnhance` with `pan_pullout` 0
on the master bus, named `MONO_EFFECT`, enabled or disabled.

Callables kept by these registries (`apply`, `visible_when`, `choices_from`, `bind`) should be
named static functions. A lambda created in one script and kept in a static variable of another
crashed Godot 4.7.2 on exit ("double free") when it was tried in the debug menu.

### Adding an option

In the `tessera_boot.gd` of the system that owns it:

```gdscript
TSettings.define(&"field/run_by_default", false, TFieldRules.set_run_by_default)
TSettings.describe(&"field/run_by_default", "OPTIONS_RUN_BY_DEFAULT", TSettings.Kind.TOGGLE, TSettings.SECTION_GAME, 30).hint("OPTIONS_HINT_RUN_BY_DEFAULT")
```

Add the keys at the end of the CSV of the area (`runtime.csv`, or the module's). No screen changes:
the row appears. A module defines its own section first when it needs one
(`TBw2Options.define()` is the example).

## Screen

`options_screen.tscn` + `TOptionsScreen` (extends `TCursorScreen`, which extends `TGameScreen`).
`rebuild()` adds, under `rows`, one `section_scene` per section and one row per option from
`slider_row_scene`, `toggle_row_scene` or `choice_row_scene`. Changes apply at once; the file is
written on each change, when a slider drag ends and when the screen closes. `only_sections` limits
the screen to some section ids.

| Scene | Script | Exported nodes |
|---|---|---|
| `options_screen.tscn` | `TOptionsScreen` | `rows`, `hint_label`, `reset_button`, `back_button`, `exit_button`, `reset_selected_frame`, `back_selected_frame`, `cursor`, `scroll`, the four scenes |
| `option_section.tscn` | `TOptionSectionHeader` | `title_label` |
| `option_row_slider.tscn` | `TOptionRowSlider` | `title_label`, `slider` (any `Range`), `value_label`, `selected_frame`, `recolored`, `selected_variation` |
| `option_row_toggle.tscn` | `TOptionRowToggle` | `title_label`, `toggle` (any `BaseButton`), `value_label`, `on_key`, `off_key`, `selected_frame` |
| `option_row_choice.tscn` | `TOptionRowChoice` | `title_label`, `previous_button`, `next_button`, `value_label`, `selected_frame` |

Every exported node is optional. Rows extend `TOptionRow`: `setup(option)`, `adjust(direction)`,
`activate()`, `set_selected(on)`, `_refresh()`; they follow `TSettings.events().changed` and
language changes by themselves. `options_theme.tres` holds the look (type variations
`OptionsTitle`, `OptionsSection`, `OptionsHint`, `OptionsValue`, `OptionsRow`, `OptionsCursor`).

### `TCursorScreen`

A list of selectable items with one cursor, used by the options screen and the debug menu. No
control takes keyboard focus (`focus_mode` none in the scenes), so the pad actions of `TGameInput`
are the only keyboard and gamepad path and every device behaves the same:

- `move_up` / `move_down` move the selection (wrapping when `wrap`), `move_left` / `move_right`
  call `_item_adjust(item, direction)` and move the selection when the item does not use them,
  `interact` calls `_item_activate(item)` (a button is pressed), `cancel` closes. Held directions
  repeat (`REPEAT_DELAY`, `REPEAT_INTERVAL`).
- The pointer selects the item under it (`item_at`), and clicks go to the controls as usual.
- `cursor` is moved and resized over the selected item every frame (`cursor_margin` pixels
  around it), and `scroll` keeps it in view. `_item_selected(item, on)` lets a screen tell the
  item, which is how a row shows its `selected_frame`.
- `set_items(list)`, `select(index)`, `select_item(item)`, `selected_item()`.

- `_shows_cursor(item)`: false for an item that shows the selection itself. The options screen
  returns false for a row with a `selected_frame` and for a button with its
  `reset_selected_frame` / `back_selected_frame`, so a design can do without the `cursor` node.

It lives in `screens/options/` because that is the folder of the first screen that needed it; the
debug menu depends on it and on `options_theme.tres`.

A row can also change the colour of its texts while selected: the controls in `recolored` take
the theme type variation `selected_variation` and get their own back afterwards.
`exit_button` closes every open screen (`TGameScreens.close_all()`); when it is set, the `menu`
action does the same.

## The module's screen

`addons/tessera_pokebw2/screens/options/tessera_boot.gd` registers `bw2_options_screen.tscn` for
the id `options`; module boots run after the runtime's, so a build with the module opens it. It is
the same `TOptionsScreen` script and the same row scripts on another design: Black 2 / White 2's
options screen recomposed for 640x360 with its art at 2x. Nothing in the module's folder is code
except the boot script.

Layout (target: the B2W2 options screen, bottom screen):

- Title bar (640x48) with the title in white at the left. The hint of the selected option is on
  its right in the small font; in B2W2 it is on the top screen.
- Rows of 512x48 (the 256x24 row at 2x) with no gap: the name on the lighter tab, the value
  centred on the right between `<` and `>`. The selected row is the blue one (`selected_frame`)
  and its texts turn white (`recolored`, `selected_variation = Bw2OptionsWhite`).
  `bw2_option_row_choice.tscn`: the brackets are the previous and next buttons.
  `bw2_option_row_toggle.tscn`: the whole value area is the toggle button, the brackets are
  labels. `bw2_option_row_slider.tscn`: a bar and the percentage in place of the bracketed value.
- No section headers (`section_scene` is empty), as in B2W2; the list scrolls, five and a half
  rows show at once (B2W2 shows its five options without scrolling).
- Bottom bar (640x48): the red cross (`exit_button`), and two hexagon buttons, "Reset"
  (`OPTIONS_RESET_SHORT`; B2W2 has CONFIRM there, but options apply at once here) and "Back" with
  the return arrow (B2W2's QUIT). The selected button is the blue hexagon
  (`reset_selected_frame`, `back_selected_frame`). There is no `cursor` node.
- Font and colours: `bw2_options_theme.tres`. `power_green_narrow.ttf` at 24 (twice its native
  12) for everything, `power_green_small.ttf` at 18 for the hint (`Bw2OptionsSmall`); cyan text
  with a darker cyan shadow of one font pixel by default, `Bw2OptionsWhite` for white. Labels
  have `uppercase` on. Buttons hold a `Label` child instead of their own text so that it can be
  in capitals and placed freely.
- The hexagons are `NinePatchRect`s of 70x24 pieces inside a node scaled by 2, so they can be
  wider than the original without the ends stretching.
- Textures are referenced with their UIDs, so the scenes still load in a game project, where the
  template folder is copied to `res://assets/...`.

## Art credits

`addons/tessera_pokebw2/art/bw2/ui/options/`:

| Files | Source |
|---|---|
| `row.png`, `bar.png`, `button.png`, `button_selected.png`, `button_return.png`, `button_return_selected.png`, `icon_close.png`, `icon_close_dim.png` | Cut from the Black 2 / White 2 options sheet `132978.png`, "Ripped by PikachuMazzinga, credits not needed (but appreciated)". The credit box of the sheet is not in the game art |
| `row_selected.png` | Made from `row.png` of that sheet by replacing five colours (tab, body and outline) with blues, to match the selected row of the reference screenshot. The sheet has no blue row: its second row is a dark, unselected one, not used |
| `grid.png`, `title_bar.png` | From NoomEngine (`graphics/ui/options/`), which renders them from pokebw2 `res/graphics/config_panel` |

A second sheet by the same ripper, `133051.png` (the same pieces with purple rows), was the
fallback and ended up unused. Both sheets should be listed in the project's credits. The cutting
script is a one-off kept outside the repo (`~/.cache/tessera_tests/options/cut_sheet.gd`).

## Captures

`godot --path . --resolution 1280x720 -s res://tests/ui/scene_lib/capture_options.gd -- <folder>`
(needs a display) saves `options*.png` (what the id opens), `plain*.png` (the runtime's scene when
a module replaced it) and `debug*.png`. It forces a draw before reading the window, because a
window that is not shown (a locked session) is not drawn and would be saved empty.

