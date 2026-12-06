# Move animations as scenes

A move's animation is a Godot scene whose `AnimationPlayer` holds what happens and when, so it is
edited in the editor like any other animation. Scenes are imported from two sources, or made by
hand:

| Source | Scenes | Root script |
|---|---|---|
| Black 2 / White 2 (`../pokebw2`, the effect VM's scripts) | `addons/tessera_pokebw2/battle/animations/bw2/moves/<id>.tscn` | `TBw2MoveAnimation` |
| Pokémon Essentials (`../LA BASE DE SKY`, `Data/PkmnAnimations.rxdata`) | `addons/tessera_pokebw2/battle/animations/sky/moves/<id>.tscn` | `TSkyMoveAnimation` |

`<id>` is the Showdown move id (`flamethrower`). `TBattleEffects.move_animation_dirs` lists the
folders in order (Essentials first, then B2W2); the first that has the move wins, so a project puts
its own folder first to replace one. A move without a scene keeps the camera track and the
placeholder lunge (`TBattlePresenter.play_move_animation`).

## Importing

```
python3 tools/pokebw2/import_move_animations.py bw2 flamethrower        # one or more ids
python3 tools/pokebw2/import_move_animations.py sky ember
python3 tools/pokebw2/import_move_animations.py bw2|sky --all | --list
python3 tools/pokebw2/import_move_animations.py built --all             # see "Built" below
```

- A scene that exists is kept (it may have been edited); `--force` rewrites it.
- `bw2` copies the SPL particles the script emits to `battle/scene/effects/bw2/particles/<N>` and
  renders its sounds to `battle/scene/effects/bw2/sfx` with NoomEngine's sequence player (ffmpeg).
- `sky` copies the animation's sheet and sounds to `battle/animations/sky/{graphics,audio}`, and
  imports a move's "OppMove" version with it as `<id>_opp.tscn`.
- `tools/pokebw2/move_animations/bw2_excluded.txt` lists the moves `bw2` never imports, one id per
  line with its reason: animations made for B2W2's 3D stage (Surf's wave) that do not suit this
  one. They are skipped even when named or with `--all`; import them from `sky`.
- A sound is rendered up to 20 s (`SOUND_SECONDS`): looping effects never end by themselves.
- Run Godot's import afterwards (new images and sounds).

### Built from B2W2's material (`built`)

Moves neither source has (Max Moves, Tera Blast) are written by hand as B2W2 effect scripts in
`tools/pokebw2/move_animations/built/<move>.s`, in the same op language as `res/battle/animations`,
using only B2W2's particles, backgrounds and sounds; each file's header names the scripts its
pieces come from. `import_move_animations.py built [ids] | --all | --list` compiles them with the
`bw2` importer into `bw2/moves/<id>.tscn` (the id is the file name without `_`, as the presenter's
`to_id` makes it: `gmax_wildfire.s` -> `gmaxwildfire`) and writes the script's path in the scene's
`source`.

| Scene | Made of |
|---|---|
| `gmaxwildfire` | Overheat's charge (particles 490), Fire Blast's star (295), background 60, Eruption's fall (455) |
| `maxairstream` | Aeroblast's charge and stream (348), background 78, Air Slash's blades (582) |
| `maxwyrmwind` | Dragon Pulse's charge and blast (585), Twister (410) |
| `terablast` | Power Gem's crystals (587) gathering and breaking on the target, Flash Cannon's ball and double flash (609, 610) |

All four darken the stage to red (`PaletteFade 4 ... 0x0811`) and flash the user red, a Tessera
choice for the Dynamax look; Tera Blast fades to white instead at its burst.

### Imported for Kuronia's trailer battles (2026-12-06)

From the library, B2W2's: `eruption`, `waterspout`, `thunder`, `extremespeed`, `aurasphere`,
`closecombat`, `flashcannon`, `blueflare`, `dragonpulse`, `airslash`, `volttackle`, `dragondance`,
`irontail`, `quickattack`, `fusionflare`. From Essentials (newer than Gen 5): `precipiceblades`,
`originpulse` (+ `_opp`), `dragonascent`, `catastropika`, `gigavolthavoc` (+ `_opp`).

### The animation library (outside Tessera)

Every animation of both sources is exported once to a library beside the project
(`../TesseraAnimations`), so moves are installed from there without the sources:

