# How the owner's instructions are carried out

The way of working the owner asked to be written down for the next session (2026-11-30), from the
work on the game's start: the title showing sooner, the loading screen, the stall when a Pokémon
left its Ball. The owner said they were satisfied with how the work had gone; follow this the same
way. It adds to METHOD.md, it does not replace it.

## Reading an instruction

- The owner writes short, in Spanish, often several steps in one message ("commitea, luego haz X,
  luego sube la release"). Do them in that order and all of them; a step is not skipped because
  the one before took long.
- "Commitea" is one commit of what is done, naming the files. "Sube release" is the pre-release
  with the two APKs (below) and includes the push it needs. Neither is done without being asked.
- "Modo lectura" / "solo lectura" / "analiza": read and measure, change no code, answer with a
  recommendation.
- "Ejecuta" opens the game for the owner; "cierra" stops it (METHOD.md §5).
- When the owner states the goal again ("el objetivo fue..."), compare what was built with those
  words, not with what was reported before. Say where it differs, even if the difference was a
  choice that looked better: on the start work the compile had been left running behind the title
  when the owner had asked for it on New Game / Continue, and it was the cause of two faults.
- When the owner ends with "o dime si me equivoco", answer that first, in one or two sentences,
  with the reason; then do the work.
- A choice that is the owner's is asked with a recommendation, at the end of the report, and the
  rest of the work goes on meanwhile.

## Measure first, on what the player has

- Before changing anything about speed, measure where the time goes and say it with numbers. The
  first guess was wrong twice on the start work (one reference to remove; the particle scripts):
  only the measurement showed the cause.
- **Times are measured with the APK on the Android emulator, not with Godot on the PC**: the PC is
  too fast to show the problem. The PC is for finding the cause and for the tests.
- Compare before and after with the same procedure, several runs, and give the range.
- A test that proves nothing about the change is not a verification: after a fix, measure the
  thing the owner saw (the frames while the Pokémon leaves the Ball), not something next to it.

## The tests are driven without the owner

- A test must not need the owner to press anything. If it stops at a menu, the test is unfinished.
- `adb shell input keyevent` does not reach the game. Drive it from inside: a test autoload added
  only to the test project calls what the button calls (`screen.press()`,
  `TTitleMenu.new_game(menu)`) and prints times with a `[boot]` prefix, read from `logcat`.
- That autoload loads battle classes by path (`load("res://...")`), never by class name: naming
  one compiles the whole battle group at start and changes what is being measured.
- The owner may be using the emulator at the same moment. Say when a test is about to drive it,
  and when it is free again. Do not write to the clipboard or open windows that need a click.
- The test tools live in `~/Documents/GitHub/TesseraTestKit` (its README lists them); what they
  produce goes to `~/.cache/tessera_tests/`, which may be emptied. For timings on the emulator:
  - `android/build.sh <tag>`: a new game from the Pokémon template, with `boot_clock.gd` as an
    autoload, exported for the emulator (x86_64) to `~/.cache/tessera_tests/boot/<tag>/game_x86.apk`.
  - `android/rounds.sh <tag> [N]`: installs it with its data cleared and runs N cold starts (New
    Game the first, Continue the rest), printing the `[boot]` lines and every error the game logged.
  - To leave a build for the owner to try by hand, export it again without the autoload.
- The emulator is started detached, or it dies with the command that started it:
  `android/start_emulator.sh`. Check `adb devices` before installing: it has closed during exports
  more than once.
- The emulator uses about 3 GB. If `tests/mem_guard.sh` waits, say so; the owner frees memory.

## Verifying a change

When asked to verify, or before calling a change done:

- Read every caller of what changed, not only the path that was tested. The faults found on the
  start work were all outside it: Options opened from the title menu, closing the game in the
  first seconds, a save section registered by a script that now ran later.
- Try the ways out of the normal path: the other button (Continue as well as New Game), a damaged
  save, the game closed half way.
- Add what was found to the test of the system, so it stays checked.
- Look at anything that moves in a sheet of frames at full size before describing it: a small
  sheet made a slanted banner look like a tilted map.

## Reporting

- First the answer to what was asked, in a sentence; then a table of what was measured (before,
  after), what was changed, what was found on the way.
- Always a part "not verified" and what is still pending, with the reason. Never "done" for what
  was only read.
- What was found and not asked for is reported, not changed, unless it is a fault of the change
  being made.
- In Spanish, plain, without the names of internal scripts unless the owner needs them.

## The release

"Sube release" / "lanza las APK" is a GitHub pre-release `android-<sha>` in `segovia241/Tessera`
with two arm64 APKs: the editor (`Tessera-android-<sha>.apk`) and a game made from the Pokémon
template (`Tessera-Pokemon-game-<sha>.apk`, with the network permissions and the WebRTC plugin).

- Run `~/Documents/GitHub/TesseraTestKit/release/build.sh <sha>` in the background, with that
  commit checked out; no other Godot runs on the repository meanwhile (RAM.md). The APKs land in
  `~/.cache/tessera_tests/release_<sha>/`.
- Push the branch, create the pre-release on that commit, upload each APK. Uploads time out
  (HTTP 408) now and then: retry each file a few times and say which did not get there.

## How the owner works (added 2026-12-01, after the session on species data)

The owner asked for this to be written for the next session. It adds to what is above.

- **Blocks.** A large request is cut into blocks, said in one short list, and done one after the
  other. When the owner says "bloque por bloque, cada bloque un commit", every block ends with its
  tests and its own commit. "Commitea y continúa" is a commit of what is done, then the next block
  without asking. "Haz lo que tengas que hacer" means: finish what is pending and verify it (try it
  in the real app or game, measure), not start something new.
- **Decisions.** A choice that is the owner's (which branches to merge, whether to push, which data
  wins) is asked with `AskUserQuestion`, with a recommendation as the first option. When the owner
  says to go on without answering, take the recommendation and say so in the report.
