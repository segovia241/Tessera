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
	_test_rule_players_pass_through_flag()
	_test_rule_players_pass_through_head_on()
	_test_rule_players_pass_through_same_target()
	_test_rule_players_pass_through_previous_cell()
	_test_rule_players_pass_through_jump_landing()
	_test_rule_players_pass_through_footprint()
	_test_rule_npc_blocked_by_player_stack()
	_test_rule_stacked_occupancy_integrity()
	_test_rule_stacked_actor_at_and_interact()
	_test_rule_first_landing_reservation_decides()
	_test_rule_interact_skips_asker()


func _world(rows: PackedStringArray) -> TWorld:
	return TWorld.new(TCoreFixtures.grid_from_rows(rows))


func _player(world: TWorld, cell: Vector2i, facing: int) -> TPlayerController:
	var p: TActor = TActor.new(cell, facing)
	var pc: TPlayerController = TPlayerController.new()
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
	var world: TWorld = _world(["..H", ".#H"])
	var a: TActor = TActor.new(Vector2i(1, 0))
	world.add_actor(a)
	var b: TActor = TActor.new(Vector2i(2, 0))
	world.add_actor(b)
	b.elevation = 0
	check_eq(world.check_move(a, TDir.RIGHT), TCollision.HEIGHT | TCollision.ACTOR, "flags combine like ActorRouteCollCheckCore")


func _test_rule_footprint_out_of_bounds() -> void:
	var world: TWorld = _world(["....", "...."])
	var big: TActor = TActor.new(Vector2i(1, 1))
	big.size = Vector2i(2, 2)
	world.add_actor(big)
	check_eq(world.check_move(big, TDir.UP), TCollision.BLOCKED | TCollision.OUT_OF_BOUNDS, "any footprint tile outside the map blocks (CheckBlockedCollPathToPosition)")
	check_eq(world.check_move(big, TDir.RIGHT), TCollision.NONE, "footprint fits on the right")
	world.place_actor(big, Vector2i(2, 1))
	check_eq(world.check_move(big, TDir.RIGHT), TCollision.BLOCKED | TCollision.OUT_OF_BOUNDS, "right column outside the map blocks")


func _test_rule_walk_area_zero_locks_axis() -> void:
	var world: TWorld = _world(["...", "...", "..."])
	var a: TActor = TActor.new(Vector2i(1, 1))
	a.walk_area = Vector2i(0, -1)
	world.add_actor(a)
	check_eq(world.check_move(a, TDir.LEFT), TCollision.OUT_OF_RANGE, "range 0 forbids that axis (IsGPosOutsideActorWalkArea)")
	check_eq(world.check_move(a, TDir.UP), TCollision.NONE, "range -1 is unlimited (IsGPosOutsideActorWalkArea)")


func _test_rule_non_solid_mover_still_collides() -> void:
	var world: TWorld = _world(["...."])
	var ghost: TActor = TActor.new(Vector2i(0, 0))
	ghost.solid = false
	world.add_actor(ghost)
	var wall: TActor = TActor.new(Vector2i(1, 0))
	world.add_actor(wall)
	check_eq(world.check_move(ghost, TDir.RIGHT), TCollision.ACTOR, "non-solid mover is blocked by solid actors (CheckActorNewPosOtherActorCollision)")
	check_eq(world.check_move(wall, TDir.LEFT), TCollision.NONE, "solid mover passes the non-solid one")
	var ghost2: TActor = TActor.new(Vector2i(3, 0))
	ghost2.solid = false
	world.add_actor(ghost2)
	world.place_actor(wall, Vector2i(1, 0))
	world.place_actor(ghost, Vector2i(2, 0))
	check_eq(world.check_move(ghost2, TDir.LEFT), TCollision.NONE, "non-solid actors pass each other")


func _test_rule_npc_blocked_by_player() -> void:
	var world: TWorld = _world(["....."])
	var pc: TPlayerController = _player(world, Vector2i(2, 0), TDir.LEFT)
	var npc: TActor = TActor.new(Vector2i(0, 0), TDir.RIGHT)
	npc.controller = TNpcController.new(TNpcController.ROUTE, 0, PackedInt32Array([TDir.RIGHT, TDir.RIGHT, TDir.RIGHT]))
	world.add_actor(npc)
	pc.set_input(TDir.NONE, false)
	TCoreFixtures.run_ticks(world, 60)
	check_eq(npc.cell, Vector2i(1, 0), "npc stops in front of the player (DoesObjectCollideWithObjectAt)")
	check_eq(npc.facing, TDir.RIGHT, "npc waits facing its step")


