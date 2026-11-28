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

The boot (once, when the game starts) is about 2.5 s: compiling the battle simulator's scripts,
which field scripts name. It happens once and keeps the first battle from stalling.

## Measuring

The scripts in `tests/app/` run in a project made from the template (`tests/app/make_project.gd`):
`profile_loads.gd` (maps, screens, crossing), `profile_wild.gd` (frames around wild Pokémon coming
out). `tools/check_script_warnings.sh` must stay empty.
