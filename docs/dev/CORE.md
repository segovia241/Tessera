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
| `t_behavior.gd` | `TBehavior` | Behavior registry (rule flags per tile behavior id) |
| `t_motion.gd` | `TMotion` | Motion ids and per-frame pixel / jump tables |
| `t_map_grid.gd` | `TMapGrid` | Packed per-cell data |
| `t_actor.gd` | `TActor` | One character's grid state |
| `t_actor_component.gd` | `TActorComponent` | Per-actor extension hooks |
| `t_controller.gd` | `TController` | Base for anything that decides steps |
| `t_player_controller.gd` | `TPlayerController` | Input-agnostic player rules |
| `t_npc_controller.gd` | `TNpcController` | Data-driven NPC movement types |
| `t_world.gd` | `TWorld` | Actors, occupancy, collision checks, tick |

Nodes (`nodes/`): `TesseraMap`, `TesseraActor`, `TesseraPlayer`. `TesseraTouchPad` and the input sources
`TInputSource`, `TActionInput` live with the rest of input in `addons/tessera_runtime/input/` (see Input
below). `TesseraNetwork` (multiplayer) is described in `docs/dev/NETWORKING.md`.

## Tick order

`TesseraMap._physics_process` (60 Hz) runs:

1. `TesseraPlayer.poll_input()` for each player: reads input sources (by default `TActionInput`,
   which reads `TGameInput`) into
   `TPlayerController.set_input(dir, run)`; an interact press while standing calls `TWorld.interact`.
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
- `LEAVE_WATER` when a swimming actor faces land whose only problem is the water/land change.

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
over a platform into stairs. The Collision layer overrides `blocked` and elevation, 0 included; its
TileSet has no behavior layer. This matches pokeemerald, where elevation is per-cell map data painted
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

## NPC movement types

`TNpcController.kind`, with `directions`, `speed`, `delays`, `rotate_delay`, `clockwise`,
`route_loop`:

| Kind | Behavior | pokeemerald counterpart |
|---|---|---|
| `FACE` | never moves | `FACE_*` |
| `LOOK_AROUND` | waits 32/64/96/128 frames, faces a random allowed direction | `LOOK_AROUND`, `FACE_*_AND_*` |
| `WANDER` | waits, faces a random direction, steps if free | `WANDER_*` |
| `BACK_AND_FORTH` | walks from home in `directions[0]` until out of range, back home, repeat; walks in place when blocked | `WALK_*_AND_*` |
| `ROTATE` | turns every 48 frames | `ROTATE_*` |
| `ROUTE` | walks the `directions` list in order, waits facing the step when blocked | `WALK_SEQUENCE_*` (generalized) |

Randomness: one 32-bit LCG per controller (`x = x * 1103515245 + 24691`, output `x >> 16`), seeded by
`TesseraActor` from the map seed, actor id and cell. Same seed and same tick order give the same
movement on every peer.

## Extension points

- **Behaviors**: `TBehavior.register(id, "name", flags)` with ids from 64. Rule flags the core
  understands: `F_GRASS`, `F_WATER`, `F_NO_RUN`, `F_SLIDE`, `F_LEDGE`, `F_WALL_*`, `F_FORCE`, plus a
  direction in bits 12..14 for ledges and force tiles. Bits from `F_CUSTOM_START` are free for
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

Add a `kind` constant to `TNpcController`, a branch in `update`, the matching entry in
`TesseraActor.Movement` and `_make_controller`, and a test in `tests/core/test_core_motion.gd`. Use only
`random()` for randomness.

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

`tools/demo/make_demo_assets.gd` draws the template's placeholder art (characters in `assets/characters/`, tiles in `assets/tiles/`) with the Image API and builds its
tilesets and demo map. With `addons/tessera_runtime` linked into `templates/game_base/addons/`:

```
godot --headless --path templates/game_base -s "$PWD/tools/demo/make_demo_assets.gd" -- images
godot --headless --path templates/game_base --import
godot --headless --path templates/game_base -s "$PWD/tools/demo/make_demo_assets.gd" -- scene
```

Remove the link and `templates/game_base/.godot/` afterwards.

## Tests

`tests/core/test_core_collision.gd`, `tests/core/test_core_motion.gd`, `tests/core/test_core_rules.gd` (one test per
rule of `docs/dev/COLLISION_AUDIT.md` that the other two did not cover), `tests/core/test_map_scene.gd`, with helpers in
`tests/lib/t_core_fixtures.gd` (ASCII grids). Run with `tests/run.sh test_core_collision` etc.
Input: `tests/input/test_input.gd` (bindings, layouts, save/load to a scratch path under
`~/.cache/tessera_tests`, game actions, template defaults, touch pad against key presses).