- **Push** only when the owner says so or answers yes to the question. Merging into `main` was done
  as a fast-forward from a branch made for it (`integration`).
- **Analysis requests** ("análisis", "lectura", "dime qué...") change no code: read, measure in a
  copy, answer with numbers and a recommendation.
- **Fidelity.** Faithful to B2W2 in graphic style and in the logic the player sees; game data
  (moves, learnsets, species, catch rates) follows the newest generation (PokéAPI).

## Lessons of 2026-12-01 (what went wrong, so it does not again)

- **Run the whole battle check after changing battle data.** The default `test_battle_showdown`
  plays 31 of the 522 recorded Showdown battles; a change to the species data passed it and broke
  cosmetic forms, found only with `TESSERA_BATTLE_FULL=1 TESSERA_TEST_TIMEOUT=2400` (about 6 min).
  After touching the battle Dex: that, `tests/battle_quick.sh --full` (about 2.5 min) and the species
  tests listed in docs/dev/pokebw2/SPECIES_LAYER.md ("Updating Showdown", step 5).
- **`git checkout <commit> -- <path>` stages what it brings.** Twice a commit took the old files back
  that way. After it, add the files from disk (`git add -A <path>`), check the staged index is the
  disk's, and check the commit (`git ls-tree HEAD <dir> | wc -l`) before going on.
- **Emulate the game's boot in a timing script.** A first measure of a battle's start said 160–190
  ms; it was the simulator's warm-up, which the game does behind its loading screen. Timing scripts
  call `TBw2WildBattle.warm_simulator()`, `TGameScreens.warm()` and `warm_now()` first (TesseraTestKit
  `perf/encounter_time.gd`).
- **Compare speed in alternated runs.** The desktop's noise is as large as the differences looked
  for (doubles turns 149–193 ms with the same data). Run A, B, A, B... at least three each, more
  battles per run when it is close, and give the ranges.
- **Every driven script has a time limit and quits on an error.** A script that failed waited until
  its outer `timeout` with a window open ("se quedó congelada"): `create_timer(N).timeout` → `quit(1)`
  and `quit` right after an error.
- **A test must be able to fail.** For a new check, change the thing on purpose (a stat in a
  snapshot, a byte in a file), see it fail, put it back with git or a copy.
- **Markers taken from a broken run are wrong.** The battle forms test first looked for
  `aegislashblade` (what a broken Dex printed) instead of `Aegislash-Blade`.
- **Tests never reach the network.** `TPokeApi.offline = true` and saved answers in
  `tests/fixtures/pokeapi` (made by `tools/pokebw2/species/make_pokeapi_fixtures.py`); a missing
  answer must fail, not be downloaded.
- **Godot 4.7 traps met:** a `const` typed `Array[PackedStringArray]` written with plain arrays
  crashes the engine (signal 11) when walked: use `Array[Array]`. A tool extending `SceneTree` cannot
  have a method named `_get` (it is `Object._get`).
- **Before saying "only N have X", look at more than one place.** "Only 12 species have a menu
  icon" was said from one project's lookup while the template ships all 649; check it again before
  using it.
- **Memory.** The PC was often near 11 GB; `tests/mem_guard.sh` waited several times. Never start a
  second Godot on the same tree to save time; say to the owner when the guard waits long.

## Where the work stands (2026-12-01 evening, branch `integration`)

`integration` was pushed at `3b750231`; `main` stays at `05309707` (the owner was not asked yet to move
it). Pre-release `android-3b750231` has the two APKs of that commit (not tried on a device). Read
first: docs/dev/pokebw2/SPECIES_LAYER.md (species pipeline), docs/dev/pokebw2/CREATURES.md (the
Creatures module: Battle, Moves, Evolution, Mega, Fusion and Graphics pages, PokéAPI),
docs/dev/REGIONS.md (regions), docs/dev/pokebw2/EVOLUTION.md (regional evolutions, fusions),
docs/dev/PERFORMANCE.md ("Preloading a place's Pokémon").

