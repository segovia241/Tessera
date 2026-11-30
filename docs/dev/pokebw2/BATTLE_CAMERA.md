# Battle camera (`addons/tessera_pokebw2/battle/camera/`)

Black 2 / White 2's battle camera and its rules for hiding the battle UI, on Tessera's 2D stage.
The research behind it, with the decompilation's line numbers, is `BATTLE_CAMERA_B2W2.md`.

## Files

| File | Class | Role |
|---|---|---|
| `t_battle_camera_rig.gd` | `TBattleCameraRig` | B2W2's 3D tables (default, `sCamPos*` / `sCamTarget*`, `DEFAULT_POS_*` anchors), the perspective projection (fovy 26°) and `frame_for(pos, target, subject)` onto a layout's slot markers |
| `t_battle_camera_frame.gd` | `TBattleCameraFrame` | One 2D frame: `focus` (stage point at the screen centre) and `zoom` |
| `t_battle_camera_shots.gd`, `camera_shots.tres` | `TBattleCameraShots` | The preset shots per battle size, generated, editable in the inspector |
| `t_battle_camera_mover.gd` | `TBattleCameraMover` | `BtlvCamera_Update`: linear steps every `wait + 1` ticks, one halving at the brake, clamp, triangle-wave shake |
| `t_battle_camera_presets.gd` | `TBattleCameraPresets` | `CameraMovePreset`'s resolver: (preset, attacker, defender, target, singles / doubles) -> shot or no-op |
| `t_battle_camera.gd` | `TBattleCamera` (node `Camera` of `battle_scene.tscn`) | Runs the tracks at 60 ticks per second, moves `Stage`, sizes the slots, command-menu framing and idle wander |
| `camera_tracks.json` | | Generated camera tracks of every Gen 5 move and of the effects the scene uses, and every Showdown move's target |
| `tools/pokebw2/battle/build_battle_camera.gd` | | Builds `camera_tracks.json` and `camera_shots.tres` from `../pokebw2` |

Run the tool after changing the slot markers of `battle_scene.tscn` (the shots follow them):
`godot --headless --path . -s res://tools/pokebw2/battle/build_battle_camera.gd -- [pokebw2 dir]`.

## Shots

Every B2W2 preset translates the rig, so on a flat stage a shot is a pan and a zoom. For each
layout the default camera's screen is mapped onto the stage per axis by least squares over the
anchors (singles: player, foe; doubles: PLAYER_1 = near a, ENEMY_1 = far a, PLAYER_2 = near b,
ENEMY_2 = far b). A shot of one Pokémon takes that Pokémon's depth ratio as the zoom and puts it
where B2W2 shows it; a shot without a subject (default, wide, the command framing, idle moves) takes
the mean ratio and matches the anchors' mean position. Results: singles enemy x1.50, player x0.88;
doubles PLAYER_1 x1.14, PLAYER_2 x1.03, ENEMY_1 x1.45, ENEMY_2 x1.49, wide x0.73 (B2W2: x0.65 near,
x0.80 far).

