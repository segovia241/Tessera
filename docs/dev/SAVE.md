# Save system

Code: `addons/tessera_runtime/save/`. Tests: `tests/save/test_save.gd`.

## Pieces

| Class | Role |
|---|---|
| `TSaveSection` | Base class of one part of a save. A system subclasses it and registers it. |
| `TGameState` | The section every game has (`tessera.state`): flags (with `flags_off` for flags cleared over a default that is on), variables, texts, map flags, play time, location. Values never set read as their `TGameFlags` default (`FLAGS.md`). |
| `TSaveFile` | Encodes, checks and writes one file; keeps a backup. |
| `TSave` | Static API: section registry, slots, save, load, continue. |

There is no autoload. `TSave` is static like `TLocale`. `TesseraMap.build()` calls
`TSave.map_started(map)` before `map_ready`.

## Sections

```gdscript
class_name PartySection
extends TSaveSection

func _init() -> void:
	id = &"pokebw2.party"
	version = 1

func reset() -> void: ...
func write() -> Dictionary: ...
func read(data: Dictionary) -> void: ...
func migrate(data: Dictionary, from_version: int) -> Dictionary: ...
func summary() -> Dictionary: ...
```

- `id`: unique; module sections start with the module name (`pokebw2.`).
- `reset()`: new-game values. Called by `TSave.new_game()`, by a load whose file has no data for
  the section, and when a section registers with no saved data waiting.
- `write()` / `read()`: plain data only (numbers, strings, vectors, packed arrays, arrays,
  dictionaries). `read()` must accept missing or wrongly typed keys.
- `version` / `migrate()`: raise `version` when the shape of `write()` changes; `migrate()` gets a
  deep copy of the old data and the version it was saved with, and returns the current shape.
- `summary()`: small data stored next to the section and returned by `TSave.slot_info()` without a
  full load (for a Continue screen: play time, badges, Pokédex count).

## TSave API

| Call | Result |
|---|---|
| `state() -> TGameState` | The always-registered game state. |
| `register_section(section) -> Error` | `OK`; `ERR_INVALID_PARAMETER` (no id, version < 1); `ERR_ALREADY_EXISTS` (another section with that id); `ERR_FILE_UNRECOGNIZED` (data waiting for it is from a newer version). If the loaded save holds data for it, the section reads it now. |
| `unregister_section(id)` | Removes a section (never `tessera.state`). |
| `get_section(id)`, `section_ids()`, `kept_section_ids()` | Lookup; ids of sections kept for missing systems. |
| `slot_count()` | `tessera/save/slots`, default 1 (BW2 has one save). |
| `has_save(slot)`, `slot_info(slot)`, `delete_slot(slot)` | `slot_info` returns `{saved_at, sections: {id: summary}}`, or `{}`. |
| `new_game()` | Resets every section and drops kept data. |
| `save_slot(slot) -> Error` | Writes every section plus kept data. |
| `load_slot(slot) -> Error` | `ERR_FILE_NOT_FOUND`, `ERR_FILE_CORRUPT`, `ERR_FILE_UNRECOGNIZED` (a section from a newer version), `ERR_PARAMETER_RANGE_ERROR`. On any error nothing changes. |
| `capture_location(map, player = null) -> bool` | Records map scene, cell, facing, elevation and whether it surfs (`TActor.swimming`, saved as `swimming`) of the player (the map's first `TesseraPlayer` by default). |
| `save_game(map, slot)` | `capture_location` + `save_slot`. |
| `continue_game(tree, slot) -> Error` | `load_slot`, then changes to the saved map scene. When that map starts, the player is placed on the saved cell and facing (once; skipped if the cell is now outside the map or blocked), surfing again when it was saved surfing and the cell is still water (B2W2 saves `PlayerState.exState`; `docs/dev/SURF.md`). |
| `map_started(map)` | Called by `TesseraMap`: clears map flags and applies a pending location. |

## Module data without the module

Sections in a file that no registered section claims are kept as they are (`kept_section_ids()`)
and written back on the next save. A save made with `pokebw2` loads in an `rpg`-only build, the
player keeps playing and saving, and the Pokémon data is still there when the module comes back.
A module that registers after the load receives its data at registration.

## File format

`slot_<n>.tsav` in `TSave.directory` (default `user://saves`):

| Bytes | Content |
|---|---|
| 0–3 | `TSAV` |
| 4–7 | format (u32, currently 1) |
| 8–11 | body size (u32) |
| 12–43 | SHA-256 of the body |
| 44– | body: `var_to_bytes({saved_at, sections: {id: {v, d, s}}})` |

- The body is decoded with `bytes_to_var`, which refuses objects: a save cannot run code.
- Writes go to `.tmp`, are read back and compared, then the current file becomes `.bak` (only if
  it is valid) and `.tmp` becomes the file. Loading falls back to `.bak` when the file is
  damaged. BW2 also keeps two copies of its save.

## Multiplayer

A save belongs to the local player: its flags, variables and location. A guest saves its own
progress while on the host's map. Which world state is shared is open (roadmap M1-15).

## Not done yet

- Save and Continue screens, title screen (roadmap M1-13 UI, M1-14).
- Script-local temporary work (M0-02, needs the script VM).
- Saving when a phone app is paused: not BW2 behavior; would be an opt-in setting.