```
python3 tools/pokebw2/import_move_animations.py bw2 --all --out ../TesseraAnimations/pokebw2
python3 tools/pokebw2/import_move_animations.py built --all --out ../TesseraAnimations/pokebw2
python3 tools/pokebw2/import_move_animations.py sky --all --out ../TesseraAnimations/essentials

python3 tools/pokebw2/install_move_animations.py pokebw2 flamethrower thunderbolt
python3 tools/pokebw2/install_move_animations.py essentials ember        # with ember_opp
python3 tools/pokebw2/install_move_animations.py pokebw2|essentials --all | --list | --installed
```

- The `built` moves (Max Moves, Tera Blast) go into `pokebw2/` and install as B2W2 moves; the
  library keeps a copy of their sources in `built/`. Rebuilt on 2026-12-06: a reinstall of every
  scene this branch has gives the same files byte for byte (the library's README says how it was
  checked). That rebuild also brought nine B2W2 scenes up to the importer (`explosion`,
  `extremespeed`, `sandtomb`, `flashcannon`, `eruption`, `firespin`, `magmastorm`, `blueflare`,
  `dragonpulse`): they were written before it hid the Pokémon's shadows with them.
- `--out DIR` writes into DIR as if it were the project's root, so each library folder mirrors
  `addons/tessera_pokebw2/...` and its scenes keep their `res://` paths.
- Installing copies the scene and what it uses: the files its `res://` paths name and, for B2W2,
  the particle sets its `emit*` calls play. Files already in the project are kept (edits survive);
  `--force` replaces the scene only.
- The same name in both folders is the same move: install it from one of them (B2W2's is the
  default in battles; see `ember_sky` below).
- Imported so far: `flamethrower` and `ember` (B2W2). Essentials' Ember is kept as
  `sky/moves/ember_sky.tscn`, a name no move has, so battles play B2W2's; rename it to `ember.tscn`
  to play it instead. (`sky --all` would write `ember.tscn` again.)

## B2W2 scenes

Each script variant is an animation (`variant_0`, `variant_1`: the turns of a two-turn move) made
of method keys on the scene root, one per command of the script, at the 60 Hz frame the game runs
it. Tracks are grouped by kind: camera, fades, Pokémon, particles, sounds, commands not played yet
(`note`) and the script's waits. A track holds one key at a time, so commands of the same frame
are on several tracks.

`TBw2MoveAnimation` reads those keys and runs them itself at 60 steps a second:

- `camera_preset`, `camera_move`, `camera_shake` drive `TBattleCamera` (`begin_script`,
  `script_op`), so the camera and the particles stay in step. With `pixel_perfect` the camera
  cannot zoom in on a Pokémon as B2W2 does, so a close-up leaves it as far from the top of the
  screen as B2W2 shows it, counted in the pixels its effects are drawn at: what falls from the top
  of B2W2's screen (Thunderbolt) still comes from the top of this one.
- `emit`, `emit_ortho`, `emit_at`, `emit_moving` add `TSplEmitter`s. Move emitters live in B2W2's 3D
  stage: `TBw2Projection` projects each particle with B2W2's default camera and lays that view over
  Tessera's stage so that both Pokémon fall on their slots at their size.
- `stage_fade`, `mon_fade`, `mon_move`, `mon_scale`, `mon_rotate`, `mon_alpha`, `mon_pause` port
  the game's fades and `BtlvEffTool_Move`.
- `mon_vanish(who, mode)` is `McssSetMode` (`BtlvEffvm_CmdMcssSetMode`, `BtlvMcss_SetVanish` in
  `btlv_mcss.c`): the Pokémon is shown (0) or hidden (1) at once, with no animation of its own;
  3 hides it remembering whether it already was and 4 brings back what 3 hid, 5 shows everyone.
  `shadow_vanish` is `McssSetValue` (`BtlvMcss_SetShadowVanish`), the shadow alone. Both go
  through `TBattleSlot.set_gone` / `set_shadow_gone`. What a script leaves hidden stays hidden
  after the animation: that is how Fly, Bounce, Dig, Dive, Shadow Force and Sky Drop take the
  user (and Sky Drop its target) out of sight in their first variant, and their second variant
  shows it again (see "Two-turn moves" in BATTLE.md for who shows it when the move is cut short).
