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

### The animation library (outside Tessera)

Every animation of both sources is exported once to a library beside the project
(`../TesseraAnimations`), so moves are installed from there without the sources:

```
python3 tools/pokebw2/import_move_animations.py bw2 --all --out ../TesseraAnimations/pokebw2
python3 tools/pokebw2/import_move_animations.py sky --all --out ../TesseraAnimations/essentials

python3 tools/pokebw2/install_move_animations.py pokebw2 flamethrower thunderbolt
python3 tools/pokebw2/install_move_animations.py essentials ember        # with ember_opp
python3 tools/pokebw2/install_move_animations.py pokebw2|essentials --all | --list | --installed
```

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

## Tests

`tests/pokebw2/battle/test_move_animations.gd`: the two scenes' keys and tracks, the projection,
and a battle that plays both.
