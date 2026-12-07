# Core: grid movement and collision

`addons/tessera_runtime/core/` is pure logic: `RefCounted` classes, no nodes, no physics bodies.
`addons/tessera_runtime/nodes/` wraps it for scenes. The behavior follows the Game Boy Advance and
Nintendo DS grid RPG model (pokeemerald's `event_object_movement.c` / `field_player_avatar.c` and
the B2W2 decompilation's `ActorRouteCollCheckCore`), reimplemented with generic names. The runtime
holds no game-specific rules: modules add them through the registries described below
(see `docs/dev/MODULES.md`).

## Files

| File | Class | Role |
|---|---|---|
| `t_dir.gd` | `TDir` | Directions and vectors |
| `t_collision.gd` | `TCollision` | Collision flags and special results |
| `t_behavior.gd` | `TBehavior` | Behavior registry (rule flags per tile behavior id; soft ground `F_SINK`: TILE_BEHAVIORS.md) |
| `t_motion.gd` | `TMotion` | Motion ids and per-frame pixel / jump tables |
| `t_map_grid.gd` | `TMapGrid` | Packed per-cell data |
| `t_actor.gd` | `TActor` | One character's grid state |
| `t_actor_component.gd` | `TActorComponent` | Per-actor extension hooks |
| `t_controller.gd` | `TController` | Base for anything that decides steps |
| `t_player_controller.gd` | `TPlayerController` | Input-agnostic player rules |
| `t_npc_controller.gd` | `TNpcController` | NPC movement (BW2 move codes) |
| `t_world.gd` | `TWorld` | Actors, occupancy, collision checks, tick |
| `t_talk.gd` | `TTalk` | Talk sessions of a world: lock, pause, turn, resume |
| `t_talk_session.gd` | `TTalkSession` | One talk between a talker and a target |
| `t_talk_target.gd` | `TTalkTarget` | Per-actor talk settings component (`turns_to_talker`) |

Nodes (`nodes/`): `TesseraMap`, `TesseraActor`, `TesseraPlayer`. `TesseraTouchPad` and the input sources
`TInputSource`, `TActionInput` live with the rest of input in `addons/tessera_runtime/input/` (see Input
below). `TesseraNetwork` (multiplayer) is described in `docs/dev/NETWORKING.md`.

## Tick order

`TesseraMap._physics_process` (60 Hz) runs:

1. `TesseraPlayer.poll_input()` for each player: reads input sources (by default `TActionInput`,
   which reads `TGameInput`) into
   `TPlayerController.set_input(dir, run)`; an interact press while standing and unlocked calls
   `TWorld.interact`, then `TesseraMap.begin_talk` when a non-player was found and something
   listens to `talk_started` (see Talk sessions).
2. `TWorld.tick()`: for each actor in insertion order:
   1. `controller.update(world, actor)` (may start a motion),
   2. each component's `tick`,
   3. advance the actor's motion one frame.
3. `TesseraActor.sync_view()` for each node: position, sprite frame, z index.

Deciding and advancing in the same pass per actor reproduces the GBA order (player input first, then
each object's movement callback, which both decides and moves). A motion started in a tick moves its
first pixel in that same tick, so continuous walking has no idle frame between tiles: three tiles take
exactly 48 frames. A motion started from outside the tick (scripts, network) moves its first pixel
on the next tick.

Removing an actor during a tick is deferred to the end of the tick.

## Steps and occupancy

A motion has a table of cumulative pixel offsets, an optional jump arc, a number of cells it shifts
at start (`start_cells`) and an optional halfway shift (far jump). On start the actor's `cell` becomes
the destination and `previous_cell` the origin; at the end `previous_cell = cell`. This is
`ShiftObjectEventCoords` / `ShiftStillObjectEventCoords`.

Occupancy is `Dictionary[Vector2i, Array]` (cell to actors). It holds every actor, solid or not:
collision skips non-solid occupants, while `actor_at` (current cells only) and `interact` find them, like
pokeemerald's `GetObjectEventIdByPosition`, which matches coordinates and elevation and ignores
collision flags, so a non-solid sign or NPC can still be talked to. `_shift` adds the new footprint and
removes the footprint of the old `previous_cell` except cells still covered by the new `cell` or
`previous_cell`; `_shift_still` removes the origin. So while a step is in progress the actor
occupies both cells (B2W2 checks both `gPos` and `initGPos`; emerald checks `currentCoords` and
`previousCoords`). Arrays are reused once created, so steady-state ticks allocate nothing.

A far jump (`JUMP_FAR`, ledges) occupies the ledge cell during its first half and shifts to the
landing at frame 16, like pokeemerald (`InitJump`, then `UpdateJumpAnim`) and B2W2
(`FieldAcmdTCB_JumpInit`, then the second `FldAct_StepGPosInDir` in `FieldAcmdTCB_JumpMove`); neither
reserves the landing. Tessera does, without changing occupancy or timing: from the start of the jump
until the halfway shift the actor is listed as a landing reservation, and collision treats its
`motion_to` footprint as taken (`jumper_landing_at(cell, elevation, ignore)`, elevation compatible
with the jumper's current level or the landing cell's). Otherwise another actor could step onto the
landing during the first half and share the cell after the shift, which breaks the one-actor-per-cell
invariant the network authority relies on (players passing through each other are the only actors
allowed to share a cell, see Players passing through players). The reservation ends at the shift, on `place_actor`, on
`remove_actor` and when the motion is completed early.

Footprints grow right and up from the anchor cell (B2W2 `collisionWidth/Height`): an actor at
`cell` with `size = (2, 2)` covers `cell`, `cell + (1, 0)`, `cell + (0, -1)`, `cell + (1, -1)`.

## Collision evaluation

`TWorld.check_cell(actor, dest, dir)` computes every flag and ORs them (B2W2 style), so callers can
see all reasons at once; `TCollision.primary` gives the pokeemerald priority when one reaction is
needed.

1. `OUT_OF_RANGE`: `dest` outside `home_cell ± walk_area` (per axis, -1 = unlimited).
2. For every footprint cell of `dest`:
   - outside the grid: `BLOCKED | OUT_OF_BOUNDS`;
   - blocked tile: `BLOCKED`;
   - ledge behavior: `BLOCKED` (only the player's ledge rule can use it, see below);
   - counter behavior: `BLOCKED` (interaction reaches across it, see Interaction);
   - water: `BLOCKED` unless the actor is swimming or the cell has elevation 15 (a bridge over water);
     a swimming actor entering a non-water cell gets `HEIGHT`.
3. Directional walls: the behavior of the actor's current cell blocks exiting through side `dir`,
   the behavior of `dest` blocks entering through the opposite side (emerald's
   `IsMetatileDirectionallyImpassable`, B2W2's `TILE_EXIT_BLOCK_CHECKS` / `TILE_ENTER_BLOCK_CHECKS`).
   Checked on the anchor cell only, like B2W2's first tile.
4. `HEIGHT`: elevation mismatch on the anchor: the actor's elevation is not 0, the cell's elevation
   is not 0 or 15, and they differ.
5. `ACTOR`: any solid actor in the destination footprint (current or previous cells) with a
   compatible elevation (equal, or either is 0). Only the occupant's `solid` counts: a non-solid
   actor is no obstacle but is still stopped by solid ones (B2W2's `CheckActorNewPosOtherActorCollision`
   skips others whose collision is off and never looks at the mover's own flag). The landing cell
   of a solid actor in the first half of a far jump counts as occupied (see Steps and occupancy);
   when several jumps reserve the same cell, the first matching reservation (in reservation order)
   decides, the same rule `jumper_landing_at` uses for spawn placement. With `players_pass_through`, an `is_player` mover skips `is_player` occupants and their landing
   reservations (see below).

### Players passing through players

`TWorld.players_pass_through` (default true; `TesseraMap` takes it from the project setting
`tessera/multiplayer/players_pass_through`, a session from the host) mirrors B2W2's comm actors:
`src/ov036/field_comm_actor.c` creates the other players with collision disabled (flag 0x80), which
`CheckActorNewPosOtherActorCollision` skips. Tessera applies it only between actors that both have
`TActor.is_player`: when the mover and the occupant are players, the occupant is ignored on its
current cell, its previous cell during a step, every cell of its footprint and the landing its far
jump reserves. Everything else is unchanged in both directions: NPCs block players, players (one
or several on a cell) block NPCs, NPCs block NPCs, map collision, elevation and ledges apply as
usual. With the flag off, players block each other as before. The rule lives only in
`_actor_collides` / `_landing_reserved`, so `check_cell`, `resolve_move` (ledge landings, leaving
water) and `check_step` (the authority's validation) all agree.

Occupancy needs no special case: a cell's array lists every actor covering it, `_occupy` adds the
actor only if absent and `_vacate`, `place_actor`, `remove_actor`, `_shift`, `_shift_still` and
`cancel_motion` only remove that actor, so a player leaving, stepping off, being placed back
(rollback), removed or disconnected never clears another player listed on the same cell, and an NPC
keeps seeing the cell as occupied while any solid actor stays there. Lookups stay O(1) per cell plus
the (short) occupant list and allocate nothing.

`actor_at(cell, elevation, ignore)` returns the first non-player covering the cell, otherwise the
first player, skipping `ignore`: a game object on a cell wins over players standing on it, and a
player can still be found and talked to (B2W2 looks up comm actors in front of the player with
`FldCommActSys_FindActor`). `interact` passes the interacting actor as `ignore`.

Why this order and combination: out-of-range comes first in pokeemerald so NPC patrols turn around
instead of bumping; map collision beats elevation, elevation beats actors, so a wall is reported as a
wall even when someone stands behind it. Combining flags costs nothing extra per step and keeps the
B2W2 information available to modules.

`resolve_move(actor, dir)` adds special results on top (pokeemerald's
`CheckForObjectEventCollision`): registered move resolvers first, then the built-in rules:

- `LEDGE_JUMP` when the actor is not swimming, `dest` is a ledge facing `dir` and the landing cell
  (two cells away) is not blocked, out of bounds or occupied. Deviation from pokeemerald and B2W2:
  neither checks the landing cell; Tessera does because peers can stand there in multiplayer. A
  swimmer never jumps ledges (B2W2's surf commands have no jump).
- `LEAVE_WATER` when a swimming actor faces land whose only problem is the water/land change, the
  land is at the swimmer's elevation or at 3 (`can_land_at`, Emerald's `CanStopSurfing`) and nobody
  stands there at the land's level. Emerald puts water at elevation 1 and land at 3, so hopping in
  (`check_step(HOP)`) likewise accepts water at another elevation from an actor at 3
  (`can_enter_water_at`) and checks characters at the water's level. Field Surf: `docs/dev/SURF.md`.

`check_step(actor, dir, speed)` validates any motion: in-place motions always pass; `JUMP_FAR`
needs `LEDGE_JUMP`; `HOP` needs `LEAVE_WATER` or a free water cell (entering water); walking speeds
need `NONE`. `try_step` = `check_step` + `force_step`. The network authority validates with it.

## Elevation

Same rules as `ObjectEventUpdateElevation`, applied at spawn, at every cell shift and at step end:
if the current or previous cell has elevation 15, the actor keeps its elevation; otherwise it takes
the current cell's. `draw_elevation` remembers the last non-zero elevation and drives `z_index`
(`TesseraActor.z_for_elevation`: even levels 4..12 draw at z 2, 13..14 at z 3, others at z 0; put
layers that cover actors at z 1).

Consequences: stairs (elevation 0) connect levels; a bridge (15) keeps actors at the level they came
from, so walkers on top (4) and swimmers below (3) on the same cell do not collide; leaving the bridge
requires a cell of the actor's level.

## Building the grid from tiles

`TesseraMap.build_grid` starts every cell at `default_elevation`, applies the TileMapLayers with
`z_index <= 0` in tree order, then the Collision layer. On normal layers `blocked` is ORed, while an
elevation of 0 and the behavior `normal` count as unset and keep the value below: a TileSet with an
`elevation` layer reads 0 for every tile nobody painted, so letting 0 through would turn decoration
over a platform into stairs. Then the data layers (`Collision`, `Behavior`, the group
`tessera_data`) override, 0 and `normal` included, the fields their tile names in `data_fields`
(`TDataTiles`); a tile set without `data_fields` overrides `blocked` and elevation, as the old
collision tile set did. See `docs/dev/MAP_PROPERTIES.md`. This matches pokeemerald, where elevation is per-cell map data painted
apart from the metatile graphics (Porymap's collision layer), and behaviors come from the metatiles.

## Motion tables

Defined at 16 px tiles, frame counts never change with tile size. For other sizes the cumulative
offsets and arcs are scaled by `size / 16` (integer division), so 16 px tables are exact and others
end exactly on the tile.

| Motion | Frames | Pixels per frame at 16 px | Source |
|---|---|---|---|
| `WALK_SLOW` | 31 | 1, 0, 1, 0 ... 1 | `UpdateWalkSlow` |
| `WALK` | 16 | 1 | `MOVE_SPEED_NORMAL` |
| `RUN`, `FAST` | 8 | 2 | `MOVE_SPEED_FAST_1` |
| `CURRENT` | 6 | 2, 3, 3, 2, 3, 3 | `MOVE_SPEED_FAST_2` |
| `FASTER` | 4 | 4 | `MOVE_SPEED_FASTER` |
| `FASTEST` | 2 | 8 | `MOVE_SPEED_FASTEST` |
| `JUMP` | 16 | 1, arc `JUMP_Y_NORMAL[f]` | jump, distance normal |
| `JUMP_FAR` | 32 | 1, arc `JUMP_Y_HIGH[f >> 1]`, second cell at frame 16 | jump 2 (ledges) |
| `JUMP_IN_PLACE` | 16 | 0, arc `JUMP_Y_HIGH[f]` | jump in place |
| `HOP` | 32 | 1 every other frame, arc `JUMP_Y_HIGH[f >> 1]` | special jump (water in/out) |
| `IN_PLACE_SLOW` | 32 | 0 | walk in place slow (bump) |
| `IN_PLACE` | 16 | 0 | walk in place normal |
| `IN_PLACE_FAST` | 8 | 0 | walk in place fast (turn) |
| `IN_PLACE_FASTER` | 4 | 0 | walk in place faster |

The last frame of every jump has arc 0.

## Player controller

`TPlayerController.update` per tick, mirroring `PlayerStep`:

While `is_locked()` the held direction counts as none and `TesseraPlayer` ignores interact presses.
A lock is either the plain `locked` flag (one owner, kept for simple games) or `lock(owner)` /
`unlock(owner)`, a set keyed by the owner's instance id: the player stays locked until every owner
has unlocked, so an in-game menu closing never releases a lock a cutscene still holds.

1. If a motion is in progress: only a bump (`IN_PLACE_SLOW`) can be interrupted, and only by
   holding another direction (B2W2 `FieldPlayerGrid_CheckAllowUpdate` / `DecideCommandNormalBraking`;
   pokeemerald also interrupts when the blocked way clears, B2W2 waits for the bump to end).
   Otherwise nothing happens this tick.
2. Forced movement, once the player has moved at least once (`PLAYER_AVATAR_FLAG_CONTROLLABLE`):
   on a slide tile (ice) keep going in `movement_dir` at `FAST` with `actor.sliding = true` (no walk
   animation); on a force tile walk in its direction. A slide stops at anything in the way, ledges
   included, and sets `slide_stopped`: the slide does not start again from that tile, not even after
   a turn, until the player takes a normal step (B2W2 `ConstMoveUpdate_STRAIGHT` and
   `GRID_FLAG_CONST_MOVE_END_SPOT`). A blocked force tile passes special results (ledges) to their
   handler, like pokeemerald's `DoForcedMovement`. If the way is blocked, control returns.
3. Input (`MovePlayerNotOnBike`, B2W2 `DecideCommandNormal*`): no direction → `NOT_MOVING`; a
   direction different from `movement_dir` while `NOT_MOVING` → `TURN_DIRECTION` and `IN_PLACE_FAST`
   (8 frames, tap to turn), except when run is held and allowed here and the player is not swimming
   (B2W2 "running turns without stopping"); a turn only starts from standing: after a turn, while
   walking or after a bump any held direction moves at once (B2W2 `DecideCommandNormalTurning`);
   otherwise `MOVING`: `resolve_move`, then
   - a special result is passed to the handler registered for it (`register_special(result,
     callable)`; built in: `LEDGE_JUMP` → `JUMP_FAR`, `LEAVE_WATER` → `HOP`);
   - any other non-zero result → `TWorld.bump` (`IN_PLACE_SLOW` + `bumped` signal);
   - free: `FAST` when swimming, `RUN` when run is held, allowed and the current tile is not
     `no_run`, else `WALK`.

Holding a new direction therefore turns for 8 frames and then walks (in whatever direction is held
by then); changing direction while already walking walks immediately; holding run while pressing a
new direction runs off without turning.

## Interaction

`TWorld.interact(actor)` looks at the facing cell; when that cell's behavior is `counter`, it looks
one cell further (B2W2 `FindActorForInteraction` with `MapTile_IsReceptionCounter`; pokeemerald's
`GetInteractedObjectEventScript` does the same when nobody stands on the counter, which a blocked
counter makes the same thing). It finds an actor whose current footprint covers the cell
with a compatible elevation, solid or not (a non-player before a player, never the interacting
actor itself), and emits `interacted(actor, target, cell)` with the cell it looked at.
`interaction_cell(actor)` and `find_interaction_target(actor)` do the same lookup without the
signal (the network authority uses them to validate a client's talk). An actor in the middle of a
step is found on its destination cell, never on the cell it is leaving: B2W2 moves `gPos` to the
destination when the step starts (`FieldAcmdTCB_WalkInit` calls `FldAct_StepGPosInDir`) and
`FindActorForInteraction` calls `FindActorByGPos` with `checkInit = FALSE`, so `initGPos` (the cell
being left) is not looked at.

### Talk sessions

`TWorld.get_talks()` returns the world's `TTalk` (`core/t_talk.gd`, created on first use; it holds
the world through a `WeakRef`, so there is no reference cycle). `TesseraPlayer.poll_input` calls
`TesseraMap.begin_talk(player, target)` after `interact` finds a non-player, when something listens
to `TesseraMap.talk_started` and `talk_on_interact` is on; game code can call `TTalk.begin(talker,
target, peer = 0)` itself. The B2W2 sequence it reproduces:

1. **The A press.** `FieldEventProvider_Grid_CheckForEvent` (`src/ov036/fieldmap_event.c`) reads A
   only when the player's observe status is `END` or `NONE` (not mid-step), finds the actor with
   `FindActorForInteraction` (counter reach, height match, not hidden), and only when the actor has
   a valid script calls `FieldPlayer_ForceBrake` and starts `EventScriptCall_Create` with the actor
   as the script's parent (`CreatePlayerXActorScriptCall`, `src/ov036/field_rail_loader.c`).
   Tessera: `poll_input` interacts only when the player is idle and unlocked; "has a script" is
   "something listens to `talk_started`", otherwise nothing stops or turns. The running event keeps
   the player from moving: Tessera locks the talker's `TPlayerController` with the session as
   owner (`lock(session)`).
2. **Pausing.** Talk scripts start with `ActorsPauseAll` (3404 uses in `res/field/scripts`).
   `PauseEventMModels` (`src/ov036/scrcmd_field_actor.c`) calls `DisableAllButEventActorsMovement`:
   every actor's move code is disabled at once (`DisableAllActorsMovement`, movement flag 8, checked
   in `FldAct_UpdateMoveProcGrid`), while the player, the script's actor (the talk target), the
   follower and the paired Trainer are left running if they are mid-move, and
   `WaitAndDisableEventMovement` disables each one when its move ends (`IsActorFlag16`, the moving
   flag). Tessera sets `TController.paused` on every non-player actor (`pause_all`, the default
   offline) or only on the target, then waits for the target's `step_finished`. A controller that
   was already paused by someone else (a script, network replication) is counted but left paused
   at the end.
3. **Turning.** `ActorSetEyeToEye` (`Scrcmd_FieldActor_ActorSetEyeToEye`) sets the parent actor's
   facing to the opposite of the player's facing with `CheckSetActorFaceDir`, which does nothing
   when the actor has `ACTOR_FLAG_FACE_DIR_LOCK`. It is a script command, not automatic, but 1928
   talk scripts use it right after the pause. Tessera turns the target when the session becomes
   ready (`TWorld.face(target, TDir.opposite(talker.facing))`, so `turned` fires and replicates),
   unless the target has a `TTalkTarget` component (`TTalkTarget.NAME = &"talk"`) with
   `turns_to_talker = false`, which covers both the scripts that skip the command and locked
   facings. `TTalk.face_talker(session)` turns on demand, for a script that turns later. Then
   `TTalk.started(session)` fires, and `TesseraMap.talk_started(session, talker_node, target_node)`
   for sessions of this peer.
4. **Resuming.** Talk scripts end with `ActorsUnpauseAll` (`Scrcmd_Vm_ActorsUnpauseAll` in
   `src/ov012/scrcmd_vm.c`: `EnableAllActorsMovement` on every actor). Tessera: `TTalk.end(session)`
   (or `TesseraMap.end_talk`) unpauses the controllers this session paused (reference counted
   across sessions), unlocks the talker and fires `ended`. The target keeps its new facing, as in
   B2W2. A session also ends when its talker or target is removed from the world.

`TTalkSession` (`core/t_talk_session.gd`): `talker`, `target`, `cell` (the interaction cell),
`peer` (0 for this peer's talkers, a peer id for remote players' talks run by the authority),
`state` (`WAITING`, `ACTIVE`, `ENDED`), `refused`, `remote`, `held` (actors it holds paused).
`TTalk`: `begin`, `end`, `end_all`, `confirm`, `refuse`, `face_talker`, `session_for(talker)`,
`is_talking(actor)`, `is_held(actor)`, `sessions()`, `pause_all`, `set_remote(handler)`, signals
`started`, `ended`. A talker has at most one session; beginning again with the same target returns
it, a different target ends the old one first. Players are never talk targets (B2W2 has nothing to
copy; game code can still use `interacted`).

Deviations:

- Actors other than the target finish the step they are taking and then stop; in B2W2 their move
  code is disabled at once and they freeze between two cells until `ActorsUnpauseAll`. Freezing a
  motion mid-step would need `TWorld.tick` to skip `_advance` for paused actors.
- B2W2 decides per script whether to pause and turn; Tessera does both for every talk, with the
  per-actor `turns_to_talker` flag for the actors that must keep their facing.
- `ActorsUnpauseAll` enables every actor; Tessera only resumes what the session paused.
- Online, only the target pauses (`pause_all` is false on every world `TNetWorldSync` runs and
  comes back when the session stops), since NPCs are shared with players who are not talking. See
  `docs/dev/NETWORKING.md` (Talks).

## NPC movement types

`TNpcController` reimplements the grid move codes of the BW2 decompilation: `src/ov036/field_actor_movecode.c`
(init and move functions, declared in `include/field/field_actor_movecode.h`), the move code table
`ACTOR_MOVE_CODE_FUNCTION_TABLES` in `src/ov036/field_actor_movedata.c` (ids in `generated/move_codes.txt`),
the action commands they run (`src/ov036/field_actor_acmd.c`) and the walk area check
(`IsGPosOutsideActorWalkArea` / `ActorRouteCollCheckCore` in `src/ov012/field_actor_tool.c`).

### Timing

The BW2 field runs in 30 FPS mode (`GameData_Set30FPSMode` in `src/ov036/fieldmap.c`), so a move
code runs once every two vblanks. Every kind except `ROUTE` decides only on odd `TWorld.frame`
values (`FIELD_TICKS = 2`), so every BW2 frame count is used unchanged; motions keep their 60 Hz
tables and a BW2 8-frame walk (`ACMD_WALK_8F`) is the 16-tick `WALK`, a walk in place
(`ACMD_STAY_WALK_8F`) is `IN_PLACE`. BW2's "the action command ended this frame, the next state
runs next frame" becomes "not moving at this decision, run the next state now"; nothing decides while
`actor.is_moving()`. Using the world frame keeps every NPC on the same field frame, like BW2.

### Kinds and BW2 move codes

`TNpcController.from_move_code(code, seed)` builds the controller of a BW2 move code id (null for
codes not implemented). `kind`, `directions`, `clockwise`, `bump`, `patrol_set`, `speed` and
`route_loop` configure it directly.

| Kind | BW2 codes (id) | BW2 functions | Behavior |
|---|---|---|---|
| `FACE` | `NONE` (0), `1` (1) | `MoveCodeNone_*` | nothing |
| `FIXED_DIR` | `FACE_UP/DOWN/LEFT/RIGHT` (14-17) | `InitFixedDir*`, `MoveFixedDir` | faces `directions[0]` on its first frame, then nothing |
| `LOOK_AROUND` | `TURN_RANDOM` (2, set 0), `TURN_RANDOM_*` (6-13, sets 1-8; 45-46, sets 9-10) | `InitTurnRandomSet0..10`, `MoveTurnRandom` | init draws a wait from `sTurnWaitTimes` {16, 32, 48, 64}; each frame `timer--`; at `<= 0` draws a new wait, then a direction of the set, and faces it |
| `WANDER` | `WALK_RANDOM` (3, set 11), `_UP_DOWN` (4, set 12), `_LEFT_RIGHT` (5, set 13), `_LEFT_RIGHT_BUMP` (67, set 13) | `InitWalkRandomSet11..13`, `InitWalkRandomSet13Bump`, `MoveWalkRandom` | face (1 frame), draw wait, count it down, draw a direction, face it, check the cell: any flag → back to face; free → walk; after the walk back to face. Idle time between steps = the wait; a blocked try waits 1 + wait frames. `bump` (`WALK_RANDOM_MODE_BUMP`) only stops at `OUT_OF_RANGE` and walks into anything else |
| `ROTATE` | `SPIN_COUNTERCLOCKWISE` (18), `SPIN_CLOCKWISE` (19) | `InitSpinLeft/Right`, `MoveSpin`, `SpinStep*` | counter starts at 1 after each turn and turns when it reaches 0x18: a quarter turn every 23 frames (46 ticks). Counterclockwise up, left, down, right; clockwise up, right, down, left |
| `SWING` | `SWING` (49) | `InitSwing`, `MoveSwing`, `SwingStep*` | spin starting clockwise; after a turn that lands on the default (spawn) direction the turn direction flips |
| `BACK_AND_FORTH` | `WALK_BACK_AND_FORTH` (20) | `InitBackForth`, `MoveBackForth`, `BackForthStep*` | direction = default, or its opposite after a flip; flipped and at home → turn to the default again; `OUT_OF_RANGE` ahead → flip and take the opposite; any flag on the final cell → walk in place, else walk. No idle frame between steps; never passes home on the other side |
| `PATROL` | `ROUTE_*` (21-36, sets 14-29), `LOOP_*` (37-44, sets 30-37) | `InitRoutePatrolSet14..29`, `MoveRoutePatrol`, `InitRoutePatrolSwapSet30..37`, `MoveRoutePatrolSwap` | four-direction table, index 0..3, `limit` 2, `axis` per set. At index 2 on the home column (axis 0) or row (axis 1) → 3; at index 3 on the home cell → 0; `OUT_OF_RANGE` ahead → next index; any flag on the final cell → walk in place, else walk |
| `ROUTE` | none (Tessera) | | walks `directions` in order every tick, waiting facing the step while it is taken |

Direction sets are `sDirSet0..37` (`DIR_SETS`, 4 entries per set padded with `TDir.NONE`), in BW2
order, which decides which random value picks which direction. Patrol axes:
sets 14, 15, 18, 19, 24, 25, 28, 29, 32, 33, 36, 37 use axis 0; the others axis 1.

`TesseraActor.Movement` maps the inspector onto these: `FACE` → no controller, `LOOK_AROUND` and
`WANDER` → the BW2 set whose directions equal the `directions` flags (`set_for_mask`: walking tries
sets 11-13 first, then the turn sets 0-10; a single direction is kept as a one-entry list),
`BACK_AND_FORTH` → start from the first `route` letter or `facing`, `ROTATE` → `clockwise`,
`SWING`, `PATROL` → `patrol` (BW2 set 14..37), `ROUTE` → `route` letters. The int values of the
first six entries are unchanged, so existing scenes keep their meaning.

### Randomness

BW2 draws from the global `GFL_RandomLC` (`src/system/gfl_use.c`), NitroSDK's `MATH_Rand32`
(`lib/nitro/include/nitro/math.h`): `x = x * 0x5D588B656C078965 + 0x269EC3` (64 bit), result
`((x >> 32) * max) >> 32`. `TNpcController.random(max)` is the same formula, computed with 16-bit
partial products so no GDScript integer overflows, but each controller has its own state
(`rng_lo`, `rng_hi`), seeded by `TesseraActor` from the map seed, actor id and cell. Deviation:
the global stream would make every NPC depend on every other draw in the game (and on the frame
the game started), which peers cannot share; a per-actor stream gives the same movement on every
peer from the seed alone. Draw order is BW2's (wait before direction).

### Other deviations and gaps

- Event types are not modeled, so the trainer-only branches are left out: turning toward a running
  player in sight (`GetDirTowardPlayerInSet`, `sPlayerSightMoveCodes`), turning or moving on a B press
  near the player (`ACTOR_EVENT_TYPE_TRAINER_TURN_ON_B_PRESS`, `_MOVE_ON_B_PRESS`,
  `UpdateTriggerWait`, `sMoveCodeTurnDirs`), dashing while B is held (`IsDashEventType`, 4-frame walk),
  the mirror turn while walking (`IsMirrorEventType`) and the loop codes' turn back on sight
  (`RoutePatrolSwapStepLookForPlayer` / `SwapMoveCode`, `sPatrolSwapMoveCodes`). Without them the
  loop codes walk exactly like the route codes, which is what BW2 does for ordinary NPCs.
- Patrol: when the index is 3 and the walk area blocks, BW2 moves to index 4 and reads past the
  4-entry table (undefined); Tessera wraps to index 0. It only happens with walk areas the route was
  not made for.
- `FACE` creates no controller (BW2's `FACE_*` codes only face the spawn direction, which the actor
  already has); `FIXED_DIR` exists for `from_move_code` and `reset()`.
- The rectangle mode of the random walk (`WALK_RANDOM_MODE_IN_RECT`, `GetMoveRect`) is not
  implemented: no BW2 move code uses it.
- Speed: BW2 always walks at 8 frames per tile; `speed` can change it (walk in place follows:
  `IN_PLACE_SLOW`, `IN_PLACE`, `IN_PLACE_FAST`).
- `bump` really walks into walls and characters as BW2 does, so it can share a cell with another
  actor. Use it only where the original would.
- `FOLLOW_PLAYER` is `TFollow` (`core/t_follow.gd`), an actor component, with the line of
  followers in `TFollowers` (`docs/dev/FOLLOWERS.md`). Not implemented: `FOLLOW_PAIRED_TRAINER`
  (`field_actor_movecode_pair.c`), `HIDE_*`, `TURN_WITH_PLAYER_*`, `WALL_WALK_*`, `COMM_ACTOR` (multiplayer has its own sync) and the
  `RAIL_*` codes.

Tests: `tests/core/test_npc_movement.gd` checks each kind against the decompiled timings, turn
orders, blocked and walk area cases, the RNG and the move code table.

## Extension points

- **Behaviors**: `TBehavior.register(id, "name", flags)` with ids from 64. Rule flags the core
  understands: `F_GRASS`, `F_WATER`, `F_NO_RUN`, `F_SLIDE`, `F_LEDGE`, `F_WALL_*`, `F_FORCE`, `F_SINK`
  (soft ground, slower steps: `TILE_BEHAVIORS.md`), plus a direction in bits 12..14 for ledges and
  force tiles. Bits from `F_CUSTOM_START` are free for
  modules. Unknown ids act as normal tiles. Maps can store behaviors by name (String custom data), so
  ids can change without repainting.
- **Special collision results**: `TWorld.register_move_resolver(func(world, actor, dir, dest,
  flags) -> int)` returns `flags` unchanged or a result from `TCollision.CUSTOM_START`;
  `TPlayerController.register_special(result, func(controller, world, actor, dir) -> bool)` acts on
  it.
- **Hooks**: `cell_entered`, `step_finished`, `bumped`, `interacted` (and
  `TesseraMap.actor_interacted` with nodes) for encounters, triggers, sight checks.
- **Components**: `actor.add_component(&"name", component)`.

### Adding a built-in behavior

1. Add the constant in `TBehavior` and register it in `_ensure_builtin` with a name and flags.
2. If it needs a new rule, add a flag and handle it in `TWorld.check_cell` (passability) or in
   `TPlayerController._try_forced_movement` / `_moving` (player reaction).
3. Add a case to `tests/core/test_core_collision.gd` or `tests/core/test_core_motion.gd` and document it in
   `docs/user/MAPS_AND_COLLISION.md`.

### Adding a movement type

Add a `kind` constant to `TNpcController`, a branch in `update` (and `_start` for its init), the
matching entry at the end of `TesseraActor.Movement` (existing values are saved in scenes), a case
in `_make_controller` and `_validate_property`, the move code ids in `_CODE_KINDS` / `_CODE_PARAMS`
if it is a BW2 code, and a test in `tests/core/test_npc_movement.gd`. Use only `random(max)` for
randomness, counting in BW2 field frames.

## Networking notes

- Remote actors have no controller; apply replicated steps with `force_step`. Every motion,
  including turns and bumps, emits `step_started(actor, from_cell, dir, speed)`, so replicating that
  signal replicates everything the player does.
- `force_step` on an actor still moving completes the current motion instantly (no
  `step_finished`), keeping peers that lag behind consistent.
- The authority validates intents with `check_step` on its own world.
- `face(actor, dir)` emits `turned` only when the facing changes.

## Performance

- Per tick: one controller call and one table lookup per actor; no allocations in steady state.
- Collision checks are O(footprint cells x occupants) with Dictionary lookups, run only when a step is
  decided.
- Map data lives in `PackedByteArray` / `PackedInt32Array`; behavior flags in a `PackedInt32Array`
  indexed by id.
- Motion tables are built once per tile size and cached.

## Input

Three layers, each reading only the one below:

1. **Devices to pad buttons** (`TInputBindings`). The 24 `TPad` buttons are Input Map actions
   `pad_*`. Keyboard and gamepad events are bound to them in the Input Map; `TesseraTouchPad` presses
   them with `InputEventAction` through `Input.parse_input_event`. So `Input.is_action_pressed`,
   `_input` handlers and `is_action_just_pressed` see the same thing whatever the device.
2. **Pad buttons to game actions** (`TGameInput`). A game action is a list of pad buttons; it is
   pressed when any of them is. Results are cached in static dictionaries; a query is a dictionary
   lookup plus one `Input.is_action_pressed` per button, no allocation.
3. **Game actions to gameplay**: `TActionInput` (the default `TInputSource` of `TesseraPlayer`) reads
   `move_*`, `run` and `interact`; `TesseraMultiplayerMenu` toggles on `multiplayer_menu` with
   `TGameInput.is_event_pressed` in `_unhandled_input`.

### Bindings

- Defaults: the `pad_*` entries of `project.godot` (`ProjectSettings` `input/pad_*`, not the runtime
  Input Map, so overrides never leak into defaults). Missing actions get built-in defaults. Only the
  first two events per kind are used (two slots); other event types (touch, actions) are kept as
  they are. The template writes the built-in defaults into its `project.godot`, so game makers see
  and edit them in Project Settings > Input Map; `test_input` checks both stay equal.
- Player overrides replace a whole (button, kind) list. They are saved as text codes
  (`key:<physical keycode>`, `mouse:<button>`, `joy_button:<index>`, `joy_axis:<axis>:<+|->`) in
  `[bindings] pad_a/keyboard=...`, plus `[settings] joypad_layout`, so loading never instantiates
  objects from the file. Unknown or malformed entries are skipped. Nothing is saved automatically:
  call `save_user()` after changes.
- Keys bind by physical keycode, so WASD stays in place on AZERTY; `event_text` shows the local
  key label when the display server knows it. Gamepad bindings use device -1 (all pads).
- Deadzones: sticks 0.5 (grid movement wants a clear push), triggers 0.3, buttons 0.2.

### Gamepad layout

Godot 4.5+ reads desktop gamepads with SDL3, whose gamepad API is positional: `JOY_BUTTON_A` (0) is
always the bottom face button (Xbox A, Sony Cross, Nintendo B), 1 the right one (Xbox B, Circle,
Nintendo A), 2 the left one, 3 the top one. Godot's own docs list them that way. So on a Switch
controller the physical A button arrives as index 1. The default layout, `NINTENDO`, binds pad A to
index 1 (right), B to 0 (bottom), X to 3 (top), Y to 2 (left): the button printed A on a Switch Pro
or Joy-Con is A in the game, and on Xbox or PlayStation pads confirm is the right button (B /
Circle), in the same place as on a Switch. `POSITIONAL_XBOX` swaps 0↔1 and 2↔3 in the defaults so
A is the bottom button (Xbox A, Cross), as most PC games do. The swap applies to defaults only;
player overrides are absolute. Other defaults: L/R on the shoulders (9, 10), ZL/ZR on the trigger
axes (4, 5), + on Start (6), − on Back (4), stick clicks 7 and 8, d-pad 11..14, sticks on axes 0..3.
Home (Guide, 5) and Capture (Misc 1, 15) are not used. Android and iOS report pads through their
own APIs; Nintendo pads there are not verified yet.

### Touch pad

`TesseraTouchPad` lays its controls out from the bottom corners of the safe area
(`DisplayServer.get_display_safe_area()`, converted with `get_screen_transform()`), recomputed on
resize and viewport size changes, so it works in landscape and portrait. Left column: d-pad, left
stick above it, L and ZL above; − and the left stick click on its inner side. Right column: A, B, X,
Y diamond, right stick above, R and ZR above; + and the right stick click on its inner side.
`visible_buttons` is a bit mask of `TPad` ids (`1 << id`); any direction bit shows that whole d-pad
or stick. Each touch index holds one control until it lifts (multi-touch); the d-pad picks the
dominant axis; a stick reports each direction's raw push and presses it past the action deadzone
with `inverse_lerp(deadzone, 1, raw)`, the formula Godot uses for joypad axes. Events are sent only
when a state changes (strength quantized to 1/32). Focus loss, pausing, hiding and leaving the tree
release everything. Touches it uses are marked handled.

## Demo assets

`tools/templates/make_base_template.gd` draws the template's placeholder art (characters in `assets/characters/`, tiles in `assets/tiles/`) with the Image API and builds its
tilesets and demo map. With `addons/tessera_runtime` linked into `templates/game_base/addons/`:

```
godot --headless --path templates/game_base -s "$PWD/tools/templates/make_base_template.gd" -- images
godot --headless --path templates/game_base --import
godot --headless --path templates/game_base -s "$PWD/tools/templates/make_base_template.gd" -- scene
```

Remove the link and `templates/game_base/.godot/` afterwards.

## Tests

`tests/core/test_core_collision.gd`, `tests/core/test_core_motion.gd`, `tests/core/test_npc_movement.gd`, `tests/core/test_core_rules.gd` (one test per
rule of `docs/dev/COLLISION_AUDIT.md` that the other two did not cover), `tests/core/test_map_scene.gd`,
`tests/core/test_interaction.gd` (talk sessions: pause all or only the target, waiting for a step,
mid-step lookup, counters, the no-turn flag, foreign pauses, two talkers, removed actors, remote
mode, the map and player nodes), with helpers in
`tests/lib/t_core_fixtures.gd` (ASCII grids). Run with `tests/run.sh test_core_collision` etc.
Input: `tests/input/test_input.gd` (bindings, layouts, save/load to a scratch path under
`~/.cache/tessera_tests`, game actions, template defaults, touch pad against key presses).
