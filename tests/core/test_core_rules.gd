extends TTest


func run() -> void:
	_test_rule_collision_priority()
	_test_rule_footprint_out_of_bounds()
	_test_rule_walk_area_zero_locks_axis()
	_test_rule_non_solid_mover_still_collides()
	_test_rule_npc_blocked_by_player()
	_test_rule_player_blocked_by_previous_cell()
	_test_rule_wall_corner()
	_test_rule_ledge_into_wall()
	_test_rule_far_jump_reserves_landing()
	_test_rule_no_ledge_jump_while_swimming()
	_test_rule_leave_water_blocked_by_actor()
	_test_rule_swim_speed()
	_test_rule_slide_stops_at_ledge()
	_test_rule_slide_end_spot()
	_test_rule_turn_only_from_idle()
	_test_rule_run_held_skips_turn()
	_test_rule_bump_new_direction_walks()
	_test_rule_running_disabled()
	_test_rule_counter_interact()
	_test_rule_interact_elevation()


func _world(rows: PackedStringArray) -> TWorld:
	return TWorld.new(TCoreFixtures.grid_from_rows(rows))


func _player(world: TWorld, cell: Vector2i, facing: int) -> TPlayerController:
	var p := TActor.new(cell, facing)
	var pc := TPlayerController.new()
	p.controller = pc
	world.add_actor(p)
	return pc


func _test_rule_collision_priority() -> void:
	var all: int = TCollision.OUT_OF_RANGE | TCollision.BLOCKED | TCollision.HEIGHT | TCollision.ACTOR | TCollision.OUT_OF_BOUNDS
	check_eq(TCollision.primary(all | TCollision.BUSY), TCollision.BUSY, "priority: busy first")
	check_eq(TCollision.primary(all), TCollision.OUT_OF_RANGE, "priority: range before map (GetCollisionAtCoords)")
	check_eq(TCollision.primary(TCollision.BLOCKED | TCollision.OUT_OF_BOUNDS | TCollision.HEIGHT), TCollision.OUT_OF_BOUNDS, "priority: out of bounds before blocked")
	check_eq(TCollision.primary(TCollision.BLOCKED | TCollision.HEIGHT | TCollision.ACTOR), TCollision.BLOCKED, "priority: impassable before elevation (GetCollisionAtCoords)")
	check_eq(TCollision.primary(TCollision.HEIGHT | TCollision.ACTOR), TCollision.HEIGHT, "priority: elevation before object (GetCollisionAtCoords)")
	var world := _world(["..H", ".#H"])
	var a := TActor.new(Vector2i(1, 0))
	world.add_actor(a)
	var b := TActor.new(Vector2i(2, 0))
	world.add_actor(b)
	b.elevation = 0
	check_eq(world.check_move(a, TDir.RIGHT), TCollision.HEIGHT | TCollision.ACTOR, "flags combine like ActorRouteCollCheckCore")


func _test_rule_footprint_out_of_bounds() -> void:
	var world := _world(["....", "...."])
	var big := TActor.new(Vector2i(1, 1))
	big.size = Vector2i(2, 2)
	world.add_actor(big)
	check_eq(world.check_move(big, TDir.UP), TCollision.BLOCKED | TCollision.OUT_OF_BOUNDS, "any footprint tile outside the map blocks (CheckBlockedCollPathToPosition)")
	check_eq(world.check_move(big, TDir.RIGHT), TCollision.NONE, "footprint fits on the right")
	world.place_actor(big, Vector2i(2, 1))
	check_eq(world.check_move(big, TDir.RIGHT), TCollision.BLOCKED | TCollision.OUT_OF_BOUNDS, "right column outside the map blocks")


func _test_rule_walk_area_zero_locks_axis() -> void:
	var world := _world(["...", "...", "..."])
	var a := TActor.new(Vector2i(1, 1))
	a.walk_area = Vector2i(0, -1)
	world.add_actor(a)
	check_eq(world.check_move(a, TDir.LEFT), TCollision.OUT_OF_RANGE, "range 0 forbids that axis (IsGPosOutsideActorWalkArea)")
	check_eq(world.check_move(a, TDir.UP), TCollision.NONE, "range -1 is unlimited (IsGPosOutsideActorWalkArea)")


