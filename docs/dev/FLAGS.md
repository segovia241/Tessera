# Game flags

Named values of the save game that systems read to gate features and that the debug menu edits.
Code: `addons/tessera_runtime/flags/` (`TGameFlags`, `TDebugFlags`, `tessera_boot.gd`), storage in
`addons/tessera_runtime/save/t_game_state.gd`, the Pokémon module's flags in
`addons/tessera_pokebw2/flags/` (`TBw2Flags`). Tests: `tests/save/test_game_flags.gd`,
`tests/pokebw2/test_bw2_flags.gd`. Capture: `tests/ui/scene_lib/capture_flags.gd`. Guide for game
makers: `docs/user/FLAGS.md`.

Reference: NoomEngine's `addons/nova_rpg/game/game_flags.gd` (named values with a project setting
default, a label, bool or int with a range, stored in the save, DEBUG > Flags).

## A registry over the save, not a second store

A definition does not own a value: it describes one value that `TGameState` already keeps, by the
same name scripts use. So `setflag FLAG_BADGE01_GET` works on a defined flag with no new command, a
flag a script set before anyone defined it keeps working, and saves need no migration.

| Kind (`TGameFlags.Kind`) | Stored as | Script commands |
|---|---|---|
| `SWITCH` | `TGameState` flag (`flag`, `set_flag`) | `setflag`, `clearflag`, `checkflag`, `flag()` |
| `NUMBER` (`min_value`, `max_value`, `step`, `presets`) | `TGameState` variable (`get_var`, `set_var`) | `setvar`, `addvar`, `subvar`, `compare`, `var()` |
| `CHOICE` (`choices`: value and label key each) | `TGameState` variable | the same |
| `TEXT` (`max_length`) | `TGameState` text (`get_text`, `set_text`), new | `setstringvar`, `bufferstringvar`, `{TEXT_X}` in messages |

Only saved names can be defined: `FLAG_TEMP_*`, `VAR_TEMP_*` and the memory variables
(`VAR_RESULT`, `VAR_0x8000`...) are not looked up.

`Definition`: `name`, `kind`, `base_default`, `label_key`, `description_key`, `section` (a
translation key), `owner` (`TGameFlags.OWNER_RUNTIME` or a module id such as `&"pokebw2"`),
`order`, and per kind the fields above. `default_value()` is the project setting
`tessera/flags/<name>` when it exists, else `base_default`, coerced to the kind (numbers clamped,
an unknown choice gives the default). `coerce(value)`, `label()`, `description()`,
`choice_text(value)`, `registered` (false for the ones `describe` makes up).

## API (`TGameFlags`, static)

