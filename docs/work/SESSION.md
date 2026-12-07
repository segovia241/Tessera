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

## How the owner works (added 2026-12-02, after the editor and water session)

The owner asked for this to be checked and written for the next session. It adds to what is above.

- **A message starts with "commitea"** when the last work was accepted: commit it first (naming the
  files, one commit), then do what follows. A message without it means the last work stays
  uncommitted; say so at the end of each report ("sin commitear"). Never push: nobody asked.
- **"Genera una rama"**: a new branch from where the work is (`water-shader` was made from
  `integration`, not from `branch-alfa`), after committing what was pending.
- **Requests about the editor** come as a list in one message (five or six things). Do all of them,
  each with its texts in `app/i18n/app.csv` (en, es), its test, a picture of the screen, and the
  page of `docs/dev` that describes it.
- **A look is found by rounds** (the water took seven): the owner sends a reference picture, then
  short reactions ("no termina de convencerme", "muy ruidoso", "se corta"). Each round: change, run
  it in the test game, look at the pictures before sending, send them, say what still differs from
  the reference, and name the parameters that would move it. Do not defend the last version; when the
  owner changes the approach ("para el agua no trabajamos con tiles") take the new one whole.
- **A message can arrive in the middle of a turn**, sometimes with a picture marked in red. Answer it
  in the same turn, with the rest of the work.
- **Pictures go to the owner with `SendUserFile`** (the owner follows from the phone): a sheet of
  several moments for anything that moves, and a close-up at 2x with nearest scaling. Always
  with a caption that says what each part is.
- **"Analiza" / "revisa si..."**: read and measure, change nothing, answer with numbers, then a
  recommendation and a question. The owner then says "vamos a solucionar el punto 1".
- **Reports**: Spanish, the answer first, short labelled points, a table only for facts, and always
  "Sin verificar" with what was not seen or measured (sound cannot be heard from here; movement is
  seen in frames, not video; nothing was measured on the phone).
- **The app's editor panels are built in code** (`app/screens`, `app/modules`, `app/tools`: a class
  per panel, `TUi` helpers, `TTokens` styles), as the ones before them; UI.md's scenes are for the
  game's screens. The owner has not asked to change that.
- **Unasked findings are reported, not fixed** (82 trainer classes whose music Tessera does not ship,
  the wild battle music not in the Music tab).

## Lessons of 2026-12-02

- **The game moves a map's drawn layers out of the map** into `TMapStream` (cut in bands, under
  `TesseraMapStream/<map>`), also the main map's own when it has connections. Something that must be
  drawn between layers is attached where the layers are handed over (`TMapNeighbors.setup`,
  `_attach`), as a child of a layer, not in `TesseraMap.build`. `find_children` does not see internal
  children: walk `get_children(true)`.
- **A template folder with `.gdignore`** (`templates/pokebw2/maps`) cannot be loaded as a resource
  from the repository, and a tool that skips ignored folders skips the maps there. A real game
  project has no such file.
- **The game draws at 640x360** (viewport stretch): a capture is 640x360 whatever `--resolution`
  says; one fragment is one game pixel when the camera's zoom is 1.
- **Godot 4.7 audio**: an OGG or MP3 loops back to `loop_offset` only at the file's end; a WAV has
  `loop_begin` and `loop_end`. `AudioStreamOggVorbis.get_tags()` reads `LOOPSTART` / `LOOPLENGTH`;
  `AudioStreamPlayback.mix_audio` decodes any stream to samples without an audio editor. Headless,
  an `AudioStreamPlayer` does not advance: test what plays, not its position.
- **Check an engine fact in the engine** before answering (a three-line script with `ClassDB`), not
  from memory.
- **A noise texture made of one size of value noise shows its grid** as blocks once cut in hard
  steps; sum three sizes and cut in more steps.
- **A line drawn as `abs(field - level) < width` breaks** where the field is steep: divide by the
  field's slope for one thickness.
