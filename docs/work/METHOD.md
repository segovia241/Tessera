# How a request is carried out

The way of working the owner asked to be written down (2026-11-29), from the battle work of that
day: experience sounds, the level-up window, captures, the battle camera, the Ball's animation.
Follow it for any change to how the game looks, sounds or plays.

## 1. Look at the original before touching anything

- "Be faithful to pokebw2" means reading it first: the C source, the effect script and the data
  it loads (`~/Documents/GitHub/pokebw2`: `src/ov167`, `src/ov168`, `res/battle/animations`,
  `res/graphics`, `res/sound`). Find the exact place (the function, the effect number, the frame
  counts, the sound's name) and write it in the code's documentation and in `docs/dev`.
- La Base de Sky (Essentials) and pokeemerald are read to understand an order of events or an
  idea, never to copy over pokebw2.
- When the owner remembers the game doing something, check it. If pokebw2 does not do it, say so
  with what it does instead and what another game does, and let the owner choose.
- When Tessera cannot do what pokebw2 does (a 3D turn of the camera on a flat stage, a trainer that
  is not drawn), say it, do the nearest thing and write the difference down.
- A deviation the owner asks for stays possible to turn off: a game flag (`FLAG_CAPTURE_EXP`) or a
  value of the scene (`idle_ticks` on the `Camera` node), with pokebw2's value kept as the script's
  default.

## 2. Bring the game's own material with a tool

- Sounds, sprites, frames and camera data come from pokebw2 through a script in `tools/pokebw2/`
  (`import_ui_sounds.py`, `import_battle_ui.py`, `import_battle_balls.py`,
  `battle/build_battle_camera.gd`). Look for the tool that already does it and add an entry;
  write a new one only when none fits. Nothing is drawn or retimed by hand.
- Sounds are pokebw2's own, rendered from its sound data. La Base de Sky's sounds are not used
  unless the owner asks for them.
- Run only the part that is needed. A tool that rewrites everything it knows may change files
  nobody asked about: `build_battle_camera.gd` also rewrites `camera_shots.tres`; compare, and put
  back what the request did not cover, telling the owner what was seen.

## 3. Try it in the test game, never in the repository

- The game project is `~/.cache/tessera_tests/test_game/TestGame` (see CAPTURES.md). After a
  change, copy the changed files into it; run `--import` there only when a picture or a sound was
  added.
- Each test has its own folder in `~/.cache/tessera_tests/<name>/` with its script: it starts a
  new game, sets the party and the bag the owner named, opens a map of the project and starts the
  battle the way the debug menu does.
- In a battle the bag is the scene's own menu: an item is chosen with
  `battle.scene.bag_menu.finished.emit("<item id>")`.
- Delete test files with literal paths (`rm -f /home/.../*.png`), not through a shell variable.

## 4. Measure what happens, then look at it

- Before saying "it works", have the test print when things happen: the milliseconds of each
  message, of the music changing, of a sound starting and stopping, the stage's position and zoom.
  The order and the times are read from that, not guessed.
- For anything that moves, save a picture every few frames and join them in a sheet (four across);
  look at the sheet. That is how a camera pointing at the sky for the whole capture was found
  after the numbers had looked right.
- Look at every picture before sending it and say what is wrong in it, also what was not asked.
- With the session locked every picture is black (`loginctl show-session ... -p LockedHint`): say
  so and give the owner the command instead of sending them.
- Sound cannot be heard from here: say that the order was measured and that the owner has to
  confirm it by ear.

## 5. Let the owner try it

- "Ejecuta para que lo pruebe" starts the game by hand, in the background, with the scene set up
  and nothing driven (`~/Documents/GitHub/TesseraTestKit/captures/capture_exp/play.gd` is the model). Say what the
  party, the foe and the bag are and what to look at.
- "Cierra" stops it. When it ends, read its output for script errors.

## 6. A UI is shown before it is wired

- Make the scene with sample texts, put it on the screen it belongs to and send the picture. Wire
  it only when the owner accepts the design (UI.md).
- When the owner sends a picture of the original, measure it (colours, sizes, places) and compare
  with the data taken from pokebw2; when they differ, say which is which.

## 7. Close each step

- After touching scripts: the tests of the systems touched (`tests/run.sh <names>`) and
  `tools/check_script_warnings.sh`, both clean.
- Update `docs/dev` in the same change: what the game does now, where pokebw2 does it, what is
  different and what is not reproduced.
- Commit only when asked, on the branch made from `branch-alfa`, naming the files: the owner's own
  changes in the working tree (`project.godot`) are never added. No push unless asked.

## 8. Report

- First what the owner asked about, in one or two sentences; then what changed, what was measured
  and what was not checked.
- Name what is still missing and every difference from pokebw2. Do not call something done that
  was only read in the code.
- A choice that is the owner's (which of two games to follow, a default that changes how every
  battle looks) is put as a question with a recommendation, and the rest of the work goes on.
- Keep to the request: what was found on the way and not asked for is reported, not changed.