| Call | What |
|---|---|
| `define_switch(name, default, label_key, section, owner)`, `define_number(name, default, min, max, ...)`, `define_choice(name, default, choices: Dictionary[int, String], ...)`, `define_text(name, default, ..., max_length = 12)` | Add or replace a definition; return it to set `description_key`, `step`, `presets` |
| `define_section(key, order)` | Where a section goes (lower first; undefined sections at 1000) |
| `definition(name)`, `is_defined`, `undefine`, `definitions()`, `sections()`, `in_section(key)`, `clear()` | The registry |
| `describe(name, kind)` | The definition, or a made-up one for a value nobody defined (switch off, number 0..65535, empty text) |
| `flag(name)`, `number(name)`, `text(name)`, `value(name, kind = -1)` | Current values (numbers kept in range) |
| `set_value(name, value, kind = -1)`, `reset(name, kind)`, `is_stored`, `is_changed`, `value_text`, `format_value(definition, value)` | Change, forget, compare, show |
| `undefined_flags()`, `undefined_vars()`, `undefined_texts()` | What the save holds that nobody defined, sorted (the debug menu's "Script flags") |
| `events()` | `changed(name, value)` for any flag, variable or text of the save whose value changes; `reloaded()` on a new game or a loaded save |
| `default_flag(name)`, `default_number(name, fallback)`, `default_text(name, fallback)` | What `TGameState` falls back to |

`kind = -1` means "the definition's kind, or a switch when undefined".

## How defaults reach scripts

`TGameState` asks `TGameFlags` for the default whenever the save has no value of its own:
`flag(name)` returns `default_flag(name)`, `get_var(name, default)` returns `default_number(name,
default)` (a definition wins over the caller's fallback), `get_text` the same. So `checkflag`,
`goto_if_set`, `if (flag(...))` and `var(...)` see defaults with no change to the VM.

What is stored keeps the save small and older saves valid:

- A flag set on is stored `true`. Set off, it is erased, unless its default is on: then `false` is
  stored, so a cleared default-on flag stays off. `write()` adds `flags_off` next to `flags`.
- A variable is erased when set to 0 and its default is 0; otherwise the value is stored, even 0.
- A text is erased when set empty and its default is empty. `write()` adds `texts`.
- `has_flag`, `has_var`, `has_text` tell whether the save has its own value; `forget_flag`,
  `forget_var`, `forget_text` drop it (what "Reset to default" does). `flag_names()` lists the flags
  that are on.

Every setter compares the value before and after and emits `TGameFlags.events().changed` only when
it changed; `reset()` and `read()` emit `reloaded`. Saves without `flags_off` or `texts` load as
before.

## Built-in flags

| Name | Owner | Section | Default | Read by |
|---|---|---|---|---|
| `FLAG_SYS_B_DASH` (`TGameFlags.RUNNING`) | runtime | `FLAGS_SECTION_PLAYER` | on | `TesseraPlayer._apply_running`: the controller may run only with `can_run`, the map's `allow_running` and this flag; it listens to `changed` and `reloaded`, so it applies at once |
| `FLAG_BADGE01_GET`..`FLAG_BADGE08_GET` | pokebw2 | `BW2_FLAGS_SECTION_BADGES` | off | `TBw2Flags.has_badge(n)`, `badge_count()`, the special `GetBadgeCount` |
| `FLAG_CAN_SURF` (`TBw2Flags.CAN_SURF`) | pokebw2 | `BW2_FLAGS_SECTION_FIELD` | on | `TBw2Surf.allowed` (with `required_flag`, still supported) |
| `FLAG_FIELD_MOVES_WITHOUT_LEARNING` (`TBw2Flags.FIELD_MOVES_WITHOUT_LEARNING`) | pokebw2 | `BW2_FLAGS_SECTION_FIELD` | off (on in the Kuronia template) | `TBw2FieldMoves.user`: a party Pokémon that can learn a field move uses it without knowing it (`FIELD_MOVES.md`) |
| `FLAG_SURF_RUN` (`TBw2Flags.SURF_RUN`) | pokebw2 | `BW2_FLAGS_SECTION_FIELD` | off (on in the Kuronia template) | `TPlayerController.swim_run_allowed`: the run button held while surfing goes at `swim_run_speed` (`FASTER`), twice the surfing speed; B2W2 and Emerald surf at one speed (`SURF.md`) |
| `FLAG_SYS_POKEMON_GET`, `FLAG_SYS_POKEDEX_GET`, `FLAG_SYS_DEXNAV_GET`, `FLAG_SYS_TOWN_MAP_GET`, `FLAG_SYS_PC_GET`, `FLAG_SYS_LINK_GET` (`TBw2Flags.MENU_FLAGS`) | pokebw2 | `BW2_FLAGS_SECTION_MENU` | on (off in the Kuronia template) | `TStartMenuScreen.entry_flags` of a pause menu scene that names them (Kuronia's): the party, the Pokédex, the DexNav, the map, the PC boxes and the link menu show only while their flag is on. Named as pokeemerald's `FLAG_SYS_POKEDEX_GET` |
| `FLAG_NO_ENCOUNTERS` (`TBw2Flags.NO_ENCOUNTERS`) | pokebw2 | `BW2_FLAGS_SECTION_FIELD` | off | `TBw2Encounters.is_active`: on, walking never meets wild Pokémon (the debug menu's Wild encounters switch) |
| `VAR_REPEL_STEP_COUNT` (`TBw2Flags.REPEL_STEPS`, number 0..255) | pokebw2 | `BW2_FLAGS_SECTION_FIELD` | 0 | `TBw2Encounters`: Repel's steps, one less each step (`WILD_ENCOUNTERS.md`) |
| `VAR_LEVEL_CAP` (`TBw2LevelCap.CAP`, number 0..100), `FLAG_LEVEL_CAPS`, `VAR_LEVEL_CAP_EXP` (choice) | pokebw2 | `BW2_FLAGS_SECTION_LEVEL_CAP` | 0, on, none | `TBw2LevelCap`: the level cap (`pokebw2/CHALLENGE.md`) |
| `FLAG_NUZLOCKE` and its clauses `FLAG_NUZLOCKE_*`, `VAR_NUZLOCKE_DEAD` | pokebw2 | `BW2_FLAGS_SECTION_NUZLOCKE` | off, clauses on (`FLAG_NUZLOCKE_NO_REVIVE` off), 0 | `TBw2Nuzlocke` (`pokebw2/CHALLENGE.md`) |
| `FLAG_RANDOMIZER`, `FLAG_RANDOM_*`, `VAR_RANDOMIZER_SEED`, `VAR_RANDOMIZER_MAX_DEX` | pokebw2 | `BW2_FLAGS_SECTION_RANDOMIZER` | off, see the page, 0, 0 (every species) | `TBw2Randomizer` (`pokebw2/CHALLENGE.md`) |

The runtime's definitions are made by `TGameFlags.ensure_builtin()`, which every lookup calls, so
the running gate works even in code that never ran `TGameBoot` (tests that build maps by hand).
Module definitions come from the module's boot script.

Names follow pokeemerald (`include/constants/flags.h`): `FLAG_BADGE0N_GET`, `FLAG_SYS_B_DASH`
(received the Running Shoes). pokebw2 keeps badges as bits of the trainer info
(`TrainerCardHasBadge`, `getBadgeCount`) and has no Surf flag (`EventSurfCall_Check` checks no
badge), hence `FLAG_CAN_SURF` on by default. Nothing else in the code had a gate to put behind a
flag: followers are a device option (`TSettings`), the map's `allow_running` is map data.

## Debug menu (`TDebugFlags`)

Registered by `addons/tessera_runtime/flags/tessera_boot.gd` as `flags` in `DEBUG_SECTION_GAME`
(order 35; status: how many definitions). Everything is built when its submenu opens, from named
static functions with bound `(name, kind)` arguments (no lambdas in the registry).

- Root: one entry per section under the header `DEBUG_FLAGS_DEFINED` (status: switches on / total,
  or the count), then "Script flags" under `DEBUG_FLAGS_SCRIPTS`. Headers in a submenu come from
  `Entry.section`, which `TDebugScreen` already groups by.
- A section: one row per definition (`entry_for`), status `value_status` (the value, ` *` when it is
  not the default), then "Reset to default".
  - Switch: the action flips it and returns `NAME = value`.
  - Number: a submenu: the name (status "default: X", the action returns the description), the
    four steps times `step`, minimum, maximum, `presets` (or up to four of 1, 5, 10, 50, 100, 1000
    inside the range), "Reset to default (X)".
  - Choice: a submenu: the name, one row per choice (status "current" on the chosen one), reset.
  - Text: the action opens `name_input` (`prompt` `DEBUG_FLAGS_TEXT_PROMPT`, the current text,
    `max_length`, empty allowed, cancel allowed) and `closed` sets the value (`apply_text`).
- "Reset to default" lists the definitions of the section that are stored or changed, each
  resetting one, and "Reset the whole section".
- "Script flags": `undefined_flags()` as switches, `undefined_vars()` as numbers 0..65535 and
  `undefined_texts()` as texts, under their headers, through `describe`.

## Not done

- Flags are per local save; multiplayer does not sync them (as the rest of `TGameState`).
- Map flags (`FLAG_TEMP_*`) and temporary variables are not listed in the debug menu.
- `{TEXT_X}` is read by `TMessage` from the save; there is no `bufferstringvar` for numbers stored
  as text or comparison of texts in scripts.
