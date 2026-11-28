# Test map

One Pokémon map with a station for every integrated system, used by the tests. It is a test fixture,
not part of the Pokémon template: new projects do not get it.

## Files

| File | What |
|---|---|
| `tests/fixtures/pokebw2_maps/maps/test_map.tscn` | The map, with Tessera's paths (tests that load it in Tessera) |
| `tests/fixtures/pokebw2_maps/maps/template_test_map.tscn` | The same map with a project's paths (`res://maps/`) |
| `tests/fixtures/pokebw2_maps/maps/test_map.pks` | Its scripts |
| `tests/fixtures/pokebw2_maps/encounters/test_map.tres` | Its encounter table |
| `tests/lib/t_test_map_fixture.gd` | `TTestMapFixture.install(project)` puts the map, scripts and table in a project made for a test |
| `addons/tessera_pokebw2/i18n/pokebw2.csv` | Its texts, `TESTMAP_*` |

The fixture folder also keeps copies of Littleroot Town, Petalburg City and Routes 102 and 104 with
Tessera's paths, and their tile sets, for tests that load maps inside Tessera. They are edited by
hand now (the generator went with the demos).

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