func _test_rule_player_blocked_by_previous_cell() -> void:
	var world: TWorld = _world(["...", "..."])
	var pc: TPlayerController = _player(world, Vector2i(0, 1), TDir.UP)
	var npc: TActor = TActor.new(Vector2i(0, 0))
	world.add_actor(npc)
	var p: TActor = world.get_actors()[0]
	world.try_step(npc, TDir.RIGHT, TMotion.WALK)
	pc.set_input(TDir.UP, false)
	world.tick()
	check_eq(p.motion, TMotion.IN_PLACE_SLOW, "player bumps into the cell an npc is leaving (previousCoords / initGPos)")
	check_eq(p.cell, Vector2i(0, 1), "player did not move")


func _test_rule_wall_corner() -> void:
	var world: TWorld = _world(["...", ".L.", "..."])
	var a: TActor = TActor.new(Vector2i(1, 1))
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
	var world: TWorld = _world(["...", "vvv", ".#.", "..."])
	var pc: TPlayerController = _player(world, Vector2i(1, 0), TDir.DOWN)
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
	var world: TWorld = _world(["...", "vvv", "...", ".^.", "..."])
	var jumper: TActor = TActor.new(Vector2i(1, 0), TDir.DOWN)
	world.add_actor(jumper)
	var npc: TActor = TActor.new(Vector2i(0, 2), TDir.RIGHT)
	npc.controller = TNpcController.new(TNpcController.ROUTE, 0, PackedInt32Array([TDir.RIGHT]))
	world.add_actor(npc)
	var other: TActor = TActor.new(Vector2i(1, 4), TDir.UP)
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
	var world: TWorld = _world(["~v.."])
	var a: TActor = TActor.new(Vector2i(0, 0))
	a.swimming = true
	world.add_actor(a)
	check(TCollision.primary(world.resolve_move(a, TDir.RIGHT)) == TCollision.BLOCKED, "surfing never jumps ledges (DecideCommandSurfMoving has no jump)")
	check_eq(world.check_step(a, TDir.RIGHT, TMotion.JUMP_FAR), TCollision.BLOCKED | TCollision.HEIGHT, "authority refuses a ledge jump from water")


func _test_rule_leave_water_blocked_by_actor() -> void:
	var world: TWorld = _world(["~~.."])
	var a: TActor = TActor.new(Vector2i(1, 0))
	a.swimming = true
	world.add_actor(a)
	check_eq(world.resolve_move(a, TDir.RIGHT), TCollision.LEAVE_WATER, "free shore leaves water (CanStopSurfing)")
	var b: TActor = TActor.new(Vector2i(2, 0))
	world.add_actor(b)
	check_eq(world.resolve_move(a, TDir.RIGHT), TCollision.HEIGHT | TCollision.ACTOR, "someone on the shore blocks leaving water (IsSurfExitPathClear)")
	check_eq(world.check_step(a, TDir.RIGHT, TMotion.HOP), TCollision.HEIGHT | TCollision.ACTOR, "authority refuses the hop")


func _test_rule_swim_speed() -> void:
	var world: TWorld = _world(["~~~~~~~~~~~~~~~~"])
	var pc: TPlayerController = _player(world, Vector2i(0, 0), TDir.RIGHT)
	var p: TActor = world.get_actors()[0]
	p.swimming = true
	pc.set_input(TDir.RIGHT, true)
	world.tick()
	check_eq(p.motion, TMotion.FAST, "surfing moves at the fast speed, run ignored (PlayerWalkFast / ACMD_WALK_4F)")
	var before: Callable = TPlayerController.swim_run_allowed
	TPlayerController.swim_run_allowed = func() -> bool: return true
	for i: int in 20:
		world.tick()
	check_eq(p.motion, TMotion.FASTER, "with swim_run_allowed (FLAG_SURF_RUN) the run button surfs faster")
	TPlayerController.swim_run_allowed = before


