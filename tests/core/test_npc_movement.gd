extends TTest

const WAITS: PackedInt32Array = [16, 32, 48, 64]


func run() -> void:
	_test_random_matches_bw2()
	_test_direction_sets()
	_test_move_code_table()
	_test_look_around_timing()
	_test_wander_timing()
	_test_wander_blocked()
	_test_wander_walk_area()
	_test_wander_bump()
	_test_fixed_dir()
	_test_spin()
	_test_swing()
	_test_back_and_forth_continuous()
	_test_back_and_forth_blocked()
	_test_patrol_route()
	_test_patrol_loop()
	_test_patrol_blocked()
	_test_decisions_at_field_rate()
	_test_actor_node_mapping()


func _open(width: int, height: int) -> TWorld:
	var rows: PackedStringArray = []
	for y: int in height:
		rows.append(".".repeat(width))
	return TWorld.new(TCoreFixtures.grid_from_rows(rows))


func _npc(world: TWorld, cell: Vector2i, facing: int, controller: TNpcController, area: Vector2i = Vector2i(-1, -1)) -> TActor:
	var a: TActor = TActor.new(cell, facing)
	a.walk_area = area
	a.controller = controller
	world.add_actor(a)
	return a


func _disconnect_all(world: TWorld) -> void:
	for sig: Dictionary in world.get_signal_list():
		for c: Dictionary in world.get_signal_connection_list(sig.name):
			world.disconnect(sig.name, c.callable)


func _facing_mismatches(world: TWorld, actor: TActor, events: Array, initial: int) -> int:
	var last_tick: int = events[events.size() - 1][0]
	var expected: int = initial
	var next: int = 0
	var bad: int = 0
	for t: int in range(1, last_tick + 1):
		world.tick()
		while next < events.size() and events[next][0] <= t:
			expected = events[next][1]
			next += 1
		if actor.facing != expected:
			bad += 1
	return bad


func _test_random_matches_bw2() -> void:
	var c: TNpcController = TNpcController.new(TNpcController.FACE, 0)
	check_eq([c.random(), c.random(), c.random()], [0, 1904791564, 183838931], "raw values follow NitroSDK MATH_Rand32 (GFL_RandomLC(0))")
	c.seed_random(0)
	var below: Array[int] = []
	for i: int in 8:
		below.append(c.random(4))
	check_eq(below, [0, 1, 0, 0, 3, 0, 3, 0] as Array[int], "random(4) is (x >> 32) * 4 >> 32 like MATH_Rand32(ctx, 4)")
	c.seed_random(12345)
	below.clear()
	for i: int in 6:
		below.append(c.random(4))
	check_eq(below, [1, 0, 1, 0, 2, 1] as Array[int], "seeded stream")
	c.seed_random(-1)
	check_eq([c.random(), c.random()], [2728883354, 4284242996], "full 64-bit state, no overflow")
	var a: TNpcController = TNpcController.new(TNpcController.FACE, 77)
	var b: TNpcController = TNpcController.new(TNpcController.FACE, 77)
	var same: bool = true
	for i: int in 50:
		if a.random(7) != b.random(7):
			same = false
	check(same, "equal seeds give equal streams")