After this note, the same evening: the Evolution page got a region per evolution (`evo_region`); the
test game was left with Raichu of Alola Only in Galar and Hoenn's Regional evolutions set to Galar
(TesseraTestKit `creatures/regions_play/setup_moved.gd`); `setup.gd` puts Hoenn back to none only if
run on a fresh copy of the test game.

Done that day, in order: the editor's Creatures module and PokéAPI; the battle Dex's species built from
PokéAPI with the Showdown layer; species tests; F11; the preload of a place's Pokémon; a player
versus player battle between two exported desktop copies measured (TesseraTestKit `perf/pvp_driver.gd`,
`perf/pvp_build.sh`: room on the local network, challenge from the real menu, both logs the same
battle); species graphics as a page of the sheet; the Regions module and regional evolutions by the
map's region (Raichu or Raichu of Alola); the Mega page (Kyurem-Mega with the Charizardite X Mega
Evolves) and the Fusion page with fusions in the game (DNA Splicers, N-Solarizer, N-Lunarizer, Reins of
Unity); Raichu and Raichu of Alola sprites from nextsprites (`tools/pokebw2/import_nextsprites.py`,
which now takes "-f" female sets); a Pokémon with no nickname named by its species.

How things were tried in the test game (`~/.cache/tessera_tests/test_game/TestGame`), to repeat them:
copy the changed files of `addons/` (read the list with `git diff --name-only HEAD -- addons` and
`git ls-files --others --exclude-standard addons`, one `cp` per line: zsh does not split a variable),
`--import` when a class, a picture or a CSV changed, then:

- regions and evolutions: TesseraTestKit `creatures/regions_play/setup.gd` (sets the regions with the
  editor's `TRegionsPanel`: Route 101 in Hoenn, Oldale Town in Alola) and `play.gd` (a Thunder Stone
  from the Bag's own `use_item` on Pikachu in each map, a picture at the end). Give Pikachu two moves,
  or the move to learn after evolving waits for the player;
- Mega and fusion: TesseraTestKit `creatures/forms_play/setup.gd` (Kyurem-Mega made with the
  Creatures panel) and `play.gd` (a wild battle pressing the move menu's Mega toggle, then the DNA
  Splicers from the Bag, the party screen driven with the pad).
Run `setup.gd` from the repository (`--path .`, `-- <test game>`) and `play.gd` in the test game, in a
window, with `-- <out folder> <maps...>`: headless, the evolution never ran.

Pending, known to the owner:

- The battle screen's first frame: about 36 ms on the desktop (making its nodes); not measured on the
  APK.
- `test_wild_overworld` fails one check since `eb557247` (Poochyena got overworld art);
  `test_modules_isolation` fails one since `74ce42a1` (a comment in `tessera_window_light.gd` names
  pokebw2). Neither from this work.
- Fusions: no B2W2 fusion animation; Necrozma's moves do not change. The N-Solarizer, N-Lunarizer and
  Reins of Unity have no icon. A project's Mega is opened only from its species' Mega page.
- Other form changes by item, not done: Gracidea, Reveal Glass (both B2W2 items that do nothing now),
  Prison Bottle, Zygarde Cube, Rotom, Deoxys. Raichu of Alola has no menu icon.
- Capture fidelity (record of species caught, Dive Ball, Dusk Ball); generation 9 graphics.
- Branches `bw-map-tiles` and `battle-anim-reimport` were left out of the merge on purpose.

Lessons of the evening:

- A regional or form change shows in names: the games name a Pokémon with no nickname by its species,
  so the shown name is `TPokemon.display_name` (base species), the form only in data.
- The release script is `TesseraTestKit/release/build.sh <8 char sha>` (about 5 min); `gh release
  create` needs the full hash as `--target`.
- Template sprites ship with their `.import` files: after adding pictures under `templates/`, run
  `--import` on the repository and add the `.import` files too.
- A desktop export needs `include_filter="*.pks,*.json,*.csv"` like the release preset, or the maps'
  scripts and the data files are missing.

## Where the start work stands (2026-11-30, branch `startup-time`)

What it does is in `docs/dev/GAME_SHELL.md` (boot, loading screen) and `docs/dev/PERFORMANCE.md`.
Pending, known to the owner:

- The wait icon stands still for the simulator's warm-up (`TShowdownEngine.warm_up`, on the main
  thread). It was one frame of about 0.55 s on the emulator; the warm-up battle went from 9 turns
  to 1 (0.5 s to 0.15 s on the desktop), not measured again on the emulator. The owner saw the
  icon turn well on their phone.
- One frame of 58–78 ms when a battle starts, and one of 80 ms in the intro after the first
  loading screen: not looked into.
- Nothing was measured on a real phone.
- The move animations use the particle drawing that was changed; their tests pass, they were not
  looked at on screen.
- The touch pad shows over the loading screen's black cover a few frames before the map.