func _test_rule_slide_stops_at_ledge() -> void:
	var world: TWorld = _world(["ii>.."])
	var pc: TPlayerController = _player(world, Vector2i(0, 0), TDir.RIGHT)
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
	var world: TWorld = _world(["iii#", "iii.", "...."])
	var pc: TPlayerController = _player(world, Vector2i(0, 0), TDir.RIGHT)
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
	var world: TWorld = _world([".....", ".....", "....."])
	var pc: TPlayerController = _player(world, Vector2i(2, 1), TDir.DOWN)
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
	var world: TWorld = _world([".....", "....."])
	var pc: TPlayerController = _player(world, Vector2i(2, 0), TDir.DOWN)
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
	var world: TWorld = _world(["..#", "..."])
	var pc: TPlayerController = _player(world, Vector2i(1, 0), TDir.RIGHT)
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
	var world: TWorld = _world(["....."])
	var pc: TPlayerController = _player(world, Vector2i(0, 0), TDir.RIGHT)
	var p: TActor = world.get_actors()[0]
	pc.can_run = false
	pc.set_input(TDir.RIGHT, true)
	world.tick()
	check_eq(p.motion, TMotion.WALK, "running off walks (IsRunningDisallowed / allowRunning)")


func _test_rule_counter_interact() -> void:
	var world: TWorld = _world([".c."])
	var a: TActor = TActor.new(Vector2i(0, 0), TDir.RIGHT)
	world.add_actor(a)
	var clerk: TActor = TActor.new(Vector2i(2, 0))
	world.add_actor(clerk)
	check_eq(world.check_move(a, TDir.RIGHT), TCollision.BLOCKED, "counter blocks walking")
	var cells: Array[Vector2i] = []
	world.interacted.connect(func(_actor: TActor, _target: TActor, cell: Vector2i) -> void: cells.append(cell))
	check_eq(world.interact(a), clerk, "interact reaches across a counter (MapTile_IsReceptionCounter / MetatileBehavior_IsCounter)")
	check_eq(cells, [Vector2i(2, 0)] as Array[Vector2i], "interacted reports the cell behind the counter")
	check_eq(TBehavior.id_of("counter"), TBehavior.COUNTER, "counter behavior name")


func _test_rule_interact_elevation() -> void:
	var world: TWorld = _world(["..H"])
	var a: TActor = TActor.new(Vector2i(1, 0), TDir.RIGHT)
	world.add_actor(a)
	var high: TActor = TActor.new(Vector2i(2, 0))
	world.add_actor(high)
	check_eq(world.interact(a), null, "interact ignores actors on another level (GetObjectEventIdByPosition)")
	high.elevation = 0
	check_eq(world.interact(a), high, "elevation 0 actors are reachable from any level")


func _pp(world: TWorld, cell: Vector2i, facing: int = TDir.DOWN) -> TActor:
	var a: TActor = TActor.new(cell, facing)
	a.is_player = true
	a.controller = TPlayerController.new()
	world.add_actor(a)
	return a


func _npc_at(world: TWorld, cell: Vector2i, solid: bool = true) -> TActor:
	var n: TActor = TActor.new(cell, TDir.DOWN)
	n.solid = solid
	world.add_actor(n)
	return n


func _test_rule_players_pass_through_flag() -> void:
	var world: TWorld = _world(["....."])
	check(world.players_pass_through, "players pass through each other by default")
	var a: TActor = _pp(world, Vector2i(0, 0))
	var b: TActor = _pp(world, Vector2i(1, 0))
	var n: TActor = _npc_at(world, Vector2i(2, 0))
	check_eq(world.check_move(a, TDir.RIGHT), TCollision.NONE, "on: a player walks onto another player (comm actors, flag 0x80)")
	check_eq(world.check_step(a, TDir.RIGHT, TMotion.WALK), TCollision.NONE, "on: the authority accepts it")
	check_eq(world.check_move(b, TDir.RIGHT), TCollision.ACTOR, "on: an NPC still blocks a player")
	check_eq(world.check_move(n, TDir.LEFT), TCollision.ACTOR, "on: a player still blocks an NPC")
	world.players_pass_through = false
	check_eq(world.check_move(a, TDir.RIGHT), TCollision.ACTOR, "off: players block each other")
	check_eq(world.check_move(b, TDir.RIGHT), TCollision.ACTOR, "off: an NPC blocks a player")
	check_eq(world.check_move(n, TDir.LEFT), TCollision.ACTOR, "off: a player blocks an NPC")
	check_eq(TWorld.PLAYERS_PASS_THROUGH_SETTING, "tessera/multiplayer/players_pass_through", "setting name")
	check(TWorld.project_players_pass_through(), "a missing project setting means on")