func _test_direction_sets() -> void:
	var u: int = TDir.UP
	var d: int = TDir.DOWN
	var l: int = TDir.LEFT
	var r: int = TDir.RIGHT
	check_eq(TNpcController.set_directions(0), PackedInt32Array([u, d, l, r]), "sDirSet0")
	check_eq(TNpcController.set_directions(6), PackedInt32Array([u, d, r]), "sDirSet6")
	check_eq(TNpcController.set_directions(8), PackedInt32Array([d, l, r]), "sDirSet8")
	check_eq(TNpcController.set_directions(13), PackedInt32Array([l, r]), "sDirSet13")
	check_eq(TNpcController.set_directions(14), PackedInt32Array([u, r, l, d]), "sDirSet14")
	check_eq(TNpcController.set_directions(29), PackedInt32Array([d, l, r, u]), "sDirSet29")
	check_eq(TNpcController.set_directions(31), PackedInt32Array([d, r, u, l]), "sDirSet31")
	check_eq(TNpcController.set_directions(37), PackedInt32Array([r, d, l, u]), "sDirSet37")
	check_eq(TNpcController.set_for_mask(15, false), 0, "all four: turn set 0")
	check_eq(TNpcController.set_for_mask(15, true), 11, "all four: walk set 11")
	check_eq(TNpcController.set_for_mask(3, true), 12, "up and down: walk set 12")
	check_eq(TNpcController.set_for_mask(3, false), 9, "up and down: turn set 9")
	check_eq(TNpcController.set_for_mask(12, true), 13, "left and right: walk set 13")
	check_eq(TNpcController.set_for_mask(12, false), 10, "left and right: turn set 10")
	check_eq(TNpcController.set_for_mask(6, false), 1, "up and left: set 1")
	check_eq(TNpcController.set_for_mask(13, false), 8, "down, left, right: set 8")
	check_eq(TNpcController.set_for_mask(6, true), 1, "walking sets fall back to the turn tables")
	check_eq(TNpcController.set_for_mask(2, false), -1, "no BW2 set holds one direction")
	check_eq(TNpcController.directions_for_mask(2, false), PackedInt32Array([u]), "a single direction is kept as a list")
	check_eq(TNpcController.patrol_axis(14), 0, "InitRoutePatrolSet14 axis")
	check_eq(TNpcController.patrol_axis(16), 1, "InitRoutePatrolSet16 axis")
	check_eq(TNpcController.patrol_axis(30), 1, "InitRoutePatrolSwapSet30 axis")
	check_eq(TNpcController.patrol_axis(37), 0, "InitRoutePatrolSwapSet37 axis")


func _test_move_code_table() -> void:
	var c: TNpcController = TNpcController.from_move_code(2)
	check(c.kind == TNpcController.LOOK_AROUND and c.directions == TNpcController.set_directions(0), "2 TURN_RANDOM")
	c = TNpcController.from_move_code(3)
	check(c.kind == TNpcController.WANDER and c.directions == TNpcController.set_directions(11) and not c.bump, "3 WALK_RANDOM")
	c = TNpcController.from_move_code(4)
	check(c.directions == PackedInt32Array([TDir.UP, TDir.DOWN]), "4 WALK_RANDOM_UP_DOWN")
	c = TNpcController.from_move_code(6)
	check(c.kind == TNpcController.LOOK_AROUND and c.directions == PackedInt32Array([TDir.UP, TDir.LEFT]), "6 TURN_RANDOM_UP_LEFT")
	c = TNpcController.from_move_code(13)
	check(c.directions == PackedInt32Array([TDir.DOWN, TDir.LEFT, TDir.RIGHT]), "13 TURN_RANDOM_DOWN_LEFT_RIGHT")
	c = TNpcController.from_move_code(14)
	check(c.kind == TNpcController.FIXED_DIR and c.directions == PackedInt32Array([TDir.UP]), "14 FACE_UP")
	c = TNpcController.from_move_code(17)
	check(c.directions == PackedInt32Array([TDir.RIGHT]), "17 FACE_RIGHT")
	c = TNpcController.from_move_code(18)
	check(c.kind == TNpcController.ROTATE and not c.clockwise, "18 SPIN_COUNTERCLOCKWISE")
	c = TNpcController.from_move_code(19)
	check(c.kind == TNpcController.ROTATE and c.clockwise, "19 SPIN_CLOCKWISE")
	check_eq(TNpcController.from_move_code(20).kind, TNpcController.BACK_AND_FORTH, "20 WALK_BACK_AND_FORTH")
	c = TNpcController.from_move_code(21)
	check(c.kind == TNpcController.PATROL and c.patrol_set == 14, "21 ROUTE_UP_RIGHT_LEFT_DOWN uses set 14")
	check_eq(TNpcController.from_move_code(36).patrol_set, 29, "36 ROUTE_DOWN_LEFT_RIGHT_UP uses set 29")
	check_eq(TNpcController.from_move_code(37).patrol_set, 30, "37 LOOP_UP_LEFT_DOWN_RIGHT uses set 30")
	check_eq(TNpcController.from_move_code(44).patrol_set, 37, "44 LOOP_RIGHT_DOWN_LEFT_UP uses set 37")
	check_eq(TNpcController.from_move_code(45).directions, PackedInt32Array([TDir.UP, TDir.DOWN]), "45 TURN_RANDOM_UP_DOWN")
	check_eq(TNpcController.from_move_code(46).directions, PackedInt32Array([TDir.LEFT, TDir.RIGHT]), "46 TURN_RANDOM_LEFT_RIGHT")
	check_eq(TNpcController.from_move_code(49).kind, TNpcController.SWING, "49 SWING")
	c = TNpcController.from_move_code(67)
	check(c.kind == TNpcController.WANDER and c.bump and c.directions == PackedInt32Array([TDir.LEFT, TDir.RIGHT]), "67 WALK_RANDOM_LEFT_RIGHT_BUMP")
	check_eq(TNpcController.from_move_code(0).kind, TNpcController.FACE, "0 NONE stays")
	check(TNpcController.from_move_code(47) == null, "47 has no functions")
	check(TNpcController.from_move_code(48) == null, "48 FOLLOW_PLAYER is not implemented")
	check(TNpcController.from_move_code(68) == null, "comm and rail codes are not implemented")


