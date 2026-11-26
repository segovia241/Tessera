# Debug menu

A menu for developers and game makers, reachable from anywhere in a running game. Code:
`addons/tessera_runtime/screens/debug/`. Test: `tests/ui/test_debug_menu.gd`. Captures:
`tests/ui/scene_lib/capture_options.gd` (`debug*.png`).

## Availability

`TDebugMenu.available()` is true in a debug build (`OS.is_debug_build()`: the editor, a debug
export) or when the project setting `tessera/debug/menu` is true (a release export that keeps the
menu). When it is false nothing opens it: `TDebugMenu.open()` returns null, the hotkey does
nothing, the in-game menu hides its entry and the screen closes itself if opened by id.
`TDebugMenu.ignore_debug_build` makes a debug build behave as a release one (tests).

Demos always have it: a demo played inside Tessera (`TDemoSession`) sets the setting while it
runs and installs the hotkey, and a demo project built by `TDemoRunner` gets
`tessera/debug/menu=true` in its `project.godot`, so it works in any build of Tessera.

## Opening it

- `TDebugMenu.hotkey` (F6) opens it over whatever is shown and closes it again, together with
  anything opened from it. `TDebugMenu.install()` adds the listener (`TDebugHotkey`, a node named
  `TesseraDebugHotkey` under the root, processing even while paused); the debug boot script calls
  it when the menu is available.
- The in-game menu: `TStartMenu` entry `debug`, order 100, visible only when available.
- Code: `TDebugMenu.open(tree)`, `close()`, `toggle(tree)`, `is_open()`.

## Adding an entry

From the `tessera_boot.gd` of the system that owns it:

```gdscript
TDebugMenu.register(&"party.heal", "DEBUG_PARTY_HEAL", "DEBUG_SECTION_PARTY", TParty.heal_all, 200)
```

- `register(id, title_key, section, action, order = 0) -> Entry`. `section` is the translation key
  of the header the entry goes under; entries with the same key share it. `action` takes no
  arguments; a `String` it returns is shown at the bottom of the menu as the result (translate it
  yourself). A later `register` with the same id replaces the entry; `unregister(id)` removes it.
- Order: entries are sorted by `order`, then id; a section sits where its first entry does. The
  built-in entries use 10 to 70, so use 100 and up to come after them.
- On the returned `Entry`: `status` (a `Callable` returning the text shown at the right of the
  row, such as on/off) and `visible_when` (a `Callable` returning bool).
- `register_menu(id, title_key, section, entries_from, order)`: the entry opens a submenu.
  `entries_from` returns `Array[TDebugMenu.Entry]` each time it opens; build them with
  `TDebugMenu.make(title_key, action, title_args)` or `TDebugMenu.make_named(title, action)` (a
  name that is not translated: an id, a file). Bind arguments with `Callable.bind`.
- An action that leaves the menu calls `TDebugMenu.close()` (or `TGameScreens.close_all()`)
  itself; otherwise the menu stays open and refreshes its rows.
- `TDebugMenu.tree()` gives the `SceneTree` to static code.
- Use named static functions for `action`, `status`, `visible_when` and `entries_from`. A lambda
  made in one script and kept in the registry crashed Godot 4.7.2 on exit ("double free").