func _test_rule_non_solid_mover_still_collides() -> void:
	var world := _world(["...."])
	var ghost := TActor.new(Vector2i(0, 0))
	ghost.solid = false
	world.add_actor(ghost)
	var wall := TActor.new(Vector2i(1, 0))
	world.add_actor(wall)
	check_eq(world.check_move(ghost, TDir.RIGHT), TCollision.ACTOR, "non-solid mover is blocked by solid actors (CheckActorNewPosOtherActorCollision)")
	check_eq(world.check_move(wall, TDir.LEFT), TCollision.NONE, "solid mover passes the non-solid one")
	var ghost2 := TActor.new(Vector2i(3, 0))
	ghost2.solid = false
	world.add_actor(ghost2)
	world.place_actor(wall, Vector2i(1, 0))
	world.place_actor(ghost, Vector2i(2, 0))
	check_eq(world.check_move(ghost2, TDir.LEFT), TCollision.NONE, "non-solid actors pass each other")


func _test_rule_npc_blocked_by_player() -> void:
	var world := _world(["....."])
	var pc := _player(world, Vector2i(2, 0), TDir.LEFT)
	var npc := TActor.new(Vector2i(0, 0), TDir.RIGHT)
	npc.controller = TNpcController.new(TNpcController.ROUTE, 0, PackedInt32Array([TDir.RIGHT, TDir.RIGHT, TDir.RIGHT]))
	world.add_actor(npc)
	pc.set_input(TDir.NONE, false)
	TCoreFixtures.run_ticks(world, 60)
	check_eq(npc.cell, Vector2i(1, 0), "npc stops in front of the player (DoesObjectCollideWithObjectAt)")
	check_eq(npc.facing, TDir.RIGHT, "npc waits facing its step")


func _test_rule_player_blocked_by_previous_cell() -> void:
	var world := _world(["...", "..."])
	var pc := _player(world, Vector2i(0, 1), TDir.UP)
	var npc := TActor.new(Vector2i(0, 0))
	world.add_actor(npc)
	var p: TActor = world.get_actors()[0]
	world.try_step(npc, TDir.RIGHT, TMotion.WALK)
	pc.set_input(TDir.UP, false)
	world.tick()
	check_eq(p.motion, TMotion.IN_PLACE_SLOW, "player bumps into the cell an npc is leaving (previousCoords / initGPos)")
	check_eq(p.cell, Vector2i(0, 1), "player did not move")


func _test_rule_wall_corner() -> void:
	var world := _world(["...", ".L.", "..."])
	var a := TActor.new(Vector2i(1, 1))
	world.add_actor(a)
	check_eq(world.check_move(a, TDir.DOWN), TCollision.BLOCKED, "corner blocks exit down (TileExitBlockCheck_Down)")
	check_eq(world.check_move(a, TDir.LEFT), TCollision.BLOCKED, "corner blocks exit left (TileExitBlockCheck_Left)")
	check_eq(world.check_move(a, TDir.UP), TCollision.NONE, "corner lets exit up")
	check_eq(world.check_move(a, TDir.RIGHT), TCollision.NONE, "corner lets exit right")
	world.place_actor(a, Vector2i(1, 2))
	check_eq(world.check_move(a, TDir.UP), TCollision.BLOCKED, "corner blocks entering from below (TILE_ENTER_BLOCK_CHECKS)")
	world.place_actor(a, Vector2i(0, 1))
	check_eq(world.check_move(a, TDir.RIGHT), TCollision.BLOCKED, "corner blocks entering from the left")
	world.place_actor(a, Vector2i(2, 1))
	check_eq(world.check_move(a, TDir.LEFT), TCollision.NONE, "corner lets entering from the right")