- **`godot --import` prints about 211 engine errors** (`_scan_filesystem`) on the test game, with or
  without a change: they are not from the work.
- **Python edit scripts** that assert the old text is there once catch a wrong edit at once; after an
  edit made with `sed` or Python the file must be read again before the edit tool is used on it.
- **`cd` into `~/.cache`** in a command leaves the shell outside the repository: start each command
  with `cd /home/noom/Documents/GitHub/Tessera`.

## Where the work stands (2026-12-06, branch `trailer-2026-12-06`)

Read this first. The main folder `~/Documents/GitHub/Tessera` is on `trailer-2026-12-06`; `trailer`
and `kuronia-pc-boxes` point at the same commit (`20c76eca`). Nothing of the 6 newest commits is
pushed (`origin/trailer` is at `bde954af`); ask before pushing. Every other branch is inside it
except `bw-map-tiles` and `battle-anim-reimport`, left out on purpose. All the worktrees of
`Tessera-wt/` were closed on the owner's request: work in the main folder, without subagents
(the owner asks for them when wanted).

What the next work is: the Kuronia trailer, `addons/tessera_kuronia/TRAILER.md` (blocks A to F,
agreed with the owner). Missing logic comes from La Base de Sky, art from pokebw2. Kuronia lives
only in `addons/tessera_kuronia/`; the templates stay untouched.

### Done on 2026-12-06: Kuronia's PC boxes

The `box` screen in Kuronia's style, laid out after Sword / Shield (pictures the owner sent):
party on the left, the box in the middle, the Pokémon's panel on the right. All of it is described
in `addons/tessera_kuronia/README.md` ("PC boxes") and `docs/user/pokebw2/POKEMON_STORAGE.md`.

- Scenes: `addons/tessera_kuronia/screens/box/` (screen, slot, party slot, list entry, wallpaper
  entry), registered in `addons/tessera_kuronia/app/module.gd`. They were written by a generator,
  `~/Documents/GitHub/TesseraTestKit/kuronia/make_box_scenes.py`, which reproduces the committed
  scenes exactly: change the generator and run it, or edit the scenes by hand and stop using it.
- Font: Emerald's (`fonts/power_red_and_blue_intl.ttf`) through `fonts/emerald_text_*.tres`
  (LabelSettings at 26 with 3 stacked shadows, 1 pixel right, down and diagonal, as Emerald). A
  coloured text gets its own LabelSettings: `self_modulate` would tint the shadow too.