- Keys go at the end of `runtime.csv` (or the module's CSV), `en` and `es`.

## Built-in entries (`TDebugBuiltin`)

| Id | Section | What it does |
|---|---|---|
| `save` | `DEBUG_SECTION_GAME` | `TSave.save_game(map, slot)` with the current `TesseraMap`, or `TSave.save_slot(slot)` without one. A submenu of slots when `tessera/save/slots` is above 1 |
| `load` | `DEBUG_SECTION_GAME` | Loads the slot and travels to its map (`TSave.continue_game`), closing every screen. Stays in the menu with a message when the slot is empty or its map is missing |
| `language` | `DEBUG_SECTION_GAME` | Submenu: system and every available language; shows the current one |
| `test_map` | `DEBUG_SECTION_GAME` | "Go to the test map": travels to `test_map.tscn` beside the current map, else `res://maps/test_map.tscn` (`TDebugBuiltin.test_map_path()`), where the scene places its player. Hidden when there is none (`docs/user/TEST_MAP.md`) |
| `maps` | `DEBUG_SECTION_GAME` | "Go to a map": a submenu of the scenes in the current map's folder and in `res://maps`; each travels there (`TMapTravel.travel` with no warp; a scene change when no map is playing) |
| `flags` | `DEBUG_SECTION_GAME` | `TDebugFlags` (`addons/tessera_runtime/flags/`): every `TGameFlags` section and the flags scripts set, to see, change and reset them (`FLAGS.md`) |
| `screens` | `DEBUG_SECTION_SCREENS` | Submenu: every id registered with `TGameScreens.register` (except `debug`); closes the menu and opens it with no arguments |
| `title` | `DEBUG_SECTION_SCREENS` | Closes every screen and opens `title`. Hidden until a `title` screen is registered |
| `fullscreen` | `DEBUG_SECTION_DISPLAY` | Flips `TSettings.DISPLAY_FULLSCREEN`; desktop only |
| `fps` | `DEBUG_SECTION_DISPLAY` | `TDebugMenu.set_fps_visible(on)`: `fps_overlay.tscn` (`TDebugFps`, a `CanvasLayer` at layer 110) |

The screens submenu lists registered defaults; a screen that exists only as a
`tessera/screens/<id>` project setting is not listed. Screens that need arguments open without
them.

## Screen

`debug_screen.tscn` + `TDebugScreen` (extends `TCursorScreen`, see `OPTIONS.md`): exported
`title_label`, `rows`, `status_label`, `back_button`, `cursor`, `scroll`, `section_scene`
(`debug_section.tscn`, `TDebugSectionHeader`) and `entry_scene` (`debug_entry.tscn`,
`TDebugEntryRow`: `button`, `title_label`, `status_label`, `submenu_mark`). A submenu is the same
screen opened with `args.menu` set to the entry. `run(entry)` is what a row does when chosen. It
uses `options_theme.tres`.

## Pokémon entries (`addons/tessera_pokebw2/debug/`)

`TBw2Debug`, registered by the module's boot script, adds the section `DEBUG_SECTION_POKEMON`:

| Id | What it does |
|---|---|
| `pokebw2.party` | The party (status: size). Each member opens its own menu: species and stats, level +1 / +10 / -1 / -10 and set to 5 / 50 / 100, heal, faint, status problem, shiny, gender, nature, held item, moves (per slot: any move of the dex, or forget it; restore PP), IVs to 31 or 0, clear EVs, change species, move up / down, duplicate, delete. "Add a Pokémon" lists every species of the dex by first letter and adds it at level 50. "Empty the party". |
| `pokebw2.bag` | One entry per pocket with how many items it holds. A pocket lists its items (status: quantity), each with add 1 / 10 / 99, remove 1 / 10 / 99, remove all; "Add an item" lists every item of that pocket by first letter. "Empty the bag" keeps the money. |
| `pokebw2.money` | +1000, +100000, -1000, set to 0 (never below 0). |
| `pokebw2.heal` | Heals the whole party. |
| `pokebw2.followers` | How many party Pokémon follow (status: the option); entries set it to 0..6. |
| `pokebw2.encounters` | Wild encounters (status: on/off): a wild battle now, the switch `FLAG_NO_ENCOUNTERS`, the current map's table (a section per kind with its rate, a row per slot with its chance) and the current chance (`TBw2EncounterDebug`, `WILD_ENCOUNTERS.md`). |

Every list is built when its submenu opens, and a submenu rebuilds when the one above it closes
(`TDebugScreen._resumed`), so it always shows the current party and bag. Changes go through
`TParty.current()` / `TBag.current()` and emit their `changed` signals, so open screens update.
Long lists (more than 40) are split by first letter. Test: `tests/pokebw2/test_bw2_debug.gd`.

Note for anyone adding entries: do not name a static function of a registry class `duplicate`
(or any other `Resource` method). `MyClass.duplicate` is then the script resource's own
`duplicate()`, which copies the script and fails with "hides a global script class".

## Opening every screen ("Open a screen")

"Open a screen" lists every registered game screen, so each one can be seen from a demo or from a
created project (debug builds; release builds with `tessera/debug/menu=true`). A screen that needs
data to show anything gets **samples**: `TDebugBuiltin.register_sample(label, screen_id, opener)`,
where `opener(tree: SceneTree)` opens the screen the way the game would and may return a text to
show instead (for example "Open it on a map."). A screen with samples is listed through them; one
without opens with no arguments. Labels are `<screen id>` or `<screen id> · <variant>`.

- Runtime samples (`TDebugBuiltin.register_samples`): `message`, `name_input · player`,
  `name_input · box`, `place_name` (the current map's name).
- Pokémon samples (`TBw2Debug.register_samples`): `party · field`, `party · choose`, `summary`,
  `name_input · nickname` (these add a Snivy when the party is empty), `season_banner` (on a map) and
`field_move_cut_in` (the cut-in with the first party Pokémon), `encounter_transition · grass / dark grass / water / cave` (the wild battle transition over the screen, then it fades away).
- **Adding a screen**: if it needs arguments, or is not a `TGameScreen` (an overlay such as the
  banners), register a sample next to it. `tests/pokebw2/test_debug_screens.gd` opens every entry on
  a map and fails when one shows nothing; `tools/check_project_screens.sh` does the same inside a
  created project.

## Look

The runtime's `debug_screen.tscn` is plain (it takes its font from the theme). The Pokémon module
registers its own scene for `debug` (`addons/tessera_pokebw2/screens/debug/`), drawn like the
B2W2 options screen: the grid, the title bar (title on the left, the last action's text on the
right), the options rows at 2x with their selected art (rows set `selected_frame`, so the screen
draws no cursor over them) and the return button. Row text uses Power Clear 26, because entries
show names with lowercase letters; headings use the narrow capitals font like the options screen.
