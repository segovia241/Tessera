# Map properties and data layers

How a Tessera map stores what is not drawn: its properties (`TMapProperties`, `TBw2MapProperties`)
and its per-cell data (the data layers). Both come from NoomEngine, the user's previous engine,
where they lived on the `RpgMap` node (`addons/nova_rpg/rpg_map.gd`), on the player
(`map_allows_running`, `map_allows_cycling`) and in the `Permissions` layer. Game maker guides:
`docs/user/MAP_PROPERTIES.md`, `docs/user/MAPS_AND_COLLISION.md`,
`docs/user/pokebw2/MAP_PROPERTIES.md`. The banners shown on arrival: `docs/dev/PLACE_NAME.md`.

## Where each property lives

The split follows `docs/dev/MODULES.md`: what any grid RPG needs is in `TMapProperties`
(`addons/tessera_runtime/maps/t_map_properties.gd`), what only Pokémon games need is in
`TBw2MapProperties` (`addons/tessera_pokebw2/maps/t_bw2_map_properties.gd`). Existing names and
behaviour are kept; the new fields were added after them.

### NoomEngine to Tessera

| NoomEngine (`RpgMap` unless noted) | Tessera | Where | Notes |
|---|---|---|---|
| `map_name` (translation key) | `place_name_key` | rpg | `place_name()` gives the translated text |
| `name_icon` | `place_icon` (new) | rpg | the B2W2 crests are in `templates/pokebw2/assets/bw2/ui/place_name/icon_*.png` |
| `show_map_name` | `show_place_name` | rpg | |
| `place_display` (Never, Always, Only on continue, Never on continue) | `place_display` (new, `PlaceDisplay`) | rpg | `place_name_allowed(continuing)`, B2W2's `CheckPopupPlaceNameDispAuto` |
| `name_popup_scene` | `place_name_scene` (new) | rpg | empty: the screen id `place_name` |
| `music` (`RpgMusicTrack`: stream, volume, loop offset, title) | `music`, `music_volume_db` | rpg | the loop offset is the stream's own (import settings); the title has no use yet |
| `weather` (`RpgWeather.Kind`) | `weather` (`Weather`) | rpg | NoomEngine's gusty rain → `DOWNPOUR`, flutter and diamond dust → `SNOW`, sunny → `HARSH_SUN` |
| `weather_fade_time` | `weather_fade_time` (new) | rpg | stored; no weather effects yet |
| `environment` (ground, cave, indoor) | `kind` (rpg) and `battle_environment` (new, pokebw2) | both | indoor → `Kind.INDOOR`, cave → `Kind.UNDERGROUND`; `TBw2MapProperties.environment()` derives it from `kind` unless set |
| `post_fx` | `screen_effects` (new) | rpg | stored; no screen effects yet |
| — | `tone` (`Tone`: none, snow; new) | rpg | the colours the screen effects take for the map's ground (`TScreenMapTone`, GAME_SHELL.md) |
| `post_fx_material` | not ported | | a material belongs to the effects system when it exists |
| `b2w2_camera`, `camera_settings` | not ported | | Tessera has no B2W2 perspective camera; `TesseraMap.camera_zoom` and `camera_margin` are the camera of a map |
| `sound_effects` | `sound_effects` (new), `sound(name)` | rpg | |
| `party_followers` | `allow_followers` (new, rpg) and `party_followers` (new, pokebw2) | both | a following companion is generic, party Pokémon are not. `allow_followers` off: no line at all; `party_followers` off: no Pokémon, the companion still follows (`FOLLOWERS.md`) |
| `start_menu_items` | not ported | | the in-game menu is `TStartMenu`, per game, not per map |
| `connections` (`RpgMapConnection`: direction, map, offset) | `connections` (`TMapConnection`: side, map, offset) | rpg | same values (down 1, up 2, left 3, right 4) |
| `encounter_table` (`EncounterTable`) | `encounter_table` (id) | pokebw2 | the file `res://assets/encounters/<id>.tres`, read by `TBw2Encounters` (`WILD_ENCOUNTERS.md`) |
| `wild_encounters` | `wild_encounters` (new) | pokebw2 | off: no walking encounters |
| `season_encounter_tables` | `season_encounter_tables` (new, ids), `encounter_table_for(season)` | pokebw2 | |
| `seasonal` | `seasonal` (new), `is_seasonal()` | pokebw2 | indoor maps never change, as `RpgMap.is_seasonal` |
| `season_textures` | `season_textures` (new) | pokebw2 | stored; tiles do not change with the season yet |
| `evolution_flags` | `evolution_flags` (new) | pokebw2 | |
| `dynamax_zone` | `dynamax_zone` (new) | pokebw2 | |
| `script_file`, `map_scripts_label` | `TesseraMapScripts` node | rpg | scripts are a node of the map, `docs/dev/SCRIPTING.md` |
| `warm_distance` | `TMapNeighbors` | rpg | neighbours are prepared in the background as soon as the map starts |
| `rng_seed` | `TesseraMap.world_seed` | rpg | |
| `map_size`, `layer_priorities` | from the layers | rpg | the grid is the used rect of the layers; draw order is the layers' z index |
| `show_permissions` | `TesseraMap.show_collision_in_game` | rpg | |
| `PlayerAvatar.map_allows_running` | `allow_running` | rpg | |
| `PlayerAvatar.map_allows_cycling` | `allow_cycling` | pokebw2 | |
| Porymap header: floor number, requires Flash, battle scene, Escape Rope, Fly | `floor_number`, `dark`, `battle_background`, `allow_escape_rope`, `allow_fly_from`, `fly_landing` | both | already in Tessera |

