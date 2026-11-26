# Test map

One Pokémon map with a station for every integrated system, to try them in a demo and in a created
project. Guide for players and game makers (stations, how to reach it): `docs/user/TEST_MAP.md`.

## Files

| File | What |
|---|---|
| `tools/maps/make_test_map.gd` | Generator: `godot --headless --path . -s res://tools/maps/make_test_map.gd` |
| `app/modules/pokebw2/demo/maps/test_map.tscn` | The demo's copy, with Tessera's paths (played inside Tessera) |
| `app/modules/pokebw2/demo/tilesets/data_tiles.tres` | `TDataTiles.build(16)` for the demo copy's `Collision` and `Behavior` layers (the demo's old `collision_tiles.tres` has no behaviors) |
| `templates/pokebw2/maps/test_map.tscn` | The template's copy (`res://maps/` in a project): the demo's text with a project's paths, the base template's data tile set, no UIDs |
| `templates/pokebw2/maps/test_map.pks` | Its scripts, written by hand, shared by both copies |
| `addons/tessera_pokebw2/i18n/pokebw2.csv` | Its texts, `TESTMAP_*` |
| `app/modules/pokebw2/module.gd` | The demo "Test map" (test map, then Petalburg) |

The generator copies cells (Ground, Cover, Over, Collision) from the demo's Petalburg City and
Route 102 (both on `general_petalburg`): grass fill, a forest border, a Petalburg house (its door is
the warp `door`), Petalburg's north pond, Route 102's ledge, tall grass and sign tiles; it paints
ice on the `Behavior` layer and places the stations from its `STATIONS` table (node, sheet, cell,
script label, local id, event flag). It also edits both copies of the Emerald maps: Petalburg's
`warp_0` (a house door that led nowhere) gets `target_map` = the test map and `target_warp` =
`door`, and every Emerald map's `Network.shared_maps` gets the test map. Run it again after
`tools/demo/make_emerald_map2d.gd` rewrites those maps; the edits are idempotent.

## Script commands added for it

The stations use only real commands; what was missing was added where it belongs:

| Command | Where | Notes |
|---|---|---|
| `openscreen`, `nameplayer`, `namebox`, `placename` | runtime, `TScreenScript` | Any game: screens by id, the name entry, the place name banner |
| `givemon`, `getpartysize`, `teachmove`, special `ChangePokemonNickname` | pokebw2, `TBw2PartyScript` (party boot) | Replace the runtime's stubs. NoomEngine's arguments; `teachmove` takes a third argument (the move to forget) since there is no move-choice screen yet |
| `getseason`, `setseason`, `resetseason`, `seasonbanner`, constants `SEASON_*` | pokebw2, `TBw2SeasonScript` (season boot) | `TBw2Season.banner_done()` tells the script when the banner ended |

Debug menu (runtime, `TDebugBuiltin`): `test_map` ("Go to the test map") and `maps` ("Go to a
map"), see `DEBUG_MENU.md`.

Wild encounters: the generator sets the test map's `encounter_table` to `test_map` and gives Route 102 and Route 104 `TBw2MapProperties` with their tables (`WILD_ENCOUNTERS.md`); the grass and Surf signs say how to try them.

The map script turns `FLAG_CAN_SURF` off once (`FLAG_TESTMAP_READY`), so Surf is refused until the
leader's badge, without changing the project setting every Pokémon game shares.

## Tests and pictures

- `tests/pokebw2/test_test_map.gd`: the template copy's paths, every station and its script label,
  the data layers, the door both ways; then it plays: the nurse (three Pokémon, followers),
  Surf refused and offered with the HM pose and cut-in, the companion through the door to Petalburg
  and back (season and place name banners on arrival), item balls and gifts (item pose), every
  screen, the three name entries, messages, the banners, the ledge, reset, and the new commands'
  edge cases.
- `tests/script/test_screen_script.gd`: the runtime's screen commands on a fixture map.
- `tests/ui/test_debug_menu.gd`: the two map entries.
- `tools/check_project_screens.sh`: in a created project, `OK test map` (it loads, its scripts
  compile, every station's label exists, its map script runs, the debug entry finds it from the
  start map).
- `tests/ui/scene_lib/capture_test_map.gd`: an overview, the data layers and one picture per station
  (39 pictures, needs a display, about 20 s):
  `godot --fixed-fps 60 --path . --resolution 1280x720 -s res://tests/ui/scene_lib/capture_test_map.gd -- <folder>`.

i18n: `tests/app/test_i18n.gd` lets `templates/<module>/` and `app/modules/<module>/` use the
module's CSV (the test map's place name key is in a scene of both).