- What a script moves below the Pokémon's place is under the ground and is not drawn
  (`TAnimatedSpeciesSprite.sunk`, set by `_fit_sunk` from the sprite's position and scale): Dig and
  Dive sink the user and the ground cuts it at its feet. B2W2 has no command for it: the sprite is
  a polygon in the 3D stage and the ground's own polygons are in front once it is below them
  (seen in the game: only the flame and the wing tips of a Charizard are left before it is hidden).
- `bg_load`, `bg_move`, `bg_wave`, `set_vanish` are the effect's own background (the DS's BG 3,
  Hyper Beam's streaks): the importer draws each one whole to `battle/scene/effects/bw2/bg/<N>.png`
  and the scene shows it at x2, repeating, fixed to the screen behind the platforms and the
  Pokémon, while `set_vanish` hides the platforms (0), the field (1) or that background (2).
- `sound`, `sound_slide` play the sound and slide its pitch or volume. Their last argument is the
  script's delay in steps, which goes by during a wait too (a later key would not: keys after a
  `wait_for` only run once it is over). The pan is kept in the keys but not played.
- `wait_for(kind)` waits until the camera, the Pokémon, the particles and the fades are really
  done, then playback goes on from the next key. The gap the importer leaves after it is an
  estimate for the editor only.
- `end` ends the animation; the Pokémon and the stage are left as they were.

Tracks of other nodes added to the scene are played along by the AnimationPlayer.

Not played yet (kept as `note` keys and listed by the importer): `BgMove`'s swings, `SetVanish` of one side's platform, `IfVarConst` branches, `ChangeScript`, orbiting emitters, cries and the less common
sprite commands.

## Essentials scenes

Godot keeps one key per time on a method track and drops the others, so the importer
(`tools/pokebw2/move_animations/tscn.py`, `SAME_TIME_STEP`) puts keys of the same frame 0.001 s
apart. Scenes written before that (332 of the 1286 in `../TesseraAnimations/essentials`) lost
calls, a background that was never shown among them: import them again before installing them.
`TSkyMoveAnimation.change_layer` keeps the running change's targets for the values a later call
leaves out.

The `play` animation runs at 20 frames a second. Every cel is a `TSkyCell` (a Sprite2D) at
`Cells/<name>/Sprite` with one track per value that changes: `position`, `scale`,
`rotation_degrees`, `flip_h`, `frame` (the 192x192 pattern), `visible`, `modulate` (opacity) and
the cel's own `blend`, `tint`, `tone`, `priority` and `focus`. Values that never change are
properties of the node. Coordinates are Essentials' 512x384 screen (user on (128, 224), target on
(384, 96)), so the scene plays in the editor as it was drawn.

In battle `TSkyMoveAnimation` moves and sizes each cel's parent by its `focus`: the target, the
user, the line between them (mirrored when the user is on the right) or the screen. Cels with
`priority` 0 or 2 are drawn under the Pokémon. A cel with `role` 1 or 2 is the user's or the
target's own sprite and moves the Pokémon itself. Method keys: `sound`, `set_layer` and
`change_layer` (background and foreground). Not played yet: cries and the timings' flashes.

Essentials draws in screen coordinates with the two Pokémon at fixed points; a focus only adds how
far that Pokémon stands from its point. Tessera's Pokémon stand elsewhere and at other sizes, so a
cel focused on one Pokémon is placed from that Pokémon only while it is near it: one drawn near the
other Pokémon's point (an OppMove's charge over the foe in `gigavolthavoc_opp`, Dragon Ascent's
dive onto the target when the foe uses it) is placed from the other Pokémon, blended between 40%
and 60% of the way (`_anchored`, `ANCHOR_BLEND`). Without it those cels went off the screen. The
background, the foreground and the cels that follow the screen cover the screen the camera shows,
in the stage's own coordinates (`_view_in`): the stage is moved by the camera. Essentials' 512x384
screen is stretched over the screen shown (1.25 across and 0.94 down at 640x360), and a cel that
follows the screen grows by the larger stretch: Origin Pulse's white flash is nine 192 px squares
laid edge to edge over Essentials' screen, which at their own size left bands of the screen
uncovered.

## Tests

`tests/pokebw2/battle/test_move_animations.gd`: the two scenes' keys and tracks, the projection,
and a battle that plays both.
