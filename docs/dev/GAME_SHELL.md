# Game shell

What a game is around its maps and battles: screens (title, menus, bag, summary, options), the
player's options, audio buses, and how the systems find each other. Code:
`addons/tessera_runtime/screens/`, `settings/`, `audio/`, `ui/tessera_screen_host.gd`. Test:
`tests/ui/test_game_screens.gd`.

## Screens never depend on the window

Every game screen is designed at one base resolution, 640x360 (`tessera/ui/screen_size`), and shown
through `TesseraScreenHost`: the content renders in a `SubViewport` of the base size, scaled as a
whole and centred, black around it. Nothing inside is anchored to the window, so a maximized
window, fullscreen, another aspect ratio and
the Tessera app (a 1280x720 `canvas_items` project) all show the same picture.

- `ScaleMode.INTEGER` (default): whole-number scales, square equal pixels; below 1x it fits.
  `ScaleMode.FIT`: as large as the aspect ratio allows. The player's choice is
  `TSettings.DISPLAY_SCALE`.
- The battle scene is such a content: its `Stage` and `Hud` are fixed 640x360 nodes. Placed directly
  in a window it stays in the top-left corner when the window grows, which is the misalignment
  seen when maximizing. It must always be shown through a host (or opened as a screen).
  `tests/ui/scene_lib/capture_screen_host.gd` shows it in the window as it is.
- While no opaque screen is open (only a message box, for instance) the host is `see_through`:
  no letterbox and a transparent content background, so the map stays visible under it.
- Nearest filtering and 2D snapping are set on the host's viewport, so pixel art is sharp whatever
  the project's defaults are.
- DS art is 256x192 per screen and the base is 16:9 (320x180 DS pixels at 2x): a B2W2 screen does
  not fit as it is. Screens are recomposed for 640x360 from the extracted pieces, drawn at 2x.

## `TGameScreen` and `TGameScreens`

A screen is a scene whose root has a script extending `TGameScreen` (a `Control`). The rule that
keeps screens customizable: **the scene is the design, the script is the behaviour**. Scripts reach
nodes only through exported properties (`@export var title_label: Label`), never by path or name,
and never build their layout in code, so a game maker can move, restyle, replace or remove any
node, or duplicate the scene and point the screen id at the copy, without touching code. Repeated
parts (a party slot, a menu row, an item row) are their own small scenes, exported as
`PackedScene` on the screen. What a part shows (icon or front sprite, which fields) is chosen by
exported properties of that part.

- `TGameScreen`: `screen_id`, `args`, `result`; override `_opened()`, `_closing()`,
  `_action(action) -> bool` (a `TGameInput` action pressed while on top: `interact`, `cancel`,
  `menu`, `pause`, `move_*`), `_resumed(child, child_result)`; `close(result)`, `open(id, args)`,
  `is_top()`, signal `closed(result)`. Exports: `opaque` (hides the screens under it),
  `close_on_cancel`, `own_screens` (screen id to a scene that `open` uses instead of the registered
  one, for screens opened from this one only: Kuronia's bag picks a Pokémon on its own party cards
  when Use or Give asks for the `party` screen), `open_sound`, `close_sound` (played on the UI bus,
  `TAudio.play_ui`) and `music` (started by `TGameScreens.push` on the maps' music player,
  `TMapMusic.play`: the same track already playing goes on, so the title, its menu and the New Game
  rules share one; `TAudio.last_ui()` gives the last interface sound, for tests). Everything a pad can do must also work by click or tap: use `Button`s (or
  controls with `gui_input`) for anything selectable and move focus with the pad.