func _test_look_around_timing() -> void:
	var seed: int = 99
	var s: TNpcController = TNpcController.new(TNpcController.FACE, seed)
	var dirs: PackedInt32Array = TNpcController.set_directions(0)
	var frame: int = WAITS[s.random(4)] - 1
	var events: Array = []
	for i: int in 12:
		var wait: int = WAITS[s.random(4)]
		events.append([2 * frame + 1, dirs[s.random(dirs.size())]])
		frame += wait
	var world: TWorld = _open(5, 5)
	var a: TActor = _npc(world, Vector2i(2, 2), TDir.DOWN, TNpcController.new(TNpcController.LOOK_AROUND, seed))
	check_eq(_facing_mismatches(world, a, events, TDir.DOWN), 0, "turns every 16/32/48/64 BW2 frames, wait then direction (MoveTurnRandom)")
	check_eq(a.cell, Vector2i(2, 2), "look around never moves")
	check(not a.is_moving(), "turning is not a motion")


func _test_wander_timing() -> void:
	var seed: int = 4242
	var s: TNpcController = TNpcController.new(TNpcController.FACE, seed)
	var dirs: PackedInt32Array = TNpcController.set_directions(11)
	var frame: int = WAITS[s.random(4)]
	var expected: Array = []
	for i: int in 6:
		expected.append([2 * frame + 1, dirs[s.random(4)]])
		frame += 8 + WAITS[s.random(4)]
	var world: TWorld = _open(40, 40)
	_npc(world, Vector2i(20, 20), TDir.DOWN, TNpcController.new(TNpcController.WANDER, seed))
	var steps: Array = []
	world.step_started.connect(func(_actor: TActor, _from: Vector2i, dir: int, motion: int) -> void:
		steps.append([world.frame, dir])
		check_eq(motion, TMotion.WALK, "wander walks 8 BW2 frames (ACMD_WALK_8F)"))
	TCoreFixtures.run_ticks(world, expected[expected.size() - 1][0])
	_disconnect_all(world)
	check_eq(steps, expected, "face, wait 16-64 frames, step; the next wait starts after the step (MoveWalkRandom)")


func _blocked_attempts(seed: int, count: int) -> Array:
	var s: TNpcController = TNpcController.new(TNpcController.FACE, seed)
	var dirs: PackedInt32Array = TNpcController.set_directions(11)
	var frame: int = WAITS[s.random(4)]
	var events: Array = []
	for i: int in count:
		events.append([2 * frame + 1, dirs[s.random(4)]])
		frame += 1 + WAITS[s.random(4)]
	return events


func _test_wander_blocked() -> void:
	var world: TWorld = TWorld.new(TCoreFixtures.grid_from_rows(["###", "#.#", "###"]))
	var a: TActor = _npc(world, Vector2i(1, 1), TDir.DOWN, TNpcController.new(TNpcController.WANDER, 5))
	var moves: Array[int] = [0]
	world.step_started.connect(func(_actor: TActor, _from: Vector2i, _dir: int, _motion: int) -> void: moves[0] += 1)
	check_eq(_facing_mismatches(world, a, _blocked_attempts(5, 10), TDir.DOWN), 0, "a blocked wanderer faces the drawn direction and waits again from the face state")
	check_eq(moves[0], 0, "a blocked wanderer neither steps nor bumps")
	check_eq(a.cell, Vector2i(1, 1), "still home")


