# Battle camera (`addons/tessera_pokebw2/battle/camera/`)

Black 2 / White 2's battle camera and its rules for hiding the battle UI, on Tessera's 2D stage.
The research behind it, with the decompilation's line numbers, is `BATTLE_CAMERA_B2W2.md`.

## Files

| File | Class | Role |
|---|---|---|
| `t_battle_camera_rig.gd` | `TBattleCameraRig` | B2W2's 3D tables (default, `sCamPos*` / `sCamTarget*`, `DEFAULT_POS_*` anchors), the perspective projection (fovy 26°) and `frame_for(pos, target, subject)` onto a layout's slot markers |
| `t_battle_camera_frame.gd` | `TBattleCameraFrame` | One 2D frame: `focus` (stage point at the screen centre) and `zoom` |
| `t_battle_camera_shots.gd`, `camera_shots.tres` | `TBattleCameraShots` | The preset shots per battle size, generated, editable in the inspector |
| `t_battle_camera_mover.gd` | `TBattleCameraMover` | `BtlvCamera_Update`: linear steps every `wait + 1` ticks, one halving at the brake, clamp, triangle-wave shake; `glide_to`, the eased move of the idle wanders (a Tessera choice) |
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
  after `idle_ticks` the idle wanders play one after another (see "Idle wander" below); choosing
  plays 0x236 (default over 16, scale reset).
- At rest the camera does not process. `speed` 0 plays every track at once.
- Pokémon out of view (`hide_out_of_view`, on by default): each time the camera goes to a shot
  (`_go`: presets, custom moves, `focus` for Mega / Primal / Dynamax / Tera / Z and Kuronia's
  effects, the command pans), every slot whose B2W2 anchor would be off B2W2's screen at that
  camera fades out (`slot.modulate.a`) over the camera's move, and back in when it comes back. See
  "Pokémon out of view" below.

## Pokémon out of view

What B2W2 does (read 2026-12-06):

- No code hides "the other Pokémon" when the camera closes in. The foe close-ups are camera
  positions (`sCamPosSingleEnemy`, `sCamPosEnemy1`, `sCamPosEnemy2` with their targets, in
  `btlv_effvm.c`, used by `BtlvEffvm_CmdCameraMovePreset` and the camera tracks) that stand just
  above and behind the player's Pokémon: projected with B2W2's camera (`btlv_camera.c`, fovy 26),
  the player's anchor lands about 680 px left and 700 px below the screen's centre on the single
  foe shot (the screen is 256 x 192), so the near Pokémon is simply not drawn. The other shots
  (player, wide, default) keep everyone on screen.