- `TGameScreens` (static): `register(id, scene_path)` sets the default scene of an id (a later
  call replaces it: a module's version), the project setting `tessera/screens/<id>` overrides
  both; `open(tree, id, args) -> TGameScreen`, `push(tree, screen, id, args)`, `close(screen,
  result)`, `close_all()`, `top()`, `stack()`, `is_open(id)`, `any_open()`, `host()`,
  `events()` (`screen_opened`, `screen_closed`). Local players are locked while any screen is open.
  The stack lives on a `CanvasLayer` named `TesseraScreens` (layer 60) under the root. Each screen
  is drawn `SCREEN_Z_STEP` (100) higher than the one under it, so a screen that is not opaque (the
  loading screen fading in over the title menu) covers also what is raised inside the screens
  below (`z_index`); a screen's own `z_index` values stay under 100.

- `TCursorScreen` (`screens/t_cursor_screen.gd`, extends `TGameScreen`): the base for a screen
  that is a list of rows with a cursor: pad selection with hold-to-repeat, selection by pointer,
  scrolling the selected row into view and an optional cursor node. The options screen and the
  debug menu use it; use it for any list screen instead of writing the cursor again.
- Callables kept in a static registry (`TStartMenu` actions, `TSettings` appliers, `TDebugMenu`
  entries) must be named static functions, not lambdas: a lambda created in one script and held by
  another script's static variable crashed Godot 4.7.2 at exit (a double free).

Screen ids in use: `title`, `title_menu`, `save`, `options`, `debug`, `start_menu`, `party`,
`summary`, `bag`, `message`, `name_input`, `gender_select`. Registered the same way but shown on
their own overlay instead of the stack (they take no input and lock nobody): `place_name`,
`field_move_cut_in` (`docs/dev/FIELD_ANIMATIONS.md`), `encounter_transition` (`docs/dev/WILD_ENCOUNTERS.md`),
`season_banner` (`docs/dev/PLACE_NAME.md`).

## The in-game menu

`TesseraPlayer` opens the screen `start_menu` when the `menu` game action (X by default) is
pressed while the player stands free (`can_open_menu()`: not moving, not locked, no screen open,
not in the two frames after the last screen closed, so the press that closed a screen does not
reopen it). Turn it off per player with `menu_on_action`. The plain default
(`addons/tessera_runtime/screens/start_menu/`, `TStartMenuScreen` on `TCursorScreen`) lists
`TStartMenu.entries()`, one `start_menu_entry.tscn` each; pad or click opens the entry's screen,
which returns to the menu when it closes; X or B closes it. It is not opaque, so the map stays
visible. A game's own menu scene can list only some entries in its own order (`entry_ids`), add
rows only it has (`own_entries`, `TStartMenuItem`: id, title, screen) and choose an entry with a
game action instead of a row (`shortcuts`, action to entry id, written in `shortcut_label` with the
action's button; signs the font lacks, such as the − button, are written plainly) or with a button
of the scene (`shortcut_buttons`, entry id to button, for touch; `shortcut_button_keys` writes the
action's button in a label of it, and an entry with a button is not written in `shortcut_label`). A
shortcut whose entry is hidden by its `visible_when` does nothing and its hint and button hide. Left empty, it lists every registered
entry except those with `listed` false (reached only by a shortcut or by naming them in `entry_ids`). `entry_icons` and `entry_selected_icons` (by entry id) put a scene's
own icons on the rows, the second while the row is selected (`TStartMenuEntryRow.show_icons`); the
Pokémon module's `TBw2GenderIcons` swaps in a girl's icons by the save's `player_gender`. Black 2's
field menu icons are imported by `tools/pokebw2/import_field_menu_icons.py` into
`addons/tessera_pokebw2/art/bw2/ui/start_menu/icons/` (`<name>.png` at rest, `<name>_selected.png`).
Test: `tests/ui/test_start_menu.gd`.

## Boot

`TGameBoot.ensure()` runs once per run (called by `TesseraMap` and by the first game screen). It
defines the built-in options and then calls `static func boot() -> void` of every
`tessera_boot.gd` found under `res://addons/` (the runtime's first, then modules'). Each area
ships its own boot script, in its own folder, that registers its screens, options, save sections,
menu entries and save previews. No shared list is edited and a module boots only if it is in the
build. `TGameBoot.booted()` lists what ran.

An area whose boot script names a class that is slow to compile ships `tessera_late_boot.gd`
instead. In the Pokémon module these are `battle/link`, `battle/wild`, `center`, `debug`,
`encounters`, `evolution`, `field` and `items`: each names the battle simulator (`TShowdownEngine`,
whose core, `battle.gd` and the scripts it names, takes about 1.3 s to compile on a desktop) or a
class that leads to it, and loading any one of them compiled the whole group, about 2.2 s, before
the first frame. The main scene (`TTitleBoot`), the title, its menu and Options call
`TGameBoot.begin()`, which runs only the plain boot scripts: all they need. The late ones are
compiled when the player chooses Continue or New Game, behind the loading screen (below):
`TGameBoot.load_late()` asks `ResourceLoader.load_threaded_request` for them, so they compile on a
loader thread while that screen animates, and when all are loaded their `boot()` runs on the main
thread, in path order, and the screens are warmed (`TGameScreens.warm`). The wait is there
whatever the title is or lasts (a game may open the title menu directly). `TGameBoot.ensure()`
still means "everything has booted": a map, a battle or a test that calls it before gets it all at
once. `TGameBoot.is_complete()` says whether the late ones ran.

A first version started the thread when the title showed, to use the title's time. While the
thread compiles, a script the main thread loads for the first time waits for it (Godot's script
cache is held): Options opened at the title menu stalled 2.2 s without a loading screen, and the
gain depended on how long the title lasts. It was moved behind the loading screen, which takes no
input, so nothing else is opened meanwhile.

Measured on the x86_64 Android emulator with the APK, cold starts of a new Pokémon-template game:
the title showed after 3.7–4.1 s before and shows after 1.8–1.9 s now (1.2–1.3 s of it the
engine's own start, under the boot splash); no frame of the title or its menu is over 22 ms.
The boot splash of a new game project is black, without the engine's logo
(`application/boot_splash/show_image=false`, `bg_color` black, in `templates/game_base`).

## Loading screen

Continue and New Game (`TTitleMenu`) go through `TGameLoading.run(tree, then)`. It opens the
screen `loading` (`TLoadingScreen`), which stays until everything is loaded: it starts the late
boot scripts (`TGameBoot.load_late`) and waits for them (`TGameBoot.is_complete`), loads the scenes of the screens still being warmed
(`TGameScreens.warm_for`, 8 ms of each frame; the battle screen is one), runs the tasks modules
registered with `TGameLoading.register_task` (each once per run, on the main thread, one a frame),
then calls `then`, which closes every screen as before. Without a screen `loading` it does it all
at once. A save `TSave.slot_info` cannot read fails before the loading screen. The title, the
title menu and Options call `TGameBoot.begin()`, not `ensure()`, so none of them compiles the late
ones. Every save section is registered by a plain boot script (the boxes' by `party`), so
reading a save does not depend on the late ones.

The screen fades in over the title menu (`fade_in_seconds`; it is not `opaque`, so the menu stays
drawn under it). When loading is done its `content` (the text and the icon) fades out
(`fade_out_seconds`), a black cover on a layer above the screens takes its place (as a warp's,
`TMapTravel`), `then` runs under it and the cover fades out over the game (`reveal_seconds`, after
`reveal_wait_frames` frames for the new scene to start): the map fades in after Continue, the
game's start after New Game. The three times are 16 frames by default, exported on the scene.
The touch pad is drawn above the cover and shows a few frames before the map does.

The Pokémon module's screen is `screens/loading/bw2_loading_screen.tscn`: black, "Cargando..."
(`BW2LOADING_TEXT`) and B2W2's wait icon in the bottom right corner (`res/graphics/time_icon`,
`src/system/time_icon.c` `WaitIcon`: 8 frames of 16x16, one every 16 frames as every caller passes,
drawn with the message window's colours; `tools/pokebw2/import_wait_icon.py`). B2W2 starts the
icon on a random frame; here it starts on the first. Its task is `TBw2WildBattle.warm_simulator`
(`TShowdownEngine.warm_up`, a battle of one turn on the main thread), which the first wild battle
ran before. It used to be Pikachu against Pikachu with only Thunder Shock, which Pikachu resists:
9 turns, 0.48–0.51 s on a desktop. Now Blastoise's Surf against a level 1 Rattata that only knows
Tail Whip, one turn: about 0.15 s, and a battle after it takes the same 64 ms as after the long one
(without any warm-up 158 ms; loading the Dex alone, 39 ms, leaves it at 113 ms). The worst frame of
the loading screen on the desktop went from 0.49–0.52 s to 0.14 s.

Closing the game while the thread compiles: `TGameQuit` calls `TGameBoot.stop_loading()`, which
waits for it (up to the 2.2 s) and runs the late boot scripts, so nothing is reported as failed to
preload and what they free at exit is registered.

Measured on the x86_64 emulator with the APK, 8 cold starts driven by a test autoload (New Game
once, then Continue seven times; no error logged in any): the loading screen shows 2.2–2.3 s
(2.35–2.43 s with its fades, and the cover is gone 0.26 s after the map is ready):
about 1.45 s compiling the late boot scripts (the wait icon turns, frames of 17 ms), then the
screens' scenes, then the simulator's warm-up, one frame of 0.52–0.56 s (the icon stands still
during it; measured before the warm-up became one turn, about a third of that on the desktop, not
measured again on the emulator). Continue puts the player on the saved map and cell with the saved party.

## Registries systems share

- `TStartMenu` (static): `register(id, title_key, screen_id, order, icon) -> Entry`; an `Entry`
  may also carry `action` and `visible_when`. `entries()` gives the visible ones by `order`.
  Orders: Pokédex 10 (later), party 20, bag 30, player card 40, save 80, options 90, debug 100.
- `TSavePreviews` (static): `register(id, scene_path, order)`; the root of a preview scene has
  `show_save(slot_info)`, where `slot_info` is `TSave.slot_info(slot)` (`{saved_at, sections:
  {id: summary}}`). The title menu and the save screen place what `build(slot_info)` returns.
- Screen effects (`effects/`): `TScreenEffects` (static) defines the settings `effects/enabled`,
  `clouds`, `colour`, `bloom` and `vignette` (all on by default, not described for the options
  screen), registers one debug entry each in the section `DEBUG_SECTION_EFFECTS` (`toggle` and
  `status` bound to the key) and puts `screen_effects.tscn` (or the scene the project setting
  `tessera/effects/scene` names, `TScreenEffects.scene_path`; Kuronia's template sets its own, which
  inherits it with a darker night and a calmer day: its own saturation, bloom, vignette, clouds,
  day tints and weather moods, measured against the art with the effects off; see
  `addons/tessera_kuronia/MAP_DESIGN.md`) (`TesseraScreenEffects`, a `CanvasLayer`
  at layer 1 with a full-screen rect whose material is `screen_effects.gdshader`) on the root. The
  node sets each uniform to its exported strength, or to zero when its setting is off, shows only
  over a `TesseraMap` with no opaque screen open, and gives the shader the camera's position every
  frame so cloud shadows stay in map pixels, and the window's stretch (`stretch_of`: the root's
  final transform with `canvas_items`) so the shader turns the window's pixels into the game's: lamps,
  windows and clouds stay on the map in a window larger than 640x360 (before, at 1280x720 they were
  drawn at half their place). The hour's light (`effects/day_time`): `TDayTime.hour()`
  (the device's clock, or the fixed `effects/hour` the debug entry cycles) samples the node's
  `day_tint` gradient; the tint multiplies the picture, `night` grows as the tint's luminance falls
  from `lights_from` to `lights_full`, and the shader adds up to 16 lights (`lights[]`: map pixel
  and radius; `light_colours[]`), the nearest to the view among the map's `TesseraLight` nodes,
  clamped at 1.25; saturation and contrast ease toward 1 as the tint darkens (`tint_calm`).
  Map tones (`map_tones`, a `TScreenMapTone` each): a map whose properties name a tone
  (`TMapProperties.tone`; the map editor's Colour tone) multiplies the tint, cloud shadows,
  saturation, contrast, brightness and bloom by that tone's, with any light and on top of the
  weather's mood, blended at the same pace. `SNOW` is the first: a map that is nearly all snow is
  over the bloom's threshold everywhere and the bloom (1.3 with the snow weather) burnt it to
  white, so the tone keeps a tenth of the bloom, lowers the brightness a little and raises the
  contrast so the trees stand off the ground (looked at with the snow forest map at 12, 18 and 22).
  Maps lit as indoors keep `indoor_bloom` (0) of the bloom: captures of the template's interiors
  (centre, mart, house, lab) showed their light floors, over the threshold almost everywhere, washed
  out by it.
  Lit windows (`TesseraWindowLight`, with the hour's light on, outdoors or in): up to 16, nearest to
  the view (`windows[]`: the glass's rectangle in map pixels; `window_colours[]`: colour and `glow`;
  `window_shapes[]`: `halo`, `throw_length`, `throw_spread`, `throw_energy`; `window_drops[]`),
  lit at `window_strength`, from `window_day` by day to 1 at full `night`. Where their light falls
  the picture is divided by the hour's tint and takes the light's colour instead: a soft halo on the
  wall, a gaussian pool on the ground from `drop` px under the glass, and the glass itself brightened
  in its own colours. Not in pokebw2 (its windows never light up); Oldale Town has its mart's and
  Pokémon Center's doors and its houses' windows lit (`OLDALE_WINDOWS` in
  `tools/pokebw2/build_opening_maps.gd`).
  Weather (`effects/weather`): outdoors, `TWeather.current(map)` picks a `TScreenWeatherMood` of the
  node's `weather_moods` (tint and multipliers of clouds, saturation, contrast, brightness and
  bloom); the mood showing moves toward it over `weather_blend_seconds`.
  A mood's `sun` (harsh sun) turns on the shader's sunlight: midtones rise (`c * (1 - c)`, so black
  and white stay, as pokeemerald's drought colour tables, `graphics/weather/drought/colors_N.bin`)
  with `sun_warmth`, breathing over `sun_period` instead of Emerald's 0.7 s pulse, plus faint rays;
  `TWeatherView` skips its own harsh sun tint while `TScreenEffects.draws_sun()`. B2W2's field has
  no sun to draw (`WEATHER_SUNNY` is a clear sky); its battle effect 058 stays in battles.
  The map's properties decide: `screen_effects` off hides the layer on that map, and
  `resolved_light()` (`light`, or by `kind` when `AUTO`) gives the hour's tint and clouds outdoors,
  neither indoors, and `underground_tint` with a stronger vignette for a cave. The app's map
  properties panel shows both (`APP_MAP_SCREEN_EFFECTS`, `APP_MAP_LIGHT`).
  The shader's `area` (the whole screen's UV in the game) is the part the map fills, for the
  vignette and the sun's rays.
  The app's map editor shows them too (`TMapScreenColours`, `app/map_editor/`; toolbar's sun button,
  "Colours as in the game", off by default, and an hour picker: dawn 6, day 12, dusk 18, night 22,
  the debug entry's hours): the same shader with the values of the project's own
  `screen_effects.tscn` (the app's when it cannot be loaded) and the light of the map's properties,
  over the map and its events and under the grid and the cursor (`TMapView`'s last `Pass`). The
  clouds are placed in map pixels at the view's offset and zoom and the bloom's radius grows with the
  zoom, so they look as in the game at any zoom. Not drawn there: the weather's mood, the lamps
  (`TesseraLight`) and lit windows (nodes the editor does not run).
  Tests: `tests/ui/test_screen_effects.gd`, `tests/app/test_editor_colours.gd` (the editor's).
- `TSettings` (static): `define(key, default, apply)`, `value(key)`, `set_value(key, value)`,
  `reset(key)`, `reset_all()`, `keys()`, `events().changed(key, value)`, file `user_path`
  (`user://tessera_settings.cfg`). Built in: `AUDIO_MASTER`, `AUDIO_MUSIC`, `AUDIO_SFX`,
  `AUDIO_AMBIENCE`, `AUDIO_UI`, `AUDIO_VOICE` (0..1), `DISPLAY_FULLSCREEN` (bool), `DISPLAY_SCALE`
  (`TesseraScreenHost.ScaleMode`), `TEXT_SPEED` (int); the Pokémon module adds `pokebw2/followers` (0..6, `FOLLOWERS.md`). Options belong to the player and the
  device, not to a save.
- `TAudio` (static): buses `MUSIC`, `SFX`, `AMBIENCE` (weather and map loops), `UI`, `VOICE`
  (cries), created at run time when the layout lacks them; `set_volume(bus, 0..1)`, `volume(bus)`.
  Every player node sets `bus` to one of them.

## Art and created projects

A project created by Tessera gets `templates/game_base` (and a module's template) copied to its
root and the addons copied to `addons/`. So a path under `res://templates/...` exists in this
repository but not in a created project. Art that a screen or any addon file references by path
lives inside the addon (`addons/tessera_pokebw2/art/...`), never under `templates/`. Game content
looked up at run time (Pokémon sheets, item icons, message frames) may stay in the template only
when the code searches both `res://assets/...` and `res://templates/<module>/assets/...`.

- `tests/app/test_addon_paths.gd` fails when an addon line names `res://templates/` without the
  `res://assets/` alternative.
- `tools/check_project_screens.sh` creates a Pokémon project as Tessera does (in
  `~/.cache/tessera_tests/project_check/`), imports it, and opens every registered screen inside it,
  failing on any error (a missing image shows as "Resource file not found"). Run it after adding a
  screen.

## The game owns its screens

Screens are final systems, not samples, and a game redesigns them. So a project created by
Tessera (or a demo project) gets its own copy of every screen: `TScreenEject` (`app/services/`)
copies each screen's scene folder from the project's addons to `res://screens/<id>/`, with its
scenes, resources and art, but without its scripts, which stay in the addon so the behaviour keeps
coming from Tessera. Module art folders go to `res://screens/art/`. Inside the copies every path to
a copied file points at the copy and the UIDs of the originals are dropped. The project setting
`tessera/screens/<id>` makes the game open its copy. The game edits `res://screens/` freely;
updating the addon never touches it.

- Which screens: `TScreenEject.RUNTIME_SCREENS` (options, start_menu, message, name_input,
  gender_select) and a module's `SCREENS` / `ART` in its `app/modules/<module>/module.gd`
  (template), the module's replacing the runtime's with the same id. The debug menu is
  not copied.
- **Adding a screen**: register it in its boot script AND add it to `RUNTIME_SCREENS` or the
  module's `SCREENS`. `tests/app/test_screen_eject.gd` fails when a registered screen is missing
  from them or points at another scene.
- A screen's scene and its own parts live in one folder (that folder is what is copied); shared
  components used by several screens (the Pokémon picture, theme resources) stay in the addon.

## Godot names to avoid on classes

A static function of a `class_name` script named like a method of `GDScript` / `Resource` is not
called: `TStepEffects.reload()` reloaded the script and `TBw2Debug.duplicate()` duplicated it.
Avoid `reload`, `duplicate`, `new`, `get_script`, `set_meta` and the like for static functions.

## Static registrations: named functions only

Register script commands, specials and other static callbacks with named static functions, never
lambdas (`func(...) -> ...:` written inline): a lambda kept in a static dictionary until the game
quits made Godot crash on exit ("double free or corruption") once the game had booted. Lambdas a
command returns as its wait are fine; they do not outlive the script.

## Fonts

Pixel fonts for Pokémon screens, in `addons/tessera_pokebw2/fonts/`. They are the TrueType fonts
of Pokémon Essentials (from the user's Essentials base, `Fonts/`), ordinary fonts that take their
colour, outline and shadow from the theme or a `LabelSettings` like any other:

| File | Looks like | Native size | At 2x | Used for |
|---|---|---|---|---|
| `power_clear.ttf`, `power_clear_bold.ttf` | the DS games' text | 13 | 26 | dialogue, general text |
| `power_green.ttf` | Emerald / FireRed text | 12 | 24 | the Emerald message box |
| `power_green_narrow.ttf` | tall and narrow | 12 | 24 | menus: options, summary, party, bag |
| `power_green_small.ttf` | small and wide | 9 | 18 | small labels |

- Use them only at whole multiples of the native size (the size at which one font pixel is one
  screen pixel); screens are 640x360 with DS art at 2x, so the 2x sizes are the usual ones.
- Their import settings turn off antialiasing, hinting and subpixel positioning, so they stay
  sharp. Keep that when adding a font.
- `power_green_narrow.ttf` and `power_green_small.ttf` draw the lowercase "m" like "n" and "w"
  like "u" (it is how the files are drawn, at every size and with any hinting): use them only
  for capitals and digits (the options screen, "Lv." and HP numbers). Text with lowercase
  letters uses `power_clear.ttf` or `power_green.ttf`.
- A shadow is a `LabelSettings` shadow (offset of one font pixel: 2 at 2x), not a second label.
- Black 2 / White 2's own fonts were extracted first as bitmap fonts whose glyphs are stored in
  key colours (letter red, shadow green) and need a shader to be painted; the user found them
  fragile and asked for these instead. They are no longer in the repo.

Runtime (`rpg`) screens take their font from the theme, so a module or a game sets it without the
runtime naming a Pokémon asset.