func _test_wander_walk_area() -> void:
	var world: TWorld = _open(7, 7)
	var a: TActor = _npc(world, Vector2i(3, 3), TDir.DOWN, TNpcController.new(TNpcController.WANDER, 6), Vector2i(0, 0))
	check_eq(_facing_mismatches(world, a, _blocked_attempts(6, 8), TDir.DOWN), 0, "the walk area edge blocks like a wall (IsGPosOutsideActorWalkArea, bit 1)")
	check_eq(a.cell, Vector2i(3, 3), "a 0 by 0 walk area never moves")
	var w2: TWorld = _open(12, 12)
	var b: TActor = _npc(w2, Vector2i(6, 6), TDir.DOWN, TNpcController.new(TNpcController.WANDER, 8), Vector2i(1, 2))
	var inside: bool = true
	for i: int in 4000:
		w2.tick()
		if absi(b.cell.x - 6) > 1 or absi(b.cell.y - 6) > 2:
			inside = false
	check(inside, "wanderer stays inside its walk area")
	check(b.cell != Vector2i(6, 6) or b.step_count > 0, "wanderer moved")


func _test_wander_bump() -> void:
	var world: TWorld = TWorld.new(TCoreFixtures.grid_from_rows(["#####", "#...#", "##.##", "#...#", "#####"]))
	var c: TNpcController = TNpcController.new(TNpcController.WANDER, 11, PackedInt32Array([TDir.LEFT, TDir.RIGHT]))
	c.bump = true
	var a: TActor = _npc(world, Vector2i(2, 2), TDir.DOWN, c, Vector2i(1, 0))
	var into_wall: bool = false
	var outside: bool = false
	for i: int in 3000:
		world.tick()
		if world.grid.is_blocked(a.cell):
			into_wall = true
		if absi(a.cell.x - 2) > 1 or a.cell.y != 2:
			outside = true
	check(into_wall, "the bump variant walks into walls (WALK_RANDOM_MODE_BUMP ignores all but bit 1)")
	check(not outside, "the bump variant still stops at the walk area edge")
	var w2: TWorld = TWorld.new(TCoreFixtures.grid_from_rows(["###", "#.#", "###"]))
	var plain: TActor = _npc(w2, Vector2i(1, 1), TDir.DOWN, TNpcController.new(TNpcController.WANDER, 11, PackedInt32Array([TDir.LEFT, TDir.RIGHT])), Vector2i(1, 0))
	TCoreFixtures.run_ticks(w2, 2000)
	check_eq(plain.cell, Vector2i(1, 1), "the plain variant never walks into a wall")


func _test_fixed_dir() -> void:
	var world: TWorld = _open(3, 3)
	var a: TActor = _npc(world, Vector2i(1, 1), TDir.DOWN, TNpcController.from_move_code(16))
	world.tick()
	check_eq(a.facing, TDir.LEFT, "FACE_LEFT faces left on its first frame (MoveFixedDir)")
	world.face(a, TDir.UP)
	TCoreFixtures.run_ticks(world, 200)
	check_eq(a.facing, TDir.UP, "then stays as it is")
	a.controller.reset()
	TCoreFixtures.run_ticks(world, 2)
	check_eq(a.facing, TDir.LEFT, "reset faces again, like a new move code")


func _turn_ticks(world: TWorld, actor: TActor, ticks: int) -> Array:
	var out: Array = []
	world.turned.connect(func(who: TActor, dir: int) -> void:
		if who == actor:
			out.append([world.frame, dir]))
	TCoreFixtures.run_ticks(world, ticks)
	_disconnect_all(world)
	return out


func _test_spin() -> void:
	var world: TWorld = _open(3, 3)
	var c: TNpcController = TNpcController.new(TNpcController.ROTATE, 0)
	c.clockwise = false
	var a: TActor = _npc(world, Vector2i(1, 1), TDir.UP, c)
	var turns: Array = _turn_ticks(world, a, 190)
	check_eq(turns, [[47, TDir.LEFT], [93, TDir.DOWN], [139, TDir.RIGHT], [185, TDir.UP]], "counterclockwise up, left, down, right every 23 BW2 frames (SpinStepWaitInterval counts to 0x18 from 1)")
	var w2: TWorld = _open(3, 3)
	var b: TActor = _npc(w2, Vector2i(1, 1), TDir.DOWN, TNpcController.new(TNpcController.ROTATE, 0))
	var cw: Array = _turn_ticks(w2, b, 140)
	check_eq(cw, [[47, TDir.LEFT], [93, TDir.UP], [139, TDir.RIGHT]], "clockwise up, right, down, left")