- The emulator shows it: `~/.cache/pokebw2_emu/mv_dbl/sheet.png` (a double battle; on Darumaka's
  Belly Drum the camera is on the foes and the player's Charizard and Arceus are gone; on the
  player's own moves both foes stay).
- Hiding a Pokémon on purpose is per script, with effect commands: `McssSetMode` (3 hides one
  remembering it, 4 restores, 5 shows all; `BtlvEffvm_CmdMcssSetMode` -> `BtlvMcss_SetVanish` /
  `BtlvMcss_RestoreVanish`, `btlv_mcss.c`), in 46 scripts: the user of Fly, Dig, Dive, Bounce,
  Shadow Force, Sky Drop, Teleport, U-turn, Brave Bird, Extreme Speed, Aqua Jet, Acrobatics, Feint
  Attack, Fusion Bolt, Snatch, Sky Attack; the target of Dragon Rush, Dark Void, Sky Drop,
  Whirlwind; effects 003, 008, 009, 025, 026, 060, 082, 084, 090, 091, 095, 099-110. Those play in
  Tessera as `mon_vanish` keys of the move scenes (`TBw2MoveAnimation`). `McssSetVanish` is not a
  hide: it is `BtlvMcss_SetAnimPause`. `SetVanish` (`BtlvEffect_SetVanish`, `btlv_effect.c`)
  hides the stage, the field or one side's platform, never a Pokémon.

What Tessera does: the flat stage pans (`pixel_perfect`) or zooms, and the near Pokémon stays on
screen where B2W2's would have left it, often over the foe (Primal Groudon, Gigantamax Charizard).
So the camera works out, for the shot it goes to, which slots B2W2's camera would not have on screen
(`in_view`: the anchor projected with the shot's position and target, allowed `OUT_OF_VIEW_MARGIN` =
64 DS pixels at the default depth for the sprite around it) and fades them out over the camera's move
(at once on a cut); they fade back in when a shot shows them again. The relative `CameraMove`
(mode 2) adds its offset to the last camera; `SAVED` goes back to the camera of the last `save`.

The mechanic transitions (Mega, Primal, Dynamax, Tera, Z, the template's and Kuronia's) move the
camera only through `focus` and `release`, so they follow the same rule: a focus on a foe hides the
player's side, a focus on the player's Pokémon hides nobody (B2W2's player shots keep the foes in
view). The copies of a sprite those effects draw outside the slot follow its fade too: the Dynamax
aura (`TBattleDynamaxEffect`) and Kuronia's Tera crystal look (`kuronia_tera_effect.gd`).

Differences: B2W2's Pokémon leaves the screen sliding out of the frame, Tessera's fades where it
stands. With the rule on, every foe close-up hides the player's side: the attacker of a move
filmed on the foe (Precipice Blades, Origin Pulse) is not seen in that shot, as in B2W2. Turn it
off with `hide_out_of_view` on the `Camera` node. The idle wanders hide nobody (they play over the
menus, where the player must see their Pokémon; B2W2's own wanders do take parts of the field out
of its view).

## Tests

`tests/run.sh test_battle_camera`: mover (25 steps for 16 / 8, 17 for brake = frames, 16 without
brake, wait spacing, the halving, no overshoot, shake); the resolver table in singles and doubles;
the generated data and shots; the backdrop covers every shot; Work Up, Shell Smash, Tackle and
Growl from Showdown's own protocol; Growl in doubles; HP box rules over the whole singles_001 battle
and the fallback of Torch Song; doubles command framing, wide move menu, back, choice; idle wander
(`_test_idle_wander`: starts after `idle_ticks`, keeps going, leaving returns to default;
the menus leave a wander going, the choice ends it and plays 0x236 back to the default framing,
a new command menu wanders again, a camera effect ends it, `wander_through_menus` off cuts it;
`_test_idle_wander_smooth`: `b2w2_ticks`, the glide's easing, a doubles wander sweeping the stage
with no jump between ticks, a cut wander easing back onto the menu framing, `wander_smooth` off);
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

That limit holds the menu framing only, not the idle wanders: see below.

## Idle wander ("afk")

What the camera does while the player leaves a choosing menu open. B2W2's behaviour, with its line
numbers, is in `BATTLE_CAMERA_B2W2.md` ("Idle wander").

### What it does

1. A menu opens (`command_select`, `move_menu`, `menu_changed`): `_stop_idle()` resets the count and
   `_idle_on` turns on.
2. After `idle_ticks` ticks `_next_idle()` picks one of `IDLE_EFFECTS` (`idle_0` to `idle_5`, never
   the same as the last one) and plays its track; when it ends the next one starts at once.
3. Each track is B2W2's own script, built into `camera_tracks.json` by
   `tools/pokebw2/battle/build_battle_camera.gd`: `idle_0` = 0x235 (`effects/004.s`), `idle_1` to
   `idle_5` = 0x24c-0x250 (`effects/027.s`-`031.s`). Every `CameraMove` becomes a 2D frame (pan and
   zoom of the whole `Stage`) through `TBattleCameraRig.frame_for`; the final preset 13 (SAVED)
   comes back to the menu framing.
4. With `wander_smooth` (the default) each move is a `TBattleCameraMover.glide_to`: it lasts what
   B2W2's move lasts (`TBattleCamera.b2w2_ticks`: `2 * frames - brake + 1` steps with a brake,
   `frames` without, times `wait + 1`) but eases in and out (smoothstep) instead of B2W2's constant
   steps and sudden halving. The pauses between moves (`WaitFrames`) are B2W2's.
5. The wander is not held by the menu limit (`menu_zoom_in` off): `_free_on` lets `_shown()` show
   the camera state as it is. A wander starts from the framing shown (`mover.cut(_shown(...))`) and
   its return to SAVED goes to the menu framing (`_limited(saved_state)`), so nothing jumps.