func _test_rule_ledge_into_wall() -> void:
	var world := _world(["...", "vvv", ".#.", "..."])
	var pc := _player(world, Vector2i(1, 0), TDir.DOWN)
	var p: TActor = world.get_actors()[0]
	check_eq(world.resolve_move(p, TDir.DOWN), TCollision.BLOCKED, "ledge with a wall on the landing does not jump (Tessera landing check, not in GetLedgeJumpDirection)")
	pc.set_input(TDir.DOWN, false)
	world.tick()
	check_eq(p.motion, TMotion.IN_PLACE_SLOW, "player bumps instead of jumping into a wall")
	check_eq(world.check_step(p, TDir.DOWN, TMotion.JUMP_FAR), TCollision.BUSY, "busy while bumping")
	world.place_actor(p, Vector2i(0, 0))
	check_eq(world.check_step(p, TDir.DOWN, TMotion.JUMP_FAR), TCollision.NONE, "authority accepts a free ledge jump")
	world.place_actor(p, Vector2i(1, 0))
	check_eq(world.check_step(p, TDir.DOWN, TMotion.JUMP_FAR), TCollision.BLOCKED, "authority refuses the jump into a wall")


func _test_rule_far_jump_reserves_landing() -> void:
	var world := _world(["...", "vvv", "...", ".^.", "..."])
	var jumper := TActor.new(Vector2i(1, 0), TDir.DOWN)
	world.add_actor(jumper)
	var npc := TActor.new(Vector2i(0, 2), TDir.RIGHT)
	npc.controller = TNpcController.new(TNpcController.ROUTE, 0, PackedInt32Array([TDir.RIGHT]))
	world.add_actor(npc)
	var other := TActor.new(Vector2i(1, 4), TDir.UP)
	world.add_actor(other)
	check_eq(world.try_step(jumper, TDir.DOWN, TMotion.JUMP_FAR), TCollision.NONE, "far jump starts")
	check_eq(jumper.cell, Vector2i(1, 1), "first half occupies the ledge cell only (InitJump / FieldAcmdTCB_JumpInit)")
	check(not world.occupants(Vector2i(1, 2)).has(jumper), "occupancy keeps the original timing")
	check_eq(world.jumper_landing_at(Vector2i(1, 2)), jumper, "landing cell reserved during the first half")
	check_eq(world.check_move(npc, TDir.RIGHT), TCollision.ACTOR, "nobody can take the landing cell during the first half (Tessera deviation)")
	check_eq(world.resolve_move(other, TDir.UP), TCollision.ACTOR, "a second jumper cannot target the same landing")
	check_eq(world.check_step(other, TDir.UP, TMotion.JUMP_FAR), TCollision.ACTOR, "authority refuses the second jump")
	var shared: bool = false
	for i: int in 40:
		world.tick()
		if npc.occupies(jumper.cell) or jumper.occupies(npc.cell):
			shared = true
		if i == 10:
			check_eq(world.check_move(npc, TDir.RIGHT), TCollision.ACTOR, "still reserved before halfway")
	check(not shared, "jumper and npc never share a cell")
	check_eq(jumper.cell, Vector2i(1, 2), "jumper landed")
	check_eq(npc.cell, Vector2i(0, 2), "npc waited")
	check_eq(world.jumper_landing_at(Vector2i(1, 2)), null, "reservation ends at halfway")
	world.place_actor(jumper, Vector2i(2, 0))
	world.try_step(jumper, TDir.DOWN, TMotion.JUMP_FAR)
	check_eq(world.check_cell(npc, Vector2i(2, 2), TDir.RIGHT), TCollision.ACTOR, "reserved again on a new jump")
	world.place_actor(jumper, Vector2i(2, 0))
	check_eq(world.check_cell(npc, Vector2i(2, 2), TDir.RIGHT), TCollision.NONE, "placing the jumper drops the reservation")
	world.try_step(jumper, TDir.DOWN, TMotion.JUMP_FAR)
	world.remove_actor(jumper.id)
	check_eq(world.check_cell(npc, Vector2i(2, 2), TDir.RIGHT), TCollision.NONE, "removing the jumper drops the reservation")