The mover steps (focus x, focus y, zoom) linearly where B2W2 steps the 3D position and target; the
zoom of a dolly is not exactly linear, the difference is under a pixel for these moves. Steps use
floats with a tolerance at the goal, so a move takes exactly `2 * frames - brake + 1` steps
(B2W2's fixed point can add one step when the distance does not divide evenly).

Sprites are "flat" (fixed size on screen) at rest after the default, slot or wide presets and in the
menus, and scale with the camera on the other shots, as `BtlvEffvm_ResetMcss` and `cameraReset` do;
the wide preset and the doubles move menu also scale them to 0.65 (near) and 0.725 (far). The camera
does it with the slot node's scale, so the effects keep animating the sprite freely.

The backdrop (`Stage/Sky`, `Stage/Ground`) spans (-320, -120) to (960, 520), which covers every
preset, the command framing, the wide move menu and the idle wanders; `TBattleCamera.bounds` holds
the view inside it, so the few move scripts whose own `CameraMove` goes further
stop at the edge instead of showing the void.

## Tracks

`camera_tracks.json`: `moves` (Showdown id -> `{"ops", "entries"}`), `effects` (same, by name) and
`targets` (Showdown id -> Showdown target). The script file of a move is found by its header
(`MOVE_X's animation: member N`), N is the move number, and every Showdown move with that `num`
gets the track (all Hidden Power types). Files past move 559 are skipped. `entries` are the
variants (two-turn moves: 0 charges, played on `-prepare`; 1 strikes). Ops:

| Op | Meaning |
|---|---|
| `["p", move, preset, frames, wait, brake]` | `CameraMovePreset` (move 0 cuts) |
| `["m", mode, x, y, z, tx, ty, tz, frames, wait, brake]` | `CameraMove` in world units (mode 2 is relative) |
| `["s", dir, amplitude, frames, wait, count]` | `CameraShake` |
| `["save"]` | `CameraSave` |
| `["cm", type, attacker_only]` | `McssCameraMode` (0 flat, 1 depth) |
| `["sc", side, scale, frames, wait]` | `McssScale` of all (0), the near (1) or the far side (2) |
| `["w", frames]` | `Wait ALL / CAMERA`: until the camera stops and at least `frames` ticks |
| `["f", frames]` | Time passing: `WaitFrames`, one frame per command while the script yields, other waits |
| `["v", var, value]`, `["if", var, cmp, value, op]`, `["j", op]` | `SetVar`, `IfVarConst`, `Jump` on the variables the camera needs |
| `["cs", move]`, `["e"]` | `ChangeScript`, `End` |

What the camera waits for besides itself (particles, sprite moves, fades) is estimated by the tool
from the commands' frame counts, a particle emitter counting 30 frames and any task at most 180:
the scripts do not hold particle lifetimes. Switch-in keeps only its camera (15 over 24, the
entrance, 17 over 24).

Moves without a track (after Gen 5) use a fallback by target: self and own side -> attacker shot;
single target -> defender; spread (`allAdjacent`, `allAdjacentFoes`, `all`) -> wide in doubles,
the foe in singles; 16 frames in, brake 8, 30 ticks on the shot, 16 back. Mega Evolution, Primal
Reversion, Ultra Burst, Z-Power and Terastallization have no B2W2 reference: they get the
attacker shot over 16 frames (brake 8) while their effect plays, then default (a Tessera choice).

## Rules applied by the presenter

- Move animation (not `[still]`): the message box fades out in 6 frames and every HP box is hidden
  (the layout's `hud`) except for Transform, Mirror Move and Nature Power (they keep the HP boxes,
  the message box still goes); the camera plays the track while the placeholder animation plays;
  both come back when it ends. Signals `animation_started` / `animation_finished`.
- One "last effect + Pokémon" pair: moves, stat, status, switch-in, faint and mechanic effects set
  it; a stat-up (stat-down) on the same Pokémon right after a stat-up (stat-down) is skipped, flash
  and camera; messages and hits do not touch it; `-ability` or a `[from] ability:` event clears it.
  Work Up: one excursion, one stat-up effect, two messages. Shell Smash: one down, one up. Growl in
  doubles: one per foe.
- Stat (`stat_up` / `stat_down`), status and switch-in effects use presets 15 -> 17: nothing in
  singles, the near slots' shots in doubles; they leave the UI alone.
- Faint: the HP box goes before the faint effect. Switch-in: shown after the entrance. Switch-out:
  removed after the effect.
- Choosing: the command menu plays 0x23f / 0x240 / 0x241 (a 7-frame pan, then saved); the doubles
  move menu 0x244 (wide over 16, sprites scaled); party and target menus restart the idle count;
  opening of a wild battle: the wild Pokémon comes in on `wild_intro` (0x231: cut to its shot, held
  32 frames, default over 20); the player's on `player_intro` (to its shot over 24, back over 24;
  B2W2's 0x232 pulls the view back for the trainer's throw, which this stage does not show); a Ball
  thrown hides the message box and the HP boxes and plays `ball` (0x23a:
  default over 10, a push toward the target while the Ball flies, the target's shot over 10) and the
  default framing comes back over 40 frames after "Gotcha!" or over 20 when the Pokémon breaks out;
  after `idle_ticks` (B2W2 waits 900 frames, 300 with `BTL_SETUP_FLAG_SHORT_IDLE_WAIT`; the battle scene sets 60 so the stage never looks still) one of the six wanders (0x235, 0x24c-0x250, never the same twice) plays,
  and another when it ends; choosing plays 0x236 (default over 16, scale reset).
- At rest the camera does not process. `speed` 0 plays every track at once.

## Tests

`tests/run.sh test_battle_camera`: mover (25 steps for 16 / 8, 17 for brake = frames, 16 without
brake, wait spacing, the halving, no overshoot, shake); the resolver table in singles and doubles;
the generated data and shots; the backdrop covers every shot; Work Up, Shell Smash, Tackle and
Growl from Showdown's own protocol; Growl in doubles; HP box rules over the whole singles_001 battle
and the fallback of Torch Song; doubles command framing, wide move menu, back, choice; idle wander;
timed playback ending at rest without processing or allocating; no orphan nodes.
`tests/pokebw2/battle/scene_lib/capture_battle_camera.gd` saves screenshots (needs a display).

## Menus over the stage (a Tessera choice)

B2W2 shows its menus on the bottom screen, so its command framing (0x23f, 0x240 / 0x241: a pan and a
slight zoom toward the active Pokémon) never hides anything. Tessera draws the menus and HP boxes over
the stage, where that zoom hid the Pokémon behind its HP box and cut big foes (a far Mega Charizard
X), and in doubles the sideways pan slid the other near Pokémon under the HP boxes. So by default
(`TBattleCamera.menu_zoom_in = false`), while a menu is open the camera never zooms in nor raises
the stage, keeps the sideways pan in singles and stays on the default framing in doubles. Set
`menu_zoom_in` to get B2W2's exact framing.
