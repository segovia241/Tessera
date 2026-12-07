# Title, title menu and save screens

The screens around a saved game: the title (`title`), the menu after it (`title_menu`) and the
save screen (`save`, the Save entry of the in-game menu). Code:
`addons/tessera_runtime/screens/{title,title_menu,save}/`; module versions in
`addons/tessera_pokebw2/screens/{title,title_menu,save}/`, art in
`addons/tessera_pokebw2/art/{emerald/title,bw2/ui/title_menu,bw2/ui/save}/`. Tests:
`tests/ui/test_title.gd`, `tests/ui/test_title_menu.gd`, `tests/ui/test_save_screen.gd`.
Captures: `tests/ui/scene_lib/capture_title.gd`. For game makers: `docs/user/TITLE.md`. The
shell these build on: `GAME_SHELL.md`; the save model: `SAVE.md`.

All three follow the rule of the options screen: one script per screen in the runtime, a plain
scene next to it, and the module ships only scenes (plus its boot script) that run the same
scripts on another design. Scripts reach nodes only through exported properties; every exported
node is optional.

## Starting a game

- `title_boot.tscn` (`TTitleBoot`, a `Node`) is the main scene of new projects
  (`templates/game_base/project.godot`, `run/main_scene`). It loads the language, calls
  `TGameBoot.ensure()` and opens `screen_id` (default `title`). In a Pokémon project the module's
  boot script registers the Emerald title for that id, so the same boot scene opens it.
- The boot scene lives in the runtime's title folder. When a project gets its own copy of the
  title folder (`TScreenEject`), the main scene keeps pointing at the addon's boot scene, which
  keeps working: it only names a script and a screen id, never the title scene.
- Projects get copies of the three screens (`TScreenEject.RUNTIME_SCREENS`, the module's
  `SCREENS`, and `art/emerald` in its `ART`). The copied runtime folders also carry
  `title_boot.tscn` and `state_save_preview.tscn`; those copies are unused (the main scene and the
  preview registration name the addon's files) and can be deleted or edited without effect.
- `tessera/game/start` (project setting) is what New Game starts: a scene path (`res://`,
  `uid://`) to change to, or the id of a screen to open (so it can later be `gender_select`, whose
  end opens `name_input` and then the map). New projects set it to `res://maps/start_map.tscn`.

## Title (`TTitleScreen`)

The scene's `AnimationPlayer` (`animations`) holds five animations; the script plays them in
order and handles input. Missing animations are skipped.

| Export | Default | Meaning |
|---|---|---|
| `intro_animation` | `intro` | Copyright, logos, cinematic. Any press skips it |
| `enter_animation` | `title_enter` | How the title appears. A press skips it |
| `title_animation` | `title` | The waiting title; make it loop |
| `leave_animation` | `title_leave` | Played after the press (a fade) |
| `next_screen` | `title_menu` | Opened after `title_leave` |
| `idle_seconds` | 0 | Seconds on the title before the intro plays again (0 = never) |
| `skip_actions`, `press_actions` | interact, cancel, pause, menu / interact, pause | Game actions that skip or leave |
| `press_sound` | none | Played (UI bus) when a press leaves the title |

`RESET` is applied before each animation, so each animation keys only what it changes. Phases:
`NONE, INTRO, ENTER, TITLE, LEAVE`, signal `phase_changed`. Clicks and taps do what a press does.
`args.skip_intro` opens straight on the entrance. When the menu closes back to the title,
`_resumed` shows the title again.

The plain scene (`title_screen.tscn`) is a game name, a blinking "Press any button" and fades.

### The Emerald title (module)

`emerald_title_screen.tscn`, registered by `addons/tessera_pokebw2/screens/title/tessera_boot.gd`.
The GBA screen (240x160) is drawn at 2x in a `Stage` control centred in 640x360, with black
around it. The scene and its art are generated from a pokeemerald checkout by one-off scripts kept
outside the repository (`~/.cache/tessera_tests/title/gen/`: `gba.py` renders tilemaps, palettes
and sprite sheets, `title_art.py` and `emerald_art.py` write the PNGs, `emerald_scene.py` writes the
scene with its animation tracks). Timings are pokeemerald's frame counts (`src/intro.c`,
`src/title_screen.c`) at 60 frames a second.

Reproduced:

- Copyright screen: fade from white, about 2.3 s, fade to black (`COPYRIGHT_START_FADE` = 140).
- Scene 1: the four leaf/field layers with their starting offsets and the pan up (frames 561 to
  904, each layer at its own speed), the Game Freak logo and letters blending in (frame 128) and
  out (272, letters spreading and growing as in the affine animations, the logo growing to 1.375),
  the letters' tint to blue and back, three water drops and their ripples, the sparkles at their
  coordinates, Flygon's silhouette (rising and shrinking, then circling small behind the
  foreground layers, from its sine/cosine paths), fade to white at 1007.