func _head_on(pass_through: bool) -> Array:
	var world: TWorld = _world(["......"])
	world.players_pass_through = pass_through
	var a: TActor = _pp(world, Vector2i(2, 0))
	var b: TActor = _pp(world, Vector2i(3, 0))
	world.face(a, TDir.RIGHT)
	world.face(b, TDir.LEFT)
	var bumps: Array[int] = []
	world.bumped.connect(func(_x: TActor, _d: int, _f: int) -> void: bumps.append(1))
	(a.controller as TPlayerController).set_input(TDir.RIGHT, false)
	(b.controller as TPlayerController).set_input(TDir.LEFT, false)
	TCoreFixtures.run_ticks(world, 16)
	(a.controller as TPlayerController).set_input(TDir.NONE, false)
	(b.controller as TPlayerController).set_input(TDir.NONE, false)
	TCoreFixtures.run_ticks(world, 40)
	return [a.cell, b.cell, bumps.size(), world.occupants(Vector2i(2, 0)).size(), world.occupants(Vector2i(3, 0)).size()]


func _test_rule_players_pass_through_head_on() -> void:
	var on: Array = _head_on(true)
	check_eq(on[0], Vector2i(3, 0), "on: head-on swap, a passes through b")
	check_eq(on[1], Vector2i(2, 0), "on: head-on swap, b passes through a")
	check_eq(on[2], 0, "on: nobody bumps in a head-on swap")
	check(on[3] == 1 and on[4] == 1, "on: each cell holds exactly one player after the swap")
	var off: Array = _head_on(false)
	check(off[0] == Vector2i(2, 0) and off[1] == Vector2i(3, 0), "off: head-on players stay put")
	check(off[2] >= 2, "off: both bump")


func _test_rule_players_pass_through_same_target() -> void:
	var world: TWorld = _world(["....."])
	var a: TActor = _pp(world, Vector2i(1, 0), TDir.RIGHT)
	var b: TActor = _pp(world, Vector2i(3, 0), TDir.LEFT)
	var target: Vector2i = Vector2i(2, 0)
	check_eq(world.try_step(a, TDir.RIGHT, TMotion.WALK), TCollision.NONE, "a steps onto the free cell")
	check_eq(world.try_step(b, TDir.LEFT, TMotion.WALK), TCollision.NONE, "b steps onto the same cell in the same tick")
	TCoreFixtures.run_ticks(world, 20)
	check(a.cell == target and b.cell == target, "both players end on the shared cell")
	var occ: Array = world.occupants(target)
	check(occ.size() == 2 and occ.has(a) and occ.has(b), "the shared cell lists both players")
	check_eq(world.occupants(Vector2i(1, 0)).size() + world.occupants(Vector2i(3, 0)).size(), 0, "both origins are free")
	world.players_pass_through = false
	world.place_actor(a, Vector2i(1, 0))
	world.place_actor(b, Vector2i(3, 0))
	check_eq(world.try_step(a, TDir.RIGHT, TMotion.WALK), TCollision.NONE, "off: a takes the cell")
	check_eq(world.try_step(b, TDir.LEFT, TMotion.WALK), TCollision.ACTOR, "off: b is refused the same cell")