- Wallpapers: Black 2's 24 wallpapers. The body fills the whole pale blue side at x4 under a 4 %
  veil (the owner's choice, an exception to 1:1); the banner at 1:1 behind the box's name.
- Wallpaper picker: A on the box's name, Fondo: 24 thumbnails, the one under the cursor shown at
  once, A keeps, B puts the old one back. Generic in `TBoxScreen` (`wallpaper_picker`,
  `TBoxWallpaperEntry`); without a picker the option goes to the next wallpaper, as before.
- Runtime additions in `addons/tessera_pokebw2/screens/box/`: icons from any provider (Kuronia's
  72x56, one frame), party names and levels, info panel fields, `TBoxListEntry`,
  `TBoxWallpaperEntry`. Test: `tests/run.sh test_box_screen` (51 checks).
- Pictures: `TesseraTestKit/kuronia/box_shots.gd` in a Kuronia project made from this branch
  (`~/.cache/tessera_tests/kuronia_boxes/proj/Kuronia`, made with
  `~/.cache/tessera_tests/unified/create.gd`; copy changed files into it, the screen also into its
  `screens/box/`). Arguments: `-- <out> <name>=registered`.

Pending on the boxes, known to the owner:

- The picker was reached in tests and pictures by calling it, not through the box's menu.
- Not tried on the phone nor with the touch pad.
- The slots look grey over dark wallpapers (Black Kyurem's).
- The panel shows "?" for species without a battle sprite in the test game (53 ship), and
  B2W2 icons for species above #251; no stats or moves in the panel; no hand lifting a Pokémon.

### Lessons of 2026-12-06

- Screens asleep (DPMS off) make captures hang or come out black: `kscreen-doctor --dpms on` before
  each capture.
- Godot runs muted: `--audio-driver Dummy` in every command.
- Godot makes `.import` and `.uid` files for pictures and scripts that were added without them:
  commit them with their file, or they show as changes in every folder.
- Two folders cannot have the same branch checked out; check `git worktree list` before switching.
- The owner shows a look by rounds ("dale más color", "baja el velo más"): change one value,
  capture, send, say what still differs.

## Where the work stood (2026-12-02, branch `water-shader`)

`water-shader` was made from `integration` at `25bd214f` and is at `250470bd`; nothing after
`3b750231` is pushed (16 commits on `integration`, 4 more on `water-shader`). `main` stays at
`05309707`. Read first, by subject:

| Subject | Page |
|---|---|
| Water and lava surfaces, reflections, how to change them | docs/dev/WATER.md |
| Music loops, the Tools module's loop tool | docs/dev/MUSIC.md |
| Trainers module (Trainers, Classes, Music tabs), deleting a map, map border, tile sheets | docs/dev/MAP_EDITOR.md |
| Credits, Languages, Regions modules | docs/dev/CREDITS.md, LANGUAGES.md, REGIONS.md |
| Creatures module, PokéAPI buttons, forms | docs/dev/pokebw2/CREATURES.md |

Done on 2026-12-02, in order: trainer validation for events; the Trainers module's Classes tab and
the class picker with sprites and a search (a project's own classes in `data/trainer_classes.json`,
tried in a battle against one); its Music tab (`data/battle_music.json`); music that loops from its
loop point and the Tools module with Music loops; Delete map (`TMapDelete`, the project's trash);
then on `water-shader` the water and lava surfaces (`TWaterView`), with the behaviors `water_edge`,
`shore`, `lava`, `lava_edge` painted in the Collision tab.

Scripts used to try things, in TesseraTestKit (run them in the test game, in a window, RAM.md):
`trainers/classes_shots.gd` (editor pictures), `trainers/own_class/setup.gd` and `play.gd` (a class
of the project's own in a trainer battle), `tools/loops/make.gd`, `check.gd`, `shot.gd` (the loop
tool), `maps/delete/delete.gd`, `play_all.gd`, `shots.gd` (delete a map in a copy of the test game,
then open every map), `maps/water/shots.gd` (water pictures; a fourth argument `lava`). The test
game now holds a class `motorista`, a trainer `motorista_max`, `assets/audio/loop_work/` and a music
made by the loop tool; the copy `~/.cache/tessera_tests/map_delete_game` has no Route 101.

Pending, known to the owner or to ask:

- Water: only seen on Route 104, in frames, on the desktop; cost on the phone not measured (it reads
  the picture drawn so far, one copy for each map in view); no lava map in the template; a `shore`
  cell not seen in a real map; the app's map editor does not show the surfaces; the reference
  picture's bridge shadow on the water is not done; a character at a map's edge is not reflected on
  the next map.
- Owner's questions not answered yet: keep the nextsprites battle sprites in the template (against
  `757fdd6c`)? move `main`? push?
- Trainer classes: Tessera ships 6 trainer tracks and 7 class sprites; 82 classes are silent on
  spotting, 26 in battle, 21 on victory until their tracks are imported from pokebw2. The wild battle
  music is fixed, not in the Music tab.
- Delete map: no restore from the trash; a save made inside a deleted map does not continue.
- Loop tool and class sprite import: the file pickers were not used with the mouse; nothing was tried
  in the Android editor.
- `test_wild_overworld` and `test_modules_isolation` still fail one check each, as before.

## Where the work stood (2026-12-01 evening, branch `integration`)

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
