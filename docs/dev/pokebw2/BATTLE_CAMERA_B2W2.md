# How Black 2 / White 2 moves the battle camera and hides the UI

Research notes from the pokebw2 decompilation (`../pokebw2`, read only) and NoomEngine's port, the
reference for Tessera's battle camera. "PB" is `../pokebw2`, "NE" is `../NoomEngine`. Effect scripts
live in `PB/res/battle/animations/{moves,effects}/*.s`; the effect file number is the effect id
minus 0x231 (`PB/include/asm/btlv_effvm.inc:13`). Confirmed means read in the C or script source;
inferred items are marked.

## Summary

- Each move's own animation script moves the camera (572 of 601 do); the engine adds no automatic
  per-move camera.
- Stat effects are de-duplicated: one effect per mon per run of consecutive stat-ups (or downs),
  not one per stat, and in singles they never move the camera.
- Every move animation hides all top-screen UI (both HP boxes, the message window, the stat
  window) and shows it again when the animation ends.
- NoomEngine's second zoom on Work Up comes from zooming on the stat-up effect in singles, which
  B2W2 never does.

## Camera engine (`PB/src/ov168/btlv_camera.c`)

- 3D perspective camera, fovy 2 x 13 degrees (:52-54), aspect 1.35. Default pos (6.7, 6.7, 17.3),
  target (0, 2.6, 0) (:42-43, :153-160).
- `SetPosTarget`: instant cut (:69-84). `MoveTo(pos, target, frames, wait, brake)` (:92-111):
  linear, step = delta / frames, one step every `wait + 1` frames, clamped at the goal.
- Brake (:187-207): when the brake counter reaches 0 every remaining step is halved once. The first
  brake - 1 steps are full, the rest half: total steps = 2 * frames - brake + 1 (16 / 8 gives 25).
  Brake 0 or brake > frames: no brake. No other easing.
- `Shake`: additive triangle-wave offset (:114-140). Updated every frame from `BtlvEffect_Main`
  (`btlv_effect.c:392-401`), 60 fps (inferred).
- Script commands (`btlv_effvm.c`): `CameraMovePreset move, preset, frames, wait, brake`
  (:804-1060, move 0 = cut, 1 = interpolated), `CameraMove` (absolute, or relative with mode 2,
  :1062-1097), `CameraRotate` (:1100), `CameraShake` (:1124), `CameraSave` (:1162);
  `Wait EFFVM_WAIT_CAMERA` waits for the camera (:2790-2798).
- Every preset keeps the same pos - target offset (6.7, 4.1, 17.3) (doubles/triples enemy shots
  (6.5, 4.1, 17.3)): each shot is a translation of the rig, so in 2D it is a pan plus a zoom.

| Shot (preset id) | pos / target | Zoom on the subject (inferred arithmetic) | Source |
|---|---|---|---|
| DEFAULT (8, 17) | (6.7, 6.7, 17.3) / (0, 2.6, 0) | 1.0 | camera.c:42 |
| SINGLE_PLAYER (0) | (5.79, 5.95, 19.8) / (-0.91, 1.85, 2.5) | player x0.88 (dolly back, pan) | effvm.c:526,529 |
| SINGLE_ENEMY (1) | (6.6, 6.95, 6.9) / (-0.1, 2.85, -10.4) | enemy x1.50 | same |
| DOUBLE PLAYER_1 / 2 (2, 4) | (2.7, 5.2, 17.3) / (-4, 1.1, 0); (6.7, 5.2, 17.3) / (0, 1.1, 0) | x1.14 / x1.03 (mostly a pan) | :533-542 |
| DOUBLE ENEMY_1 / 2 (3, 5) | (8.6, 6.95, 6.9) / (2.1, 2.85, -10.4); (4.6, ...) / (-2.1, ...) | x1.45 / x1.49 | same |
| WIDE (14) | (8.7, 7.7, 23.8) / (2, 3.6, 6.5) | x0.65 player, x0.80 foe | :506,515 |
| SAVED (13) | the `CameraSave` value, else DEFAULT | | :819 |

- Sprite size: at rest on DEFAULT, WIDE or a slot shot, sprites are "flat" (fixed size)
  (:822-826, :2795-2797); going WIDE through a preset also scales all sprites to 0.65 (player
  side) and 0.725 (foe side) (:1018-1021, `ScaleAllMcss` :4522). Other shots scale sprites with
  the camera (`ResetMcss` :3817).