func _test_rule_players_pass_through_previous_cell() -> void:
	var world: TWorld = _world(["....", "...."])
	var a: TActor = _pp(world, Vector2i(1, 1), TDir.RIGHT)
	var b: TActor = _pp(world, Vector2i(1, 0), TDir.DOWN)
	var n: TActor = _npc_at(world, Vector2i(0, 1))
	world.try_step(a, TDir.RIGHT, TMotion.WALK)
	TCoreFixtures.run_ticks(world, 4)
	check(a.is_moving() and a.occupies(Vector2i(1, 1)), "a still holds its previous cell mid-step")
	check_eq(world.check_move(b, TDir.DOWN), TCollision.NONE, "on: a player enters another player's previous cell")
	check_eq(world.check_move(n, TDir.RIGHT), TCollision.ACTOR, "on: an NPC cannot enter a player's previous cell")
	world.players_pass_through = false
	check_eq(world.check_move(b, TDir.DOWN), TCollision.ACTOR, "off: the previous cell blocks players")
	world.players_pass_through = true
	world.try_step(b, TDir.DOWN, TMotion.WALK)
	TCoreFixtures.run_ticks(world, 20)
	check_eq(b.cell, Vector2i(1, 1), "b walked through a's previous cell")
	check_eq(world.occupants(Vector2i(1, 1)), [b], "a's step end leaves b's occupancy intact")


func _test_rule_players_pass_through_jump_landing() -> void:
	var world: TWorld = _world(["...", "vvv", "...", "..."])
	var jumper: TActor = _pp(world, Vector2i(1, 0), TDir.DOWN)
	var b: TActor = _pp(world, Vector2i(0, 2), TDir.RIGHT)
	var n: TActor = _npc_at(world, Vector2i(2, 2))
	var under: TActor = _pp(world, Vector2i(1, 3), TDir.UP)
	check_eq(world.try_step(jumper, TDir.DOWN, TMotion.JUMP_FAR), TCollision.NONE, "a player jumps the ledge")
	check_eq(world.jumper_landing_at(Vector2i(1, 2)), jumper, "the landing is reserved")
	check_eq(world.check_move(b, TDir.RIGHT), TCollision.NONE, "on: a player may enter a landing a player reserved")
	check_eq(world.check_move(n, TDir.LEFT), TCollision.ACTOR, "on: an NPC may not")
	check_eq(world.check_move(under, TDir.UP), TCollision.NONE, "on: a player below the landing walks up onto it")
	world.players_pass_through = false
	check_eq(world.check_move(b, TDir.RIGHT), TCollision.ACTOR, "off: the reservation blocks players")
	world.players_pass_through = true
	world.try_step(b, TDir.RIGHT, TMotion.WALK)
	TCoreFixtures.run_ticks(world, 40)
	check(jumper.cell == Vector2i(1, 2) and b.cell == Vector2i(1, 2), "jumper and walker share the landing")
	check_eq(world.occupants(Vector2i(1, 2)).size(), 2, "both are listed on the landing")
	check_eq(world.check_move(n, TDir.LEFT), TCollision.ACTOR, "the NPC is still blocked by the stack")
	world.place_actor(jumper, Vector2i(1, 0))
	world.place_actor(b, Vector2i(0, 0))
	world.try_step(jumper, TDir.DOWN, TMotion.JUMP_FAR)
	var stacked: TActor = _pp(world, Vector2i(0, 3))
	world.place_actor(stacked, Vector2i(1, 2))
	check(world.occupants(Vector2i(1, 2)).has(stacked), "a player can stand on a reserved landing when placed")
	TCoreFixtures.run_ticks(world, 40)
	check_eq(world.resolve_move(under, TDir.UP), TCollision.NONE, "on: two players on the landing do not block a third")


func _test_rule_players_pass_through_footprint() -> void:
	var world: TWorld = _world(["....", "....", "...."])
	var big: TActor = _pp(world, Vector2i(0, 2))
	big.size = Vector2i(2, 2)
	world.place_actor(big, Vector2i(0, 2))
	var small: TActor = _pp(world, Vector2i(2, 1))
	check_eq(world.check_move(small, TDir.LEFT), TCollision.NONE, "on: a player walks into a big player's footprint")
	check_eq(world.check_move(big, TDir.RIGHT), TCollision.NONE, "on: a big player walks over a small one")
	var n: TActor = _npc_at(world, Vector2i(2, 0))
	check_eq(world.check_move(n, TDir.LEFT), TCollision.NONE, "the NPC's target is outside the footprint")
	check_eq(world.check_move(n, TDir.DOWN), TCollision.ACTOR, "an NPC cannot enter a player's cell")
	world.place_actor(n, Vector2i(3, 2))
	check_eq(world.check_move(n, TDir.LEFT), TCollision.NONE, "free cell")
	world.place_actor(n, Vector2i(2, 2))
	check_eq(world.check_move(n, TDir.LEFT), TCollision.ACTOR, "an NPC cannot enter a big player's footprint")
	check_eq(world.check_move(big, TDir.RIGHT), TCollision.ACTOR, "a big player is blocked by an NPC under its new footprint")
	world.players_pass_through = false
	check_eq(world.check_move(small, TDir.LEFT), TCollision.ACTOR, "off: footprints block players")


