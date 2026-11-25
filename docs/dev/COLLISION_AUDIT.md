# Collision and grid movement audit

Offline (single world) grid collision and movement of `addons/tessera_runtime/core/` checked rule by
rule against pokeemerald, the pokebw2 (B2W2) decompilation and NoomEngine (the previous engine, a
GDScript port of pokeemerald). Rule of the audit: when pokeemerald and B2W2 disagree, Tessera follows
B2W2 unless its docs give a reason for another choice; when something looks odd but the original does
it, it stays.

Abbreviations. pokeemerald: `EOM` = `src/event_object_movement.c`, `FPA` = `src/field_player_avatar.c`,
`FCA` = `src/field_control_avatar.c`. pokebw2: `FAT` = `src/ov012/field_actor_tool.c`, `FPG` =
`src/ov036/field_player_grid.c`, `FME` = `src/ov036/fieldmap_event.c`, `FAM` =
`src/ov036/field_actor_movecode.c`. NoomEngine: `OE` = `addons/nova_rpg/object_event.gd`, `PA` =
`addons/nova_rpg/player_avatar.gd`, `RM` = `addons/nova_rpg/rpg_map.gd`. Tessera: `W` = `t_world.gd`,
`PC` = `t_player_controller.gd`, `NC` = `t_npc_controller.gd`, `B` = `t_behavior.gd`, `C` =
`t_collision.gd` (all in `core/`). Tests: `col` = `tests/core/test_core_collision.gd`, `mot` =
`tests/core/test_core_motion.gd`, `rules` = `tests/core/test_core_rules.gd`.

Verdicts: **matches**; **fixed** (changed in this audit); **kept** (differs on purpose, reason given);
**missing** (not built in, left to modules); **n/a** (does not apply to a 2D grid).