- Scene 2: trees, the grass scrolling 4 px per frame until the camera stops (frame 1856),
  Brendan on the bicycle with the player's x path from `SpriteCB_PlayerOnBicycle` and every timer
  (drift back, forward, backward, hold, exit), pedalling frames; Manectric, Torchic, Volbeat and
  Flygon entering at their timers; slow fade to white.
- Scene 3: the Poké Ball spinning (1/64 turn per frame) and zooming with its quadratic speed;
  Groudon sliding in with the colour pulse of its lines (blue, red, dark), mouth frames, shake and
  zoom; Kyogre rising with bubbles at `sKyogreBubbleData`, its line pulse and mouth frames; the
  clouds closing in from both sides (80 px over 160 frames) and the grey palette fade; the two
  lightning strikes at x 200 and 40 with their flashes; Rayquaza and its clouds fading in, the orb
  blast, the white fade. Total intro: 51.8 s.
- Title entrance (`title_enter`, 7.2 s): fade from white; the logo shine as an object window that
  brightens the logo (BLDY 12) where the shine sprite is, once alone, then the double fast shine
  and the single shine with the backdrop going white, flashing green for four frames and back to
  black (`SpriteCB_PokemonLogoShine`); the "EMERALD VERSION" banner dropping 64 px with its fade in;
  the logo sliding up 32 px.
- Title loop (17.1 s, loops): Rayquaza, its markings pulsing between dark teal and yellow every
  four frames from `UpdateLegendaryMarkingColor`, the clouds scrolling up one pixel every four
  frames and added at 6/16, "PRESS START" blinking every 16 frames, the copyright banner.
- `idle_seconds` = 92.7: Emerald goes back to the intro when the title music ends (mus_title.mid
  lasts about 99.9 s from the start of the entrance).
- Leaving: fade to white (16 frames), then the title menu.

Not reproduced, or approximated:

- No music and no sounds (no audio is in the repository): the intro, title music, cries and the
  blast sound effect are missing. A game adds an `AudioStreamPlayer` track to the animations.
- Brendan only: Emerald picks Brendan or May at random each time.
- The water drops follow straight lines instead of the leaf's sine path; ripples are a scaled
  fade, not the palette-cycled ripple.
- Manectric's circular run, Torchic's walk/run/trip changes and Volbeat's figure eight are keyed
  by hand from the code's speeds and timers, not simulated frame by frame. The small moving tree
  sprites of scene 2 and the trees' colour cycling are left out.
- Scene 3: the windows that narrow the screen before Groudon, the exact pan and zoom of the 512x512
  affine backgrounds (each pose is cut out and moved instead), Groudon's rocks, Rayquaza's
  palette-cycled attack, the lightning's background colour flashes (approximated by lightening
  the grey) and the Rayquaza window are not reproduced. The Kyogre background's colours 3 to 8 are
  black in `bg.pal` and set at run time by the game; they were rendered with that palette's blues
  (9 to 14), a guess.
- The title clouds' horizontal wave (a scanline effect) is left out; their blend adds 6/16 of
  the clouds without darkening what is under them by 1/16.
- Palette fades are a white or black overlay, not a per-colour fade.
- The title's button combinations (clear save, reset clock, berry fix) are not there.

## Title menu (`TTitleMenu`, `TTitleMenuScreen`)

`TTitleMenu` is the registry: `register(id, title_key, order, screen_id) -> Entry` (`action`,
`visible_when`, `is_new` callables, named static functions), `unregister`, `entry`,
`entries(only_visible)`, `clear`, `register_builtin()`. Built in: Continue (order 10, only with a
save, `TSave.continue_game(tree, 0)`), New Game (20; asks first when a save exists, then
`TSave.new_game()` and the start target), Options (90, opens `options`). A module adds an entry
(Mystery Gift) the same way. Cancel goes back to the title.

`TTitleMenuScreen` (on `TCursorScreen`) adds one `row_scene` per entry under `rows`
(`continue_row_scene` for Continue when set) and places `TSavePreviews.build(slot_info)` inside
the Continue row (`previews` of the row) or in the screen's `previews`. Exports: `rows`,
`row_scene`, `continue_row_scene`, `previews`, `preview_panel`, `preview_scenes` (the menu's own scene for a registered preview id, so a game's menu shows the save its own way; an id that is not registered is not shown), `message_label`, `warning`,
`warning_confirm_button`, `warning_back_button`, `warning_confirm_frame`, `warning_back_frame`,
`warning_open_sound` (the warning opens), `warning_back_sound` (B in the warning, or its back
button: played after the press's own sound, so going back always sounds as going back). A row
clicked or touched plays `choose_sound` as A does. The screen's `music` (`TGameScreen`) stops when
Continue, or a New Game whose start target is a scene, leaves for a map (`stop_music`: a map
without music would keep it); a New Game that opens a screen first (Kuronia's rules) keeps it, and
the opening (`bw2_intro`) plays its own.
`TTitleMenuRow`: `title_label`, `selected_frame`, `idle_frame`, `new_mark`, `previews`.

The game-state preview (`TStateSavePreview`, id `tessera.state`, order 0): player name, place,
play time (`H:MM`) and the standing frame of the player's sheet, read from the summary of
`TGameState`. The party preview (order 10) is the module's.

`TGameState` gained `player_name`, `player_sheet`, `place_key` (saved) and `from_save` (not
saved: the game was loaded or saved), and `capture_preview(map, player)`.
A module writes variables in every save's summary with `TGameState.show_in_summary(name)` (the
Pokémon module: `player_gender`, from `TBw2PlayerLook.register`), read back with
`TGameState.summary_var(summary, name, default)`: `TBw2PlayerSavePreview` shows Rosa or Nate by it,
and by the sheet's name only for a save made before.

B2W2 version: the user's sheet `61282.png` cut into the background, the rows (cyan frame when
selected), the large Continue panel that holds the previews, and the "NEW" mark. Rows are 416x48
(208x24 at 2x), Continue 416x224. Capitals use `power_green_narrow` at 24, other text
`power_clear` at 26.