func _test_rule_no_ledge_jump_while_swimming() -> void:
	var world := _world(["~v.."])
	var a := TActor.new(Vector2i(0, 0))
	a.swimming = true
	world.add_actor(a)
	check(TCollision.primary(world.resolve_move(a, TDir.RIGHT)) == TCollision.BLOCKED, "surfing never jumps ledges (DecideCommandSurfMoving has no jump)")
	check_eq(world.check_step(a, TDir.RIGHT, TMotion.JUMP_FAR), TCollision.BLOCKED | TCollision.HEIGHT, "authority refuses a ledge jump from water")


func _test_rule_leave_water_blocked_by_actor() -> void:
	var world := _world(["~~.."])
	var a := TActor.new(Vector2i(1, 0))
	a.swimming = true
	world.add_actor(a)
	check_eq(world.resolve_move(a, TDir.RIGHT), TCollision.LEAVE_WATER, "free shore leaves water (CanStopSurfing)")
	var b := TActor.new(Vector2i(2, 0))
	world.add_actor(b)
	check_eq(world.resolve_move(a, TDir.RIGHT), TCollision.HEIGHT | TCollision.ACTOR, "someone on the shore blocks leaving water (IsSurfExitPathClear)")
	check_eq(world.check_step(a, TDir.RIGHT, TMotion.HOP), TCollision.HEIGHT | TCollision.ACTOR, "authority refuses the hop")


func _test_rule_swim_speed() -> void:
	var world := _world(["~~~~"])
	var pc := _player(world, Vector2i(0, 0), TDir.RIGHT)
	var p: TActor = world.get_actors()[0]
	p.swimming = true
	pc.set_input(TDir.RIGHT, true)
	world.tick()
	check_eq(p.motion, TMotion.FAST, "surfing moves at the fast speed, run ignored (PlayerWalkFast / ACMD_WALK_4F)")


func _test_rule_slide_stops_at_ledge() -> void:
	var world := _world(["ii>.."])
	var pc := _player(world, Vector2i(0, 0), TDir.RIGHT)
	var p: TActor = world.get_actors()[0]
	pc.controllable = false
	pc.set_input(TDir.NONE, false)
	world.tick()
	check_eq(p.motion, TMotion.FAST, "slide starts")
	TCoreFixtures.run_until_idle(world, p)
	world.tick()
	check_eq(p.cell, Vector2i(1, 0), "slide stops before the ledge (ConstMoveUpdate_STRAIGHT)")
	check(not p.is_moving(), "no ledge jump at the end of a slide")
	check(pc.slide_stopped, "slide end spot set (GRID_FLAG_CONST_MOVE_END_SPOT)")


func _test_rule_slide_end_spot() -> void:
	var world := _world(["iii#", "iii.", "...."])
	var pc := _player(world, Vector2i(0, 0), TDir.RIGHT)
	var p: TActor = world.get_actors()[0]
	pc.controllable = false
	pc.set_input(TDir.NONE, false)
	TCoreFixtures.run_ticks(world, 40)
	check_eq(p.cell, Vector2i(2, 0), "slid to the wall")
	check(pc.slide_stopped, "end spot after the slide")
	pc.set_input(TDir.DOWN, false)
	world.tick()
	check_eq(p.motion, TMotion.IN_PLACE_FAST, "turning on the end spot (DecideCommandNormalIdle)")
	pc.set_input(TDir.NONE, false)
	TCoreFixtures.run_ticks(world, 20)
	check_eq(p.cell, Vector2i(2, 0), "turning does not restart the slide (CONST_MOVE_END_SPOT)")
	pc.set_input(TDir.DOWN, false)
	world.tick()
	check_eq(p.motion, TMotion.WALK, "a walk leaves the end spot")
	check(not pc.slide_stopped, "walk clears the end spot")
	pc.set_input(TDir.NONE, false)
	TCoreFixtures.run_until_idle(world, p)
	world.tick()
	check_eq(p.motion, TMotion.FAST, "next ice tile slides again")


func _test_rule_turn_only_from_idle() -> void:
	var world := _world([".....", ".....", "....."])
	var pc := _player(world, Vector2i(2, 1), TDir.DOWN)
	var p: TActor = world.get_actors()[0]
	pc.set_input(TDir.RIGHT, false)
	world.tick()
	check_eq(p.motion, TMotion.IN_PLACE_FAST, "idle and new direction turns (CheckMovementInputNotOnBike)")
	pc.set_input(TDir.UP, false)
	TCoreFixtures.run_ticks(world, 7)
	check(not p.is_moving(), "turn lasts 8 frames")
	world.tick()
	check_eq(p.motion, TMotion.WALK, "after a turn another held direction walks (DecideCommandNormalTurning)")
	check_eq(p.cell, Vector2i(2, 0), "walked up without a second turn")


