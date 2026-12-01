# Performance

pokeemerald never waits on a load: its tables (species, moves, maps, graphics) live in ROM, a
screen loads its few graphics while the screen is black or fading, and long work runs as tasks of
one step a frame. Tessera follows the same rules. A frame at 60 fps has 16.7 ms.

## What does it

- **Data in memory.** `BattleDex` keeps every entry it looked up (`_entries`): asking a species for
  its HP, name, types or stats is a dictionary read (0.003 ms), not a trip to the file system
  (1.2 ms before, many per party plate). `BattleDex.forget()` drops them after the dex files change.
- **Screens kept loaded.** `TGameScreens` keeps the scene of a screen once used (`scene_of`), and
  after the boot loads every registered screen's scene ahead, one a frame on the main thread
  (`warm`): opening a screen only instances it. (Loading scenes on another thread while the main
  thread loads the same scripts made Godot fail to parse them now and then; the main thread it is.)
- **Only the page on screen.** The summary makes its pages when it opens but each joins the screen
  (and builds its rows) the first time it shows.
- **Wild Pokémon readied ahead.** `TBw2WildOverworld` readies the species of the map's table one a
  tick when the map starts (data and overworld sheet), so a Pokémon coming out costs no load.
- **Particles in few draw calls.** `TSplEmitter` gathers its particles' quads into triangle arrays
  and sends the ones in a row that share a texture as one draw call, in the DS's order. One draw
  call a particle (and one more for every repeat of its texture) made the Ball's opening burst,
  48 particles, about 200 draw calls: on the Android emulator (Compatibility renderer) the frames
  of every send-out took 60–100 ms for half a second. Now 20 draw calls, and no frame over 50 ms
  in the send-out (6 battles, APK on the emulator).
- **Emerald's fades.** A warp fades out and in in 8 frames each (`FadeScreen(FADE_TO_BLACK, 0)`:
  16 levels, 2 a frame); the map loads while the screen is black. `fadescreen` in scripts takes
  the same time, and `fadescreenspeed` waits `speed` frames between steps as Emerald's.

## Measured (template project, 1280x720)

| | before | after |
|---|---|---|
| party menu, first open | 98 ms | 12 ms (7 ms again) |
| summary | 113 ms | 13 ms |
| bag / start menu / storage | 40 / 30 / 27 ms | 7 / 9 / 8 ms |
| entering a loaded map | 22-27 ms | 14-16 ms |
| crossing into a connected map, worst frame | 19 ms | 13 ms |
| a wild Pokémon coming out, its frame | 15-16 ms | 9-10 ms |

The boot (once, when the game starts) compiles the battle simulator's scripts, which field scripts
name: about 2.2 s, on a loader thread behind the loading screen after Continue or New Game
(`tessera_late_boot.gd`, GAME_SHELL.md), not before the title. The simulator's warm-up battle runs
behind that screen too, not in the first battle.

## Preloading a place's Pokémon (`TBw2Preload`)

The first time a species is used, loading its battle Dex file and the files of the moves it knows
costs little; compiling the scripts of its abilities and moves is what costs (measured on the
desktop, 2026-12-01: about 12–35 ms a species, 13–16 ms a move with code of its own such as Fling or
Rest, 1.4 ms one without; making the same Pokémon again takes 0.2 ms). Making the wild Pokémon
(`TPokemon.create`) pays it on the step the encounter starts, and the battle simulator reads the same
files (`PSDeferredHandler` through `BattleDex._fetch`). `TBw2Preload` loads them on loader threads
ahead (`ResourceLoader.load_threaded_request`): when the player arrives on a map
(`TBw2Encounters.on_map_entered` → `for_map`) its wild Pokémon at their highest level, the teams of
its trainers and the party; first each species, then the moves it knows at that level. It keeps
what it loaded (the cache holds a resource only while it is held; `release` lets it go).

Measured in the test game on Route 101 (TesseraTestKit `perf/encounter_time.gd`: New Game with the
simulator warmed and the screens' scenes loaded as the game's boot does, then a first encounter),
three runs each, preload off / on:

| | Off | On |
|---|---|---|
| Making the wild Pokémon (Poochyena, Lv 3) | 4.5–5.6 ms | 0.5–0.8 ms |
| Making the wild Pokémon (Garchomp, Lv 50) | 4.7–6.0 ms (7.8–25.5 ms without the warm-up) | 0.8–0.9 ms |
| The battle screen's first frame | 42–48 ms | 42–43 ms |
| The longest frame while the map loads | 105–178 ms | 97–150 ms (the map's own loading) |

What is left of the battle screen's first frame is opening it (`TGameScreens.open` of `battle`,
33–36 ms with its scene already loaded by `TGameScreens.warm`): making its nodes and readying them,
which preloading does not reach; keeping the screen made ahead would. Not measured on a phone.

## Measuring

The scripts in `tests/app/` run in a project made from the template (`tests/app/make_project.gd`):
`profile_loads.gd` (maps, screens, crossing), `profile_wild.gd` (frames around wild Pokémon coming
out). `tools/check_script_warnings.sh` must stay empty.