func _test_swing() -> void:
	var world: TWorld = _open(3, 3)
	var a: TActor = _npc(world, Vector2i(1, 1), TDir.UP, TNpcController.new(TNpcController.SWING, 0))
	var turns: Array = _turn_ticks(world, a, 46 * 10 + 1)
	var dirs: Array[int] = []
	for t: Array in turns:
		dirs.append(t[1])
	var u: int = TDir.UP
	var d: int = TDir.DOWN
	var l: int = TDir.LEFT
	var r: int = TDir.RIGHT
	check_eq(dirs, [r, d, l, u, l, d, r, u, r, d] as Array[int], "swing turns clockwise back to its start, then counterclockwise (SwingStepRotateDir)")
	check_eq(turns[0][0], 47, "swing waits like spin")


func _test_back_and_forth_continuous() -> void:
	var world: TWorld = _open(12, 3)
	var a: TActor = _npc(world, Vector2i(5, 1), TDir.LEFT, TNpcController.new(TNpcController.BACK_AND_FORTH, 0), Vector2i(1, 0))
	var starts: Array = []
	world.step_started.connect(func(_actor: TActor, from: Vector2i, dir: int, motion: int) -> void:
		starts.append([world.frame, from.x, dir, motion]))
	TCoreFixtures.run_ticks(world, 16 * 6)
	_disconnect_all(world)
	var w: int = TMotion.WALK
	var l: int = TDir.LEFT
	var r: int = TDir.RIGHT
	check_eq(starts, [[1, 5, l, w], [17, 4, r, w], [33, 5, l, w], [49, 4, r, w], [65, 5, l, w], [81, 4, r, w]], "starts with its default direction, turns at the edge and back at home, never past home, no idle frame (MoveBackForth)")


func _test_back_and_forth_blocked() -> void:
	var world: TWorld = TWorld.new(TCoreFixtures.grid_from_rows([".....#.."]))
	var a: TActor = _npc(world, Vector2i(2, 0), TDir.RIGHT, TNpcController.new(TNpcController.BACK_AND_FORTH, 0))
	var motions: Array[int] = []
	world.step_started.connect(func(_actor: TActor, _from: Vector2i, _dir: int, motion: int) -> void: motions.append(motion))
	TCoreFixtures.run_ticks(world, 16 * 5)
	check_eq(a.cell, Vector2i(4, 0), "walks up to the wall")
	check_eq(motions, [TMotion.WALK, TMotion.WALK, TMotion.IN_PLACE, TMotion.IN_PLACE, TMotion.IN_PLACE] as Array[int], "then walks in place (ACMD_STAY_WALK_8F): only the walk area edge turns it")
	check_eq(a.facing, TDir.RIGHT, "facing the wall")