func _test_rule_run_held_skips_turn() -> void:
	var world := _world([".....", "....."])
	var pc := _player(world, Vector2i(2, 0), TDir.DOWN)
	var p: TActor = world.get_actors()[0]
	pc.set_input(TDir.RIGHT, true)
	world.tick()
	check_eq(p.motion, TMotion.RUN, "running turns without stopping (DecideCommandNormalIdle)")
	pc.set_input(TDir.NONE, false)
	TCoreFixtures.run_until_idle(world, p)
	world.tick()
	pc.can_run = false
	pc.set_input(TDir.LEFT, true)
	world.tick()
	check_eq(p.motion, TMotion.IN_PLACE_FAST, "without running allowed B does not skip the turn")
	pc.set_input(TDir.NONE, false)
	TCoreFixtures.run_until_idle(world, p)
	world.tick()
	pc.can_run = true
	p.swimming = true
	pc.set_input(TDir.DOWN, true)
	world.tick()
	check_eq(p.motion, TMotion.IN_PLACE_FAST, "surfing always turns first (DecideCommandSurfIdle)")


func _test_rule_bump_new_direction_walks() -> void:
	var world := _world(["..#", "..."])
	var pc := _player(world, Vector2i(1, 0), TDir.RIGHT)
	var p: TActor = world.get_actors()[0]
	pc.set_input(TDir.RIGHT, false)
	world.tick()
	check_eq(p.motion, TMotion.IN_PLACE_SLOW, "bump")
	pc.set_input(TDir.NONE, false)
	world.tick()
	check_eq(p.motion, TMotion.IN_PLACE_SLOW, "releasing keeps the bump (TryInterruptObjectEventSpecialAnim)")
	pc.set_input(TDir.LEFT, false)
	world.tick()
	check_eq(p.motion, TMotion.WALK, "new direction during a bump walks without turning (DecideCommandNormalBraking)")


func _test_rule_running_disabled() -> void:
	var world := _world(["....."])
	var pc := _player(world, Vector2i(0, 0), TDir.RIGHT)
	var p: TActor = world.get_actors()[0]
	pc.can_run = false
	pc.set_input(TDir.RIGHT, true)
	world.tick()
	check_eq(p.motion, TMotion.WALK, "running off walks (IsRunningDisallowed / allowRunning)")


func _test_rule_counter_interact() -> void:
	var world := _world([".c."])
	var a := TActor.new(Vector2i(0, 0), TDir.RIGHT)
	world.add_actor(a)
	var clerk := TActor.new(Vector2i(2, 0))
	world.add_actor(clerk)
	check_eq(world.check_move(a, TDir.RIGHT), TCollision.BLOCKED, "counter blocks walking")
	var cells: Array[Vector2i] = []
	world.interacted.connect(func(_actor: TActor, _target: TActor, cell: Vector2i) -> void: cells.append(cell))
	check_eq(world.interact(a), clerk, "interact reaches across a counter (MapTile_IsReceptionCounter / MetatileBehavior_IsCounter)")
	check_eq(cells, [Vector2i(2, 0)] as Array[Vector2i], "interacted reports the cell behind the counter")
	check_eq(TBehavior.id_of("counter"), TBehavior.COUNTER, "counter behavior name")


func _test_rule_interact_elevation() -> void:
	var world := _world(["..H"])
	var a := TActor.new(Vector2i(1, 0), TDir.RIGHT)
	world.add_actor(a)
	var high := TActor.new(Vector2i(2, 0))
	world.add_actor(high)
	check_eq(world.interact(a), null, "interact ignores actors on another level (GetObjectEventIdByPosition)")
	high.elevation = 0
	check_eq(world.interact(a), high, "elevation 0 actors are reachable from any level")