Kuronia's title, its menu and its New Game rules play `addons/tessera_pokebw2/audio/bgm/title.ogg`:
B2W2's `SEQ_BGM_TITLE` (the title screen's track, `cdemo_main.c`), rendered from pokebw2's sound
data by `tools/pokebw2/import_music.py --only title` (`MODULE_TRACKS`). The sequence has no loop
point (the game plays it once over the title and goes back to the opening), so the OGG (45 s) loops
whole, from 0; its first note is at 0 s and it fades out by 44.6 s. What B2W2 plays on its own
Continue / New Game menu was not found in the decompiled source. Their sounds are the Options
screen's: `select1` (cursor), `decide1` (a choice, the press on the title), `cancel1` (back, the
menu closing), `open1` (the warning opening).

## Save screen (`TSaveScreen`)

Black 2 / White 2's flow and wording: "Would you like to save the game?" (yes selected) → when the
slot holds another game, "There is already a saved game file. Is it OK to overwrite it?" (no
selected) → "Saving... Don't turn off the power." (buttons ignored) → "{player} saved the game."
(closes after `done_seconds`, 150 frames in B2W2, or on a press) or "Save error.". As in B2W2,
saving again the game that was loaded or already saved does not warn; `always_ask_overwrite`
warns on any save over a save. It closes with true when the game was saved. The map is
`args.map` or the current scene's `TesseraMap`; `TSave.save_game(map, slot)` writes it.

Exports: `previews`, `message_label`, `choices`, `yes_button`, `no_button`, `yes_selected_frame`,
`no_selected_frame`, `busy_mark`, `slot`, `saving_seconds`, `done_seconds`,
`always_ask_overwrite`, and the message keys. `TStartMenu` entry `save` at order 80.

A look with more on screen (Sword / Shield's save screen, Kuronia's) fills these too, each skipped
when left empty:

- `save_previews`: nodes placed by hand in the scene that are shown the game being played with
  `show_save(slot_info)`, as the registered previews are (a row of six party slots). They are
  shown besides the previews built into `previews`; a scene without `previews` shows only these.
- `date_label`, `clock_label`: today's date and the time of day, refreshed each minute while the
  screen is open; `play_time_label`: the play time (`H:MM`, as `TStateSavePreview.time_text`);
  `place_label`: the map's place name (hidden when the map has none).
- `last_saved_group`, `last_saved_date_label`, `last_saved_clock_label`: the slot's save, hidden on
  a first save, set to now once the game is saved.
- `yes_labels`, `no_labels` with `ask_yes_key`, `ask_no_key`, `overwrite_yes_key`,
  `overwrite_no_key`: the answers' texts by question (one label for each look of a button, normal
  and selected); an empty key leaves the scene's text.
- `date_key` (`SAVE_DATE`: `{month}/{day}/{year}` in English, `{day}/{month}/{year}` in Spanish) and
  `clock_key` (`SAVE_CLOCK`: `{hour}:{minute}`, 24 hours). `TSaveScreen.date_text(unix, key)` formats
  a time in the player's time zone.

B2W2 has none of these: its save screen shows the "Saved Game" panel with the previews only.

B2W2 version: not opaque (the map stays visible), the "Saved Game" panel of the user's sheet
(text removed) with the previews, the message in the Emerald message frame (the module's message
box uses Emerald's frame and the Power Green font) and a yes/no box with Emerald's cursor.

## Captures

`godot --path . --resolution 640x360 -s res://tests/ui/scene_lib/capture_title.gd -- <folder> [seconds...]`
(needs a display) saves `title_intro_<s>.png` at the given seconds of the intro, `title_enter_*`,
`title_title_*`, the menu (`menu_*`: no save, with a save, New Game selected, the warning in
English and Spanish) and the save screen (`save_*`: ask, saving, done, overwrite), plus
`plain_*` for the runtime's scenes when a module replaced them.