- Resolved ids (:829-953): 9 = ATTACKER (the attacker's shot); 11 = DEFENDER by the move's target:
  single target -> the defender; ALL_ADJACENT / ALL / FIELD (Surf, Earthquake, Rain Dance) -> WIDE
  in doubles and triples, the foe shot in singles; USER_SIDE -> the attacker's side.
  15 / 16 = ATTACKER_SLOT / DEFENDER_SLOT: singles -> no camera move; doubles -> PLAYER_1/2 for the
  player's mons, DEFAULT for enemy slots. 14 WIDE is ignored in singles.

## Events

Typical move pattern: `CameraMovePreset 1, 9|11, 16, 0, 8` ... `CameraMovePreset 1, 8, 16, 0, 8`.
Tackle: defender (`moves/tackle.s:9,23`); Work Up, Swords Dance: attacker (`work_up.s:9,25`);
Surf: attacker -> shake -> defender (wide in doubles) -> default (`surf.s:9-45`).

| Event | Camera | UI |
|---|---|---|
| Wild intro 0x231 | Cut to SINGLE_ENEMY, yaw -45, rotate back over 20 f (brake 10), DEFAULT over 20 f (`effects/000.s:10-52`) | Message window faded around it (`btlv_scu.c:679-733`) |
| Trainer intro 0x237 | Cut near the trainer, ENEMY over 70 f, DEFAULT over 30 f brake 28 (`effects/006.s`) | Same |
| Move use | The move script's presets | Message window fades out first (`btlv_scu.c:2140-2147`); both HP boxes hidden and BG1-3 off (message window, stat window) at script start (`effvm.c:618-628`), except Transform, Mirror Move, Nature Power; restored at script end (`effvm.c:577`, `:2778-2781`) |
| Stat up / down 0x261 / 0x262 | Preset 15 over 24 f then 17 over 24 f (`effects/048.s`, `049.s`): nothing in singles; doubles: player slots only | HP boxes and message window untouched |
| Status, item, ability, other per-position effects | Mostly 15 -> 17: nothing in singles | Unchanged |
| Switch in 0x26d | 15 -> 17 plus landing bumps (`effects/060.s`) | HP box shown after the effect (`btlv_scu.c:2321-2329`) |
| Switch out | No camera (`059.s`) | HP box removed after the effect (`btlv_scu.c:2277-2282`) |
| Faint 0x23b | Triples only: wide, then DEFAULT (`effects/010.s`) | That mon's HP box removed before the effect (`btlv_scu.c:2201-2207`) |
| Weather 0x268-0x26b, recall 0x26c | No camera | Unchanged |
| Command select | `BtlvEffect_ZoomCamera(pos, MOVE, 10, 0, 8)` (`btlv_input.c:3550-3553`): 0x23f singles, 0x240 / 0x241 doubles: a 7-frame pan, e.g. pos (5.7, 5.2, 17.3) / target (-1, 1.1, 0), then `CameraSave` (`effects/014.s`), about x1.05 | Unchanged |
| Doubles move menu | 0x244: WIDE over 16 f and sprites scaled (`btlv_input.c:1102-1105`, `effects/019.s`) | Unchanged |
| Idle in the command menu | After 900 frames (300 with a setup flag) with no screen change, a random wander 0x235 or 0x24c-0x250: slow `CameraMove` pans of 30-500 frames with big brakes ending at SAVED (`btlv_effect.c:1359-1405`, `effects/004.s`, `027-031.s`); leaving the menu plays 0x236: back to DEFAULT over 16 f, sprite scale reset, HP boxes on (`btlv_effect.c:1134-1143`, `effects/005.s`) | |

Mega Evolution, Primal Reversion, Dynamax and Terastallization are not in Gen 5: there is no B2W2
reference for them.

## Idle wander

`BtlvEffect_UpdateIdleEffect` (`btlv_effect.c:1359-1405`), modes and starts at :1122-1155:

- Modes (`btlv_effect.h:207`): OFF, ON, COMMAND, WAIT_MSG. ON (a key or touch stops the wander and
  plays 0x252) is never set by the game.
- COMMAND: set when the command screen opens (`btlv_input.c:1044`); `BtlvInput_StartFingerCursor`
  (:3550-3553) restarts the count and plays the command framing. Keys and cursor moves do not restart
  it. `BtlvEffect_RestartIdleEffect` (stop, count from 0) is also called by the doubles / triples
  move screen with 0x244 (:1102-1105) and by a rotation (:2577). The singles move screen and the
  target screen (:1123) leave the wander running.
- Count: `idleEffectWait` 900 frames, 300 with `BTL_SETUP_FLAG_SHORT_IDLE_WAIT` (:355-358), set from
  the regulation's idle setting (`btl_setup.c:104-116`).
- Play: when no effect is busy, a random pick of `sIdleEffects` (0x235, 0x24c-0x250, :205), never
  the last one; the next starts as soon as one ends. WAIT_MSG (`BtlvCore_StartWaitMsg`, link battle
  waiting) with `BTL_SETUP_FLAG_MSG_IDLE_EFFECTS` picks `sIdleEffectsWaitMsg` (0x24a, 0x24b) instead.
- Stop (`BtlvEffect_StopIdleEffect`, going to the standby screen `btlv_input.c:1014` or a cancel
  `btlv_core.c:685`): 0x236 (default over 16, sprite scale reset), or 0x251 after WAIT_MSG wanders.
- Each wander (`effects/004.s`, `027.s`-`031.s`, variant 0 only: `BtlvEffect_Start` passes no
  variant): `McssCameraMode 0` (sprites keep their size); if the doubles move menu scaled the
  sprites, default over 16, scale 1.0, 60-100 frames; then 2 to 5 absolute `CameraMove`s
  (position and target apart) of 30 to 500 frames with long brakes, some `WaitFrames`, and
  `CameraMovePreset 1, 13, 50, 0, 40` back to the saved command framing (100 / 90 in `031.s`).

## Stat-change batching (confirmed)

The server queues one stat effect per stat, each followed by its message
(`btl_server_flow.c:5958-5977`); the client plays each (`btl_client.c:5775-5826`). The view skips
a repeat (`btlv_effvm.c:612-617`):

```c
if (wk->move >= BTLV_EFFECT_FIRST && (wk->move == 0x261 || wk->move == 0x262) && wk->lastMove == wk->move &&
    wk->lastAttacker == attacker) {
    return;
}
```

A repeat of the same stat effect on the same mon with no other effect in between is skipped
entirely (no camera, particles or sound). Messages do not break the run; an ability popup clears it
(`btlv_scu.c:2704`, `btlv_effect.c:1163-1165`). Work Up / Dragon Dance: one stat-up effect, two
messages. Shell Smash: one down and one up effect. Growl in doubles: one per foe.

## NoomEngine's bug

NoomEngine merges consecutive `-boost` lines (`NE battle_scene.gd:456-459`, :1930-1931,
:2139-2150), but its stat effect runs `camera 15` through `BattleCamera.preset_b2w2`
(`bw2_effect_player.gd:142-144`) and `battle_camera.gd:237-243` maps 15 to `slot_frame(slot)` in
every style. So Work Up in singles zooms on the attacker for the move, resets, then zooms again for
the stat effect. Also: its brake gives 2f - b steps instead of 2f - b + 1 and does not brake when
b == f (`battle_camera.gd:264-275`); HP boxes stay visible during moves; its idle sway is an invented
sine wave; command-select framing and the doubles wide move menu are missing; other paths use sine
easing.

## Design for Tessera

1. Keep B2W2's shots as data (rig pos / target tables, mon anchors from `DEFAULT_POS_*` in
   `btlv_mcss.c:198-222`), projected to 2D frames {center offset, zoom} with the B2W2 perspective.
2. One mover reproducing `BtlvCamera_Update`: linear steps every wait + 1 ticks, one halving at the
   brake, clamp at the goal, fixed 60 Hz tick, shake as an additive offset. No tweens.
3. A pure preset resolver (preset, attacker, defender, move target, battle style) -> shot or no-op.
4. One effect runner with a single "last effect + mon" pair that skips repeated stat effects.
5. UI rules as in the table: hide HP boxes and the message box for move animations, show them after;
   faint removes the box before, switch-in shows it after, switch-out removes it after; stat,
   weather and status effects leave the UI alone.
6. Sprites at a fixed size at rest; WIDE scales them to 0.65 / 0.725.
7. Idle wanders after 900 ticks in the command menu; leaving the menu returns to DEFAULT in 16.