6. With `wander_through_menus` (the default, a Tessera choice) a wander that is playing goes on
   through every menu (Fight, Pokémon, Bag, Info, targets, the next Pokémon's command menu):
   `command_select`, `move_menu` and `menu_changed` leave it alone (`_wandering()`). The choice
   ends it as B2W2 does: `leave_menu` stops it and plays 0x236 from wherever the camera is to the
   default framing over 16 frames, and the presenter waits for it (`TBattleCamera.wait_free`)
   before a move's animation starts, so every move starts from the default framing. Until
   2026-11-30 the wander went on through the choice and the move's camera started from where the
   wander was, while its animation already played (measured: the wander went 94 frames past the
   choice). A move or an effect that uses the camera also ends a wander (`play_move`,
   `play_effect`, `play_effect_between`, `focus`, `begin_script` call `_end_idle()`).
7. When a wander is cut otherwise (`wander_through_menus` off), `_free_on` turns off and
   `_free_left` counts `wander_release` ticks during which `_shown()` blends from the free view to
   the menu framing (smoothstep), whatever track runs next. Choosing (`leave_menu`) turns `_idle_on`
   off and plays 0x236, as with the option on.

### Settings (node `Camera` of `battle_scene.tscn`)

| Property | Default | Effect |
|---|---|---|
| `idle_ticks` | 900 in the script, 60 in `battle_scene.tscn` | Ticks with no screen change before the first wander. B2W2: 900, 300 with `BTL_SETUP_FLAG_SHORT_IDLE_WAIT` |
| `wander_smooth` | true | Eased 2D glides, free of the menu limit. Off: B2W2's linear steps and brake, held inside the menu framing (in doubles that leaves little more than the zoom-outs) |
| `wander_release` | 16 | Ticks a cut wander takes to ease back onto the menu framing (B2W2's 0x236 takes 16) |
| `wander_through_menus` | true | The wander goes on through the menus and the choice until a move or an effect uses the camera. Off: B2W2's cuts (command screen, doubles move screen, choosing) |
| `menu_zoom_in` | false | The menu framing limit (see "Menus over the stage") |
| `hide_out_of_view` | true | Fades the Pokémon B2W2's camera would not have on screen (see "Pokémon out of view") |

### Where to change what

- A path, a time or the order of moves: B2W2's scripts are the source; change them only by
  rebuilding `camera_tracks.json` with the tool. A Tessera-only wander would be a new entry in
  `effects` (same op format, see "Tracks") added to `IDLE_EFFECTS`.
- The feel of each move (the easing curve): `TBattleCameraMover.glide_to` / `tick` (`GLIDE` flag).
- How far a wander may go: `bounds` (the backdrop) clamps the view; the zoom comes from B2W2's
  positions through `TBattleCameraRig.frame_for`.
- What the menu shows while no wander plays: `_limited()`.

### Differences from B2W2 and what is not done

- B2W2's camera is 3D: its wanders turn the field (the foe and the player's sides slide apart).
  Tessera pans and zooms the whole flat stage. A depth-by-depth version (each side and a sheared
  backdrop) was tried on 2026-11-30 and rejected by the owner: the wander stays 2D.
- Eased glides instead of B2W2's linear steps and brake (owner's request for a more natural move).
- The wanders leave the menu limit; B2W2 has no such limit (its menus are on the other screen).
- `battle_scene.tscn` starts wandering after 60 ticks, B2W2 after 900.
- B2W2 cuts a wander on the command screen, on the doubles / triples move screen (with 0x244), on a
  rotation and on choosing (0x236); Tessera lets it go on until a move or an effect uses the camera
  (owner's choice, 2026-11-30), so a doubles move menu opened during a wander does not go wide.
  When no wander plays, Tessera restarts the count on every menu (`move_menu` in singles too,
  `menu_changed` for targets and the party); B2W2 does not on its singles move and target screens.
- B2W2 also wanders while a link battle waits for the other player (`BtlvCore_StartWaitMsg`, mode
  WAIT_MSG: the same six, or 0x24a / 0x24b with the regulation flag) and ends with 0x251 or 0x236.
  Tessera's wait panel leaves the camera at rest.
- On a route backdrop the view can reach the art's flat top when a wander looks up.