func _cells_of(world: TWorld, actor: TActor, steps: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	world.step_finished.connect(func(who: TActor) -> void:
		if who == actor:
			out.append(who.cell))
	TCoreFixtures.run_ticks(world, 16 * steps)
	return out


func _test_patrol_route() -> void:
	var world: TWorld = _open(12, 12)
	var c: TNpcController = TNpcController.new(TNpcController.PATROL, 0)
	c.patrol_set = 29
	var a: TActor = _npc(world, Vector2i(5, 5), TDir.DOWN, c, Vector2i(2, 2))
	var cells: Array[Vector2i] = _cells_of(world, a, 10)
	check_eq(cells, [Vector2i(5, 6), Vector2i(5, 7), Vector2i(4, 7), Vector2i(3, 7), Vector2i(4, 7), Vector2i(5, 7),
		Vector2i(5, 6), Vector2i(5, 5), Vector2i(5, 6), Vector2i(5, 7)] as Array[Vector2i],
		"ROUTE_DOWN_LEFT_RIGHT_UP: down and left to the edges, right back to the home column, up home (RoutePatrolStepWalk)")


func _test_patrol_loop() -> void:
	var world: TWorld = _open(12, 12)
	var c: TNpcController = TNpcController.from_move_code(38)
	var a: TActor = _npc(world, Vector2i(5, 5), TDir.DOWN, c, Vector2i(1, 1))
	var cells: Array[Vector2i] = _cells_of(world, a, 8)
	check_eq(cells, [Vector2i(5, 6), Vector2i(6, 6), Vector2i(6, 5), Vector2i(5, 5), Vector2i(5, 6), Vector2i(6, 6),
		Vector2i(6, 5), Vector2i(5, 5)] as Array[Vector2i], "LOOP_DOWN_RIGHT_UP_LEFT: the third leg stops at the home row (axis 1)")


func _test_patrol_blocked() -> void:
	var world: TWorld = TWorld.new(TCoreFixtures.grid_from_rows(["...", "...", "...", ".#.", "..."]))
	var c: TNpcController = TNpcController.new(TNpcController.PATROL, 0)
	c.patrol_set = 29
	var a: TActor = _npc(world, Vector2i(1, 2), TDir.UP, c, Vector2i(1, 1))
	var motions: Array[int] = []
	world.step_started.connect(func(_actor: TActor, _from: Vector2i, dir: int, motion: int) -> void:
		motions.append(motion)
		check_eq(dir, TDir.DOWN, "keeps facing its leg"))
	TCoreFixtures.run_ticks(world, 16 * 3)
	check_eq(motions, [TMotion.IN_PLACE, TMotion.IN_PLACE, TMotion.IN_PLACE] as Array[int], "a wall on the leg walks in place, only the walk area edge advances the leg")
	check_eq(a.cell, Vector2i(1, 2), "never passes the wall")


func _test_decisions_at_field_rate() -> void:
	var world: TWorld = _open(5, 5)
	world.tick()
	var a: TActor = _npc(world, Vector2i(2, 2), TDir.RIGHT, TNpcController.new(TNpcController.BACK_AND_FORTH, 0), Vector2i(1, 0))
	world.tick()
	check(not a.is_moving(), "no decision on an even tick")
	world.tick()
	check_eq(a.motion, TMotion.WALK, "decides on the next odd tick (30 Hz field frame)")


func _test_actor_node_mapping() -> void:
	var node: TesseraActor = TesseraActor.new()
	node.movement = TesseraActor.Movement.WANDER
	node.directions = 3
	var c: TNpcController = node._make_controller(1)
	check(c.kind == TNpcController.WANDER and c.directions == PackedInt32Array([TDir.UP, TDir.DOWN]), "Wander up and down uses walk set 12")
	node.directions = 15
	c = node._make_controller(1)
	check_eq(c.directions, TNpcController.set_directions(11), "Wander in all four uses walk set 11")
	node.movement = TesseraActor.Movement.LOOK_AROUND
	node.directions = 6
	c = node._make_controller(1)
	check(c.kind == TNpcController.LOOK_AROUND and c.directions == PackedInt32Array([TDir.UP, TDir.LEFT]), "Look around up and left uses turn set 1")
	node.movement = TesseraActor.Movement.PATROL
	node.patrol = 31
	c = node._make_controller(1)
	check(c.kind == TNpcController.PATROL and c.patrol_set == 31, "Patrol passes its BW2 set")
	node.movement = TesseraActor.Movement.SWING
	check_eq(node._make_controller(1).kind, TNpcController.SWING, "Swing")
	node.movement = TesseraActor.Movement.BACK_AND_FORTH
	node.route = "L"
	check_eq(node._make_controller(1).directions, PackedInt32Array([TDir.LEFT]), "Back and forth takes its start from the route letter")
	node.movement = TesseraActor.Movement.FACE
	check(node._make_controller(1) == null, "Face needs no controller")
	node.movement = TesseraActor.Movement.WANDER
	var shown: Dictionary = {}
	for p: Dictionary in node.get_property_list():
		shown[p.name] = (p.usage & PROPERTY_USAGE_EDITOR) != 0
	check(shown.get("bump", false) and shown.get("directions", false), "Wander shows its parameters")
	check(not shown.get("patrol", true) and not shown.get("clockwise", true), "and hides the others")
	node.free()
