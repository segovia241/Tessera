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