func _test_rule_npc_blocked_by_player_stack() -> void:
	var world: TWorld = _world(["....."])
	var a: TActor = _pp(world, Vector2i(2, 0))
	var b: TActor = _pp(world, Vector2i(3, 0))
	var n: TActor = TActor.new(Vector2i(0, 0), TDir.RIGHT)
	n.controller = TNpcController.new(TNpcController.ROUTE, 0, PackedInt32Array([TDir.RIGHT]))
	world.add_actor(n)
	world.try_step(b, TDir.LEFT, TMotion.WALK)
	TCoreFixtures.run_ticks(world, 120)
	check(a.cell == Vector2i(2, 0) and b.cell == Vector2i(2, 0), "two players stand on one cell")
	check_eq(n.cell, Vector2i(1, 0), "the NPC walks up to the stack and stops")
	check_eq(world.check_move(n, TDir.RIGHT), TCollision.ACTOR, "a stack of two players blocks an NPC")
	world.try_step(b, TDir.RIGHT, TMotion.WALK)
	check_eq(world.check_move(n, TDir.RIGHT), TCollision.ACTOR, "still blocked while one of them steps off")
	TCoreFixtures.run_ticks(world, 20)
	check_eq(world.check_move(n, TDir.RIGHT), TCollision.ACTOR, "still blocked by the one left")
	check_eq(n.cell, Vector2i(1, 0), "the NPC never entered")
	check_eq(world.check_move(a, TDir.LEFT), TCollision.ACTOR, "an NPC blocks a player")


func _stack(world: TWorld, cell: Vector2i) -> Array[TActor]:
	var a: TActor = _pp(world, cell)
	var b: TActor = _pp(world, cell + Vector2i(1, 0))
	world.place_actor(b, cell)
	return [a, b]


func _test_rule_stacked_occupancy_integrity() -> void:
	var world: TWorld = _world(["....", "...."])
	var c: Vector2i = Vector2i(1, 1)
	var n: TActor = _npc_at(world, Vector2i(0, 0))
	var s: Array[TActor] = _stack(world, c)
	var a: TActor = s[0]
	var b: TActor = s[1]
	check_eq(world.occupants(c).size(), 2, "stack: both listed")
	world.try_step(b, TDir.RIGHT, TMotion.WALK)
	check(world.occupants(c).has(a) and world.occupants(c).has(b), "mid-step: the cell lists both")
	TCoreFixtures.run_ticks(world, 20)
	check_eq(world.occupants(c), [a], "b stepping off leaves a on the cell")
	world.place_actor(b, c)
	world.remove_actor(b.id)
	check_eq(world.occupants(c), [a], "removing b leaves a")
	b = _pp(world, Vector2i(3, 1))
	world.place_actor(b, c)
	world.place_actor(b, Vector2i(3, 0))
	check_eq(world.occupants(c), [a], "placing b elsewhere (rollback) leaves a")
	world.place_actor(b, c)
	world.try_step(b, TDir.UP, TMotion.WALK)
	TCoreFixtures.run_ticks(world, 3)
	world.place_actor(b, Vector2i(3, 0))
	check_eq(world.occupants(c), [a], "rolling b back mid-step leaves a")
	check_eq(world.occupants(Vector2i(1, 0)).size(), 0, "and frees b's destination")
	world.place_actor(b, c)
	world.try_step(b, TDir.UP, TMotion.WALK)
	world.cancel_motion(b)
	check_eq(world.occupants(c), [a], "completing b's step early leaves a")
	world.place_actor(b, c)
	world.try_step(a, TDir.LEFT, TMotion.WALK)
	TCoreFixtures.run_ticks(world, 2)
	world.remove_actor(a.id)
	check_eq(world.occupants(c), [b], "removing a mid-step leaves b")
	check_eq(world.occupants(Vector2i(0, 1)).size(), 0, "removing a mid-step frees its destination")
	world.try_step(n, TDir.DOWN, TMotion.WALK)
	TCoreFixtures.run_ticks(world, 20)
	check_eq(world.check_move(n, TDir.RIGHT), TCollision.ACTOR, "the NPC still sees b on the cell")
	world.remove_actor(b.id)
	check_eq(world.occupants(c).size(), 0, "the cell is empty once both are gone")
	check_eq(world.check_move(n, TDir.RIGHT), TCollision.NONE, "and the NPC may enter")