| # | Rule | pokeemerald | pokebw2 | NoomEngine | Tessera | Verdict | Test |
|---|---|---|---|---|---|---|---|
| 1 | Blocked tile stops a step | EOM `GetCollisionAtCoords` (`MapGridGetCollisionAt`) | FAT `CheckBlockedCollPathToPosition` (`MapTile_BlocksCollision`) | OE `get_collision_at_coords` | W:160 `check_cell` | matches | col `_test_walls_and_bounds` |
| 2 | Outside the map | EOM `GetCollisionAtCoords` (`GetMapBorderIdAt == CONNECTION_INVALID`, impassable) | FAT `ActorRouteCollCheckCore`: blocked 0x2, out of bounds 0x10 and, with no terrain, height 0x8 | OE `get_collision_at_coords` (`is_border_invalid`) | W:157 `BLOCKED \| OUT_OF_BOUNDS` | kept: no `HEIGHT`; Tessera uses pokeemerald's elevation model (CORE.md, Elevation), where outside cells have elevation 0 | col `_test_walls_and_bounds`, rules `_test_rule_footprint_out_of_bounds` |
| 3 | Every footprint tile is checked against the map | n/a (1x1 objects) | FAT `CheckBlockedCollPathToPosition` (width x height loop) | n/a | W:154 `check_cell` | matches | col `_test_footprint`, rules `_test_rule_footprint_out_of_bounds` |
| 4 | Walk area (range around home) | EOM `IsCoordOutsideObjectEventMovementRange` (0 = unlimited) | FAT `IsGPosOutsideActorWalkArea` (-1 = unlimited, 0 = no movement on that axis) | OE `is_coord_outside_movement_range` | W:137 `is_outside_walk_area` (-1 unlimited) | matches pokebw2 | col `_test_walk_area`, rules `_test_rule_walk_area_zero_locks_axis` |
| 5 | Out of range makes patrols turn around instead of bumping | EOM `MovementType_WalkBackAndForth_Step2` (`COLLISION_OUTSIDE_RANGE`) | FAM `FieldActorMovecode_BackForthStepWalk` (`collision & 1`) | OE movement types | NC:89 `_back_and_forth` | matches | mot `_test_npc_back_and_forth` |
| 6 | Elevation of the target vs the actor's current elevation | EOM `IsElevationMismatchAt(currentElevation, x, y)` | FAT `ActorRouteCollCheckCore` (height difference >= 20) | OE `is_elevation_mismatch_at` | W:41 `is_elevation_mismatch`, W:173 | matches pokeemerald (Tessera's documented 2D model) | col `_test_elevation` |
| 7 | Elevation 0 is a transition: from it, onto it, and actors on it collide with all | EOM `IsElevationMismatchAt`, `AreElevationsCompatible` | n/a (3D heights) | OE `are_elevations_compatible` | W:35, W:41 | matches | col `_test_elevation`, `_test_bridge` |
| 8 | Elevation 15 (bridge) keeps the actor's level | EOM `ObjectEventUpdateElevation` | n/a | OE `update_elevation` | W:382 `_update_elevation` | matches | col `_test_bridge` |
| 9 | Elevation updates at every cell shift | EOM `UpdateObjectEventElevationAndPriority` (per frame, coords change at shifts) | FAT `FldAct_StepGPosInDir` | OE `update_elevation_and_priority` | W:365 `_shift`, W:375 `_shift_still` | matches | col `_test_elevation` ("elevation updates at step start") |
| 10 | A stepping actor occupies its current and previous cell | EOM `DoesObjectCollideWithObjectAt` (`currentCoords`, `previousCoords`) | FAT `CheckActorNewPosOtherActorCollision` (`gPos`, `initGPos`) | OE `does_object_collide_with_object_at` | W:392 `_actor_collides`, W:365 `_shift` | matches | col `_test_double_cell_occupancy`, rules `_test_rule_player_blocked_by_previous_cell` |
| 11 | Actors collide only at compatible elevations | EOM `AreElevationsCompatible` | FAT `CheckActorNewPosOtherActorCollision` (`dy < 1`) | OE `are_elevations_compatible` | W:392 | matches | col `_test_elevation`, `_test_bridge` |
| 12 | NPC vs player | same functions both ways | same functions both ways | same | W `check_cell` for every actor | matches | rules `_test_rule_npc_blocked_by_player` |
| 13 | NPC vs NPC | same | same | same | same | matches | mot `_test_npc_wander_area` |
| 14 | Non-solid actors | no such flag | FAT `CheckActorNewPosOtherActorCollision` skips others with flag 0x80 (`SetActorCollisionEnabled`); the mover's own flag is not read | none | W:175 | fixed: a non-solid mover used to pass through solid actors; now only the occupant's `solid` counts | col `_test_non_solid_interact`, rules `_test_rule_non_solid_mover_still_collides` |
| 15 | Multi-tile footprints vs actors | n/a | FAT `CheckAreaOverActor`, `GetCollExtent` (grows +x and up) | n/a | W:392, W:409 `_occupy` | matches | col `_test_footprint` |
| 16 | Ledges are one way, jumped only in their direction | EOM `GetLedgeJumpDirection` | FPG `FieldPlayerGrid_DecideCommandNormalMoving` (`MapTile_IsLedge*` == dir) | PA `_get_ledge_jump_direction` | W:196 `resolve_move` | matches | col `_test_ledges`, mot `_test_ledge_jump` |
| 17 | Ledges block plain walking and NPCs | ledge metatiles are impassable | FPG `DecideCommandNormalMoving` needs `hit & 2` | same as pokeemerald | W:164 | matches | col `_test_ledges` ("npc check sees ledge as blocked") |
| 18 | A ledge jump covers two cells | FPA `PlayerJumpLedge` (`GetJump2MovementAction`) | FPG `FieldPlayerGrid_UpdateNormalJump` (`ACMD_JUMP_2`) | PA `player_jump_ledge` | `TMotion.JUMP_FAR`, W `_advance` halfway shift | matches | col `_test_ledges`, mot `_test_jump_tables` |
| 19 | Landing cell occupied or a wall | not checked | not checked | not checked | W:404 `_landing_flags` | kept: checked on purpose because peers can stand there in multiplayer (CORE.md) | col `_test_ledges` ("landing occupied"), rules `_test_rule_ledge_into_wall` |
| 20 | Ledges while swimming | FPA `ShouldJumpLedge` ignores surfing | FPG `FieldPlayerGrid_DecideCommandSurfMoving` has no jump | as pokeemerald | W:196 | fixed: pokebw2 followed; before, a swimmer could jump a ledge and land still swimming | rules `_test_rule_no_ledge_jump_while_swimming` |
| 21 | Entering water | scripted Surf from A (FCA `GetInteractedWaterScript`); walking in is an elevation mismatch | scripted Surf; FPG `DecideCommandNormalMoving` brakes on `tileFlags & 2` | PA `try_start_surf` | W:166 `BLOCKED` unless swimming; `check_step(HOP)` for the scripted hop | matches | col `_test_water` |
| 22 | Leaving water onto free land | FPA `CanStopSurfing` (land at default elevation, no object there) | FME `CheckSurfExitEvent`, `IsSurfExitPathClear` (no collision, not water, no actor) | PA `_can_stop_surfing` | W:199 `LEAVE_WATER` (only the water/land change in the way) | matches | col `_test_water`, rules `_test_rule_leave_water_blocked_by_actor` |
| 23 | Surfing speed | FPA `PlayerNotOnBikeMoving` (`PlayerWalkFast`) | FPG `FieldPlayerGrid_UpdateSurfMove` (`ACMD_WALK_4F`) | PA `_not_on_bike_moving` | PC:101 `swim_speed = FAST` | matches | rules `_test_rule_swim_speed` |
| 24 | Ice slides at fast speed in the moving direction | FPA `DoForcedMovement` (ice) | FPG `FieldPlayerGrid_ConstMoveUpdate_STRAIGHT` (`ACMD_WALK_4F`) | PA `_do_forced_movement` | PC:118 `_try_forced_movement` | matches | mot `_test_ice_and_force` |
| 25 | A stopped slide does not restart from the same tile until a normal step | none: turning on stopped ice slides in the new direction | FPG `GRID_FLAG_CONST_MOVE_END_SPOT`, cleared by `GRID_COMMAND_MOVE` | as pokeemerald | PC:140 `slide_stopped` | fixed: pokebw2 followed | rules `_test_rule_slide_end_spot` |
| 26 | A slide stops at any obstacle, ledges included | FPA `DoForcedMovement` jumps ledges | FPG `ConstMoveUpdate_STRAIGHT` stops on any hit | as pokeemerald | PC:139 | fixed: pokebw2 followed | rules `_test_rule_slide_stops_at_ledge` |
| 27 | Force tiles (conveyors, currents) | FPA `sForcedMovementFuncs` (currents, walk tiles) | none in grid movement | PA `_try_do_metatile_behavior_forced_movement` | PC:118 (`F_FORCE`), special results passed to handlers | matches pokeemerald (pokebw2 has no counterpart) | mot `_test_ice_and_force` |
| 28 | Forced movement only after the player has moved | FPA `PLAYER_AVATAR_FLAG_CONTROLLABLE` | no gate | same as pokeemerald | PC `controllable` | kept: only differs right after a spawn or warp onto ice | mot `_test_ice_and_force` |
| 29 | Directional walls (exit side of the current tile, entry side of the target), anchor tile only | EOM `IsMetatileDirectionallyImpassable` | FAT `TILE_EXIT_BLOCK_CHECKS`, `TILE_ENTER_BLOCK_CHECKS` (first tile) | OE `is_metatile_directionally_impassable` | W:171, B:117 `blocks_exit`, B:121 `blocks_enter` | matches | col `_test_directional_walls`, rules `_test_rule_wall_corner` |
| 30 | Bump: slow walk in place, 32 frames | FPA `PlayerNotOnBikeCollide` (walk in place slow) | FPG `FieldPlayerGrid_UpdateNormalBrake` (`ACMD_STAY_WALK_16F` at 30 Hz) | PA `_not_on_bike_moving` | W:278 `bump`, `IN_PLACE_SLOW` | matches | mot `_test_bump` |
| 31 | Bump sound hook | FPA `PlayCollisionSoundIfNotFacingWarp` | FPG `UpdateNormalBrake` (`SEQ_SE_WALL_HIT` unless `CheckWarpAtHitWall`) | PA `_play_collision_sound_if_not_facing_warp` | W `bumped(actor, dir, flags)`; the game plays or skips the sound | matches | mot `_test_bump` ("bumped signal") |
| 32 | Bump repeats while the direction is held | FPA `PlayerNotOnBikeMoving` | FPG `DecideCommandNormalBraking` | PA | PC:68 | matches | mot `_test_bump` |
| 33 | Another direction interrupts a bump and walks without a turn | FPA `TryInterruptObjectEventSpecialAnim` | FPG `FieldPlayerGrid_CheckAllowUpdate`, `DecideCommandNormalBraking` | PA `_try_interrupt_special_anim` | PC:94 `_try_interrupt_bump` | matches | mot `_test_bump`, rules `_test_rule_bump_new_direction_walks` |
| 34 | The same direction does not interrupt a bump when the way clears | interrupts (`CheckForPlayerAvatarStaticCollision == COLLISION_NONE`) | waits for the bump to end (`CheckAllowUpdate`) | as pokeemerald | PC:94 | fixed: pokebw2 followed | mot `_test_bump` ("same direction keeps bumping when the way clears") |
| 35 | Releasing the direction keeps the bump going | FPA `TryInterruptObjectEventSpecialAnim` (`DIR_NONE` returns TRUE) | acmd not finished | PA | PC:94 | matches | rules `_test_rule_bump_new_direction_walks` |
| 36 | Tap to turn: 8 frame turn in place, walking on frame 9 when held | FPA `CheckMovementInputNotOnBike`, `PlayerTurnInPlace` (walk in place fast) | FPG `DecideCommandNormalIdle`, `UpdateNormalTurn` (`ACMD_STAY_WALK_4F` at 30 Hz) | PA `_move_not_on_bike` | PC:77 | matches | mot `_test_turn_in_place` |
| 37 | A turn only starts from standing; after a turn any held direction moves | turns again (`runningState != MOVING`) | FPG `DecideCommandNormalTurning` moves | as pokeemerald | PC:77 (`running_state == NOT_MOVING`) | fixed: pokebw2 followed | rules `_test_rule_turn_only_from_idle` |
| 38 | No turn while walking or after a bump | FPA `CheckMovementInputNotOnBike` | FPG `DecideCommandNormalMoving` | PA | PC:77 | matches | mot `_test_direction_change_while_moving`, rules `_test_rule_bump_new_direction_walks` |
| 39 | Running turns without stopping (run held, running allowed, not surfing) | always turns | FPG `DecideCommandNormalIdle` (`MOVE_FLAG_CAN_RUN` and B); `DecideCommandSurfIdle` always turns | always turns | PC:156 `_runs_through_turn` | fixed (was missing): pokebw2 followed | rules `_test_rule_run_held_skips_turn` |
| 40 | Running speed when run is held | FPA `PlayerNotOnBikeMoving` (`PlayerRun`, `FLAG_SYS_B_DASH`) | FPG `UpdateNormalMove` (`ACMD_DASH` with `MOVE_FLAG_CAN_RUN`) | PA `_not_on_bike_moving` | PC:101, `can_run` | matches | mot `_test_running` |
| 41 | No-run tiles and maps | `IsRunningDisallowed` (`gMapHeader.allowRunning`, current tile's behavior) | none (running works indoors) | PA `is_running_disallowed` | PC:152 `_can_run_here` (`no_run` on the current tile, `can_run`) | kept: pokeemerald's rule as an opt-in tile; maps without `no_run` behave like pokebw2 | mot `_test_running`, rules `_test_rule_running_disabled` |
| 42 | One reaction when several conditions hold | EOM `GetCollisionAtCoords` order: range, impassable, elevation, object | FAT `ActorRouteCollCheckCore` returns all bits | OE | C:24 `primary`; `check_cell` ORs all flags like EOM `GetCollisionFlagsAtCoords` | matches | col `_test_walk_area`, rules `_test_rule_collision_priority` |
| 43 | Special results before plain collision | FPA `CheckForObjectEventCollision` (stop surfing, ledge, boulder, gates) | FPG `DecideCommandNormalMoving` (jump, move, brake) | PA `check_for_object_event_collision` | W:189 `resolve_move` (module resolvers, ledge, leave water), PC `register_special` | matches | col `_test_move_resolver`, mot `_test_special_handler` |
| 44 | Interaction target: the facing cell at the actor's elevation | FCA `GetInteractedObjectEventScript` (`GetObjectEventIdByPosition` with elevation) | FME `FindActorForInteraction` (`FieldPlayer_GetGPosInFront`, `FindActorByGPos`) | RM `process_player_field_input` | W:288 `interact` | matches | col `_test_remove_and_interact`, rules `_test_rule_interact_elevation` |
| 45 | Non-solid actors can be talked to | `GetObjectEventIdByPosition` ignores collision | `FindActorByGPos` ignores the collision flag | RM `get_object_at` | W:113 `actor_at` | matches | col `_test_non_solid_interact` |
| 46 | Counters: talk across them | FCA `GetInteractedObjectEventScript` (`MetatileBehavior_IsCounter`) | FME `FindActorForInteraction` (`MapTile_IsReceptionCounter`) | RM `process_player_field_input` | W:290, B `COUNTER` (blocks walking) | fixed (was missing) | rules `_test_rule_counter_interact` |
| 47 | No new step while a motion runs | held movement active | FPG `IsAllActorAcmdFinished` | PA | W:205 `check_step` (`BUSY`) | matches | col `_test_busy_and_force` |
| 48 | Surf edge tiles (leave water over a two-cell edge) | none | FME `CheckSurfExitEvent` (`MapTile_IsSurfEdge`) | none | none | missing: a module can add it with a move resolver and a special handler | none |
| 49 | Walls on two opposite sides of one tile | `MB_IMPASSABLE_SOUTH_AND_NORTH`, `MB_IMPASSABLE_EAST_AND_WEST` | none (single sides and corners only) | OE | none built in (`TBehavior.register` with `F_WALL_UP \| F_WALL_DOWN`) | missing: pokebw2's set is built in, the rest is one `register` call | none |
| 50 | Camera bounds block the player | EOM `GetCollisionAtCoords` (`trackedByCamera`, `CanCameraMoveInDirection`) | none | OE | none: the camera stops at the map edge, which is already out of bounds | n/a | none |
| 51 | Slower walk uphill | none | FPG `UpdateNormalMove` (`ACMD_WALK_UPHILL_*`) | none | none | n/a (3D heights) | none |
| 52 | Landing cell during the first half of a far jump | EOM `InitJump` shifts one cell, `UpdateJumpAnim` the second at halfway; the landing is neither reserved nor re-checked | `src/ov036/field_actor_acmd.c` `FieldAcmdTCB_JumpInit` steps one cell, `FieldAcmdTCB_JumpMove` steps the second when `progress` reaches one tile; no reservation or re-check | as pokeemerald | W `force_step` adds a landing reservation, W `_shift` drops it, W `jumper_landing_at`, W `_actor_collides` | kept on purpose (deviation): occupancy and timing stay as in both originals, but collision treats the landing as taken until the shift, because otherwise another actor can step onto it during the first half and share the cell after the shift, which breaks the one-actor-per-cell invariant of the network authority | rules `_test_rule_far_jump_reserves_landing` |

## Summary

- 52 rules: 35 match, 8 fixed (14, 20, 25, 26, 34, 37, 39, 46), 5 kept on purpose (2, 19, 28, 41,
  52), 2 missing and left to modules (48, 49), 2 not applicable (50, 51).
- pokeemerald and pokebw2 disagree in rules 4, 14, 20, 25, 26, 34, 37 and 39: Tessera follows pokebw2
  in all of them. Rule 2 also differs from pokebw2 (no height bit outside the map) because Tessera
  documents pokeemerald's elevation model; rules 19 and 52 differ from both for multiplayer.

## Changes that reach the network layer

`TWorld.check_step` (the authority's validation) now refuses ledge jumps for swimmers, stops
non-solid actors at solid ones, treats `counter` cells as blocked, and treats the landing cell of
a far jump in its first half as occupied (rule 52, also seen by `jumper_landing_at`; `occupants`
does not include it). Occupancy, `force_step` timing and the signals did not change. The player controller changes (turns, bumps, slides) only change which
steps a local player starts; they reach peers as ordinary `step_started` events.