The Region field of the Place group is not in the map file: the map's region is kept in the
project's `data/regions.json` with the other regions (`TRegions`, docs/dev/REGIONS.md), so many
maps can be put in a region at once without rewriting them, and a map open with unsaved changes
does not lose it.

Fields marked "stored" are saved and read back but no system uses them yet; the system that comes
reads them from here, so maps do not need to change again.

### Saving

Map properties are a `.tres` per map. New fields have defaults equal to NoomEngine's, so the
existing files load unchanged. Round trip test: `tests/pokebw2/test_map_property_fields.gd`
(every new field of both classes, the display rules, the per-season tables and the environment).

## Data layers

### What NoomEngine and Tessera had

- NoomEngine: one `Permissions` TileMapLayer painted with `permissions.tres`. Column 0 walkable,
  column 1 blocked, row = elevation 0..15 (Porymap's collision selector turned sideways). Behaviors
  came only from the `behavior` custom data of the graphic tiles (the highest layer that defines
  one), painted in Godot's TileSet editor.
- Tessera before: a `Collision` TileMapLayer with `collision_tiles.tres`, column = elevation,
  row 0 walkable, row 1 blocked, overriding blocked and elevation. Behaviors likewise only from the
  graphic tiles.

So neither could paint a behavior on one particular cell (a ledge on a cliff tile that is not a
ledge elsewhere, ice on a floor tile) without making a new graphic tile.

### Now

`TDataTiles` (`addons/tessera_runtime/maps/t_data_tiles.gd`) builds the **data tile set**:

| Source | Tiles | Custom data |
|---|---|---|
| 0, collision | 16 x 2: column = elevation, row 0 walkable, row 1 blocked (same layout as before, so painted cells keep their meaning) | `blocked`, `elevation`, `data_fields = 3` |
| 1, behaviors | one tile per registered `TBehavior`, at column `id % 8`, row `id / 8` (stable: adding a behavior never moves another) | `behavior` (the name, so ids may change), `data_fields = 4` |

Every tile is a colour with a label drawn with a 3x5 pixel font: the elevation number (blocked
tiles red with a cross), and for behaviors a short name (`GRAS`, `WATR`, `NO RUN`, `ICE`, `CNTR`),
`LDG` or `FRC` with an arrow for ledges and force tiles, `WL` with arrows and yellow bars on the
blocked edges for walls. Module behaviors get the first letters of their name and a colour from
its hash, or what the module sets with `TDataTiles.set_style(name, label, color)`. Tiles are
half transparent so the map shows through. The pictures are stored inside the `.tres` as lossless
`PortableCompressedTexture2D`, so the tile set is one file of about 7 KB that needs no import.

`data_fields` (bits `FIELD_BLOCKED`, `FIELD_ELEVATION`, `FIELD_BEHAVIOR`) is what lets one tile set
hold both kinds: a data layer only overrides the fields its tile names. A tile set without
`data_fields` (the old `collision_tiles.tres`, or a game's own) keeps the old rule (override
blocked and elevation, behaviors only when not `normal`).

### Why two data layers

A TileMapLayer holds one tile per cell, and a cell often needs both a collision value and a
behavior (water at elevation 1, a ledge at elevation 3, a counter that is blocked). One layer would
need a tile per combination: 2 x 16 x 22 = 704 built-in tiles, more with each module behavior,
which nobody can read or pick from. Two layers with the same tile set keep 32 + one tile per
behavior: `Collision` for blocked and elevation, `Behavior` for behaviors. Porymap separates them
the same way (collision layer vs metatile behaviors). Either layer can hold any data tile; a map
that needs only one kind uses one layer.

### How `TesseraMap` reads them

`find_data_layers()`: the `collision_layer` export or the child named `Collision`, the
`behavior_layer` export or the child named `Behavior`, then any TileMapLayer in the group
`tessera_data` (`TesseraMap.DATA_GROUP`), in that order. `build_grid()` applies the graphic layers
first (as before: blocked ORed, elevation 0 and `normal` count as unset) and then each data layer
in override mode: blocked, elevation 0 and the `normal` behavior all apply, so a data tile can
open a wall, make a stairs cell or clear a behavior. Data layers count for the grid's size, are
hidden when the game runs (unless `show_collision_in_game`), are left out of the camera's drawn
area and are never streamed into neighbour maps (`TMapStream`).

The editor overlay (`show_collision_overlay`) draws the resulting grid
(`TesseraMap.draw_data_overlay`): blocked cells red with a cross, behaviors in their tile colour
with their label, elevations other than the map's default as yellow numbers.

### Changes to names in the core contract

All existing names are kept. Added:

- `TesseraMap`: `BEHAVIOR_LAYER_NAME`, `DATA_GROUP`, `DATA_FIELDS`, export `behavior_layer`,
  `find_behavior_layer()`, `find_data_layers()`, `is_data_layer(layer)`, static
  `draw_data_overlay(canvas, grid, base_elevation)`. `show_collision_in_game` now covers every data
  layer. `_place_arrival` returns how the player came in.
- `TBehavior.ids()`: every registered id, sorted.
- `TMapGrid`: unchanged.
- `TMapTravel`: `Entry` (`START`, `WARP`, `CONNECTION`, `CONTINUE`), `events()` with
  `map_entered(map, entry)`, `enter(map, entry)`, `last_entry`.
- `TSave.is_continuing(map)` (outside the maps folder: the only way to tell a continued game).

### Regenerating the tile set

```
godot --headless --path . -s res://tools/maps/make_data_tiles.gd -- <out.tres> [tile size] [--no-modules] [--png <prefix>]
```

It boots the game systems first (`TGameBoot.ensure()`), so module behaviors registered at boot get
their tiles; `--no-modules` is for the generic template. `--png` also writes the two atlases as
PNG to look at. The generic template's `templates/game_base/tilesets/collision_tiles.tres` was
made with `--no-modules` (the file keeps its old name so every map that pointed at it still
does; made again on 2026-12-06, when it lacked `water_edge`, `shore`, `lava` and `lava_edge`:
`tests/core/test_data_layer.gd` checks it has a tile for every built-in behavior); `tools/templates/make_base_template.gd` uses `TDataTiles.build` too. When the pokebw2 module
registers behaviors, write its own copy to `templates/pokebw2/tilesets/collision_tiles.tres`, which
the Pokémon template lays over the generic one. It was written on 2026-12-07 (`dark_grass` and `encounter_floor`, which
the generic set lacks): without it, Kuronia's snow route, the first map painted with
`encounter_floor`, logged "no tile at (1, 8)" for each of its 181 cells and had no encounters there.

### Converted maps

- `templates/game_base/maps/start_map.tscn`: its Collision layer uses the new tile set (same cells),
  and an empty `Behavior` layer was added.
- `templates/pokebw2/maps/*.tscn` use `res://tilesets/collision_tiles.tres` of the project, now the
  data tile set; the collision tiles are where they were, so nothing changes.
- `app/modules/pokebw2/demo/` keeps its old collision tile set (not part of this work): it still
  works through the old rule.

Tests: `tests/core/test_data_layer.gd` (the tile set, the grid read from both layers, the group,
a module behavior, the old tile sets, hidden in game, the template tile set, and the four Emerald
maps giving the same grid with the new tile set as with the old one).