func _test_rule_stacked_actor_at_and_interact() -> void:
	var world: TWorld = _world(["....", "...."])
	var c: Vector2i = Vector2i(2, 0)
	var s: Array[TActor] = _stack(world, c)
	var found: TActor = world.actor_at(c)
	check(found == s[0] or found == s[1], "actor_at finds a player on a stacked cell")
	var ghost: TActor = _npc_at(world, Vector2i(3, 1), false)
	world.place_actor(ghost, c)
	check_eq(world.actor_at(c), ghost, "actor_at prefers a non-player (FldCommActSys_FindActor comes after actors)")
	world.remove_actor(ghost.id)
	var me: TActor = _pp(world, Vector2i(1, 0), TDir.RIGHT)
	var target: TActor = world.interact(me)
	check(target == s[0] or target == s[1], "interact talks to a player standing on the faced cell")
	world.place_actor(me, c, TDir.LEFT)
	var left: TActor = _npc_at(world, Vector2i(1, 0))
	check_eq(world.interact(me), left, "a stacked player talks to the NPC it faces")
	world.remove_actor(left.id)
	check_eq(world.interact(me), null, "nobody in front")
	check_eq(world.actor_at(c, -1, me) != me, true, "actor_at can skip the asking actor")


func _test_rule_first_landing_reservation_decides() -> void:
	var world: TWorld = _world(["....", "..v.", "....", "...."])
	world.players_pass_through = false
	var ghost: TActor = _npc_at(world, Vector2i(2, 0), false)
	ghost.facing = TDir.DOWN
	check_eq(world.try_step(ghost, TDir.DOWN, TMotion.JUMP_FAR), TCollision.NONE, "a non-solid actor jumps the ledge")
	var solid: TActor = _npc_at(world, Vector2i(0, 0))
	world.place_actor(solid, Vector2i(2, 0), TDir.DOWN)
	check_eq(world.try_step(solid, TDir.DOWN, TMotion.JUMP_FAR), TCollision.NONE, "the non-solid reservation lets a solid jumper target the same landing")
	var walker: TActor = _npc_at(world, Vector2i(1, 2))
	check_eq(world.jumper_landing_at(Vector2i(2, 2)), ghost, "the first reservation is the non-solid one")
	check_eq(world.check_move(walker, TDir.RIGHT), TCollision.NONE, "the first matching reservation decides, as before pass-through")


func _test_rule_interact_skips_asker() -> void:
	var world: TWorld = _world(["....", "....", "...."])
	var big: TActor = TActor.new(Vector2i(1, 2), TDir.UP)
	big.size = Vector2i(2, 2)
	big.is_player = true
	world.add_actor(big)
	check(world.occupants(Vector2i(1, 1)).has(big), "a 2x2 player covers the cell it faces")
	check_eq(world.actor_at(Vector2i(1, 1), -1, big), null, "actor_at skips the asker when it is alone")
	check_eq(world.interact(big), null, "a player never talks to itself")
	var other: TActor = _pp(world, Vector2i(3, 0))
	world.place_actor(other, Vector2i(1, 1))
	check_eq(world.occupants(Vector2i(1, 1))[0], big, "the asker is listed first on the faced cell")
	check_eq(world.actor_at(Vector2i(1, 1), -1, big), other, "actor_at returns the other player")
	check_eq(world.interact(big), other, "interact talks to the other player")
