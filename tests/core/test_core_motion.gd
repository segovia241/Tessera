extends TTest


func run() -> void:
	_test_walk_pixels()
	_test_speed_tables()
	_test_jump_tables()
	_test_tile_size_scaling()
	_test_player_continuous_walk()
	_test_turn_in_place()
	_test_direction_change_while_moving()
	_test_bump()
	_test_running()
	_test_ledge_jump()
	_test_ice_and_force()
	_test_special_handler()
	_test_npc_determinism()
	_test_npc_wander_area()
	_test_npc_back_and_forth()
	_test_npc_rotate_route_look()
	_test_components()


func _open_world(width: int = 10, height: int = 10, tile_size: int = 16) -> TWorld:
	var rows: PackedStringArray = []
	for y: int in height:
		rows.append(".".repeat(width))
	return TWorld.new(TCoreFixtures.grid_from_rows(rows, tile_size))


func _deltas(world: TWorld, actor: TActor, dir: int, speed: int) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	var axis: int = 0 if dir == TDir.LEFT or dir == TDir.RIGHT else 1
	world.force_step(actor, dir, speed)
	var last: int = actor.pixel[axis]
	while actor.is_moving():
		world.tick()
		out.append(absi(actor.pixel[axis] - last))
		last = actor.pixel[axis]
	return out


func _test_walk_pixels() -> void:
	var world: TWorld = _open_world()
	var a: TActor = TActor.new(Vector2i(2, 2))
	world.add_actor(a)
	var finished: Array[int] = []
	var ticks: Array[int] = [0]
	world.step_finished.connect(func(_actor: TActor) -> void: finished.append(ticks[0]))
	world.try_step(a, TDir.RIGHT, TMotion.WALK)
	var xs: Array[int] = []
	for i: int in 16:
		ticks[0] += 1
		world.tick()
		xs.append(a.pixel.x)
	var expected: Array[int] = []
	for i: int in 16:
		expected.append(33 + i)
	check_eq(xs, expected, "walk moves 1 px per frame for 16 frames")
	check(not a.is_moving(), "walk ends on frame 16")
	check_eq(finished, [16] as Array[int], "step_finished on frame 16")
	check_eq(a.previous_cell, a.cell, "previous cleared at end")


func _test_speed_tables() -> void:
	var world: TWorld = _open_world(80, 3)
	var a: TActor = TActor.new(Vector2i(1, 1))
	world.add_actor(a)
	var slow: PackedInt32Array = PackedInt32Array()
	for i: int in 31:
		slow.append(1 if i % 2 == 0 else 0)
	check_eq(_deltas(world, a, TDir.RIGHT, TMotion.WALK_SLOW), slow, "walk slow 1 px every other frame, 31 frames")
	check_eq(_deltas(world, a, TDir.RIGHT, TMotion.WALK), PackedInt32Array([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]), "walk table")
	check_eq(_deltas(world, a, TDir.RIGHT, TMotion.RUN), PackedInt32Array([2, 2, 2, 2, 2, 2, 2, 2]), "run table")
	check_eq(_deltas(world, a, TDir.RIGHT, TMotion.FAST), PackedInt32Array([2, 2, 2, 2, 2, 2, 2, 2]), "fast table")
	check_eq(_deltas(world, a, TDir.RIGHT, TMotion.CURRENT), PackedInt32Array([2, 3, 3, 2, 3, 3]), "current table")
	check_eq(_deltas(world, a, TDir.RIGHT, TMotion.FASTER), PackedInt32Array([4, 4, 4, 4]), "faster table")
	check_eq(_deltas(world, a, TDir.RIGHT, TMotion.FASTEST), PackedInt32Array([8, 8]), "fastest table")
	var cell_before: Vector2i = a.cell
	check_eq(_deltas(world, a, TDir.LEFT, TMotion.IN_PLACE_SLOW).size(), 32, "in place slow 32 frames")
	check_eq(_deltas(world, a, TDir.LEFT, TMotion.IN_PLACE).size(), 16, "in place 16 frames")
	check_eq(_deltas(world, a, TDir.LEFT, TMotion.IN_PLACE_FAST).size(), 8, "in place fast 8 frames")
	check_eq(_deltas(world, a, TDir.LEFT, TMotion.IN_PLACE_FASTER).size(), 4, "in place faster 4 frames")
	check_eq(a.cell, cell_before, "in place keeps cell")
	check_eq(a.facing, TDir.LEFT, "in place faces")


func _test_jump_tables() -> void:
	var world: TWorld = _open_world(10, 12)
	var a: TActor = TActor.new(Vector2i(2, 1))
	world.add_actor(a)
	world.force_step(a, TDir.DOWN, TMotion.JUMP_FAR)
	var ys: Array[int] = []
	var arcs: Array[int] = []
	var cells: Array[Vector2i] = []
	while a.is_moving():
		world.tick()
		ys.append(a.pixel.y)
		arcs.append(a.jump_offset)
		cells.append(a.cell)
	var expected_y: Array[int] = []
	var expected_arc: Array[int] = []
	for f: int in 32:
		expected_y.append(17 + f)
		expected_arc.append(TMotion.JUMP_Y_HIGH[f >> 1] if f < 31 else 0)
	check_eq(ys.size(), 32, "far jump 32 frames")
	check_eq(ys, expected_y, "far jump 1 px per frame")
	check_eq(arcs, expected_arc, "far jump arc uses high table at half rate")
	check_eq(cells[14], Vector2i(2, 2), "first cell before halfway")
	check_eq(cells[15], Vector2i(2, 3), "second cell from halfway")
	check_eq(a.cell, Vector2i(2, 3), "far jump lands two cells away")
	world.force_step(a, TDir.DOWN, TMotion.JUMP)
	var short_arc: Array[int] = []
	while a.is_moving():
		world.tick()
		short_arc.append(a.jump_offset)
	var expected_short: Array[int] = []
	for f: int in 16:
		expected_short.append(TMotion.JUMP_Y_NORMAL[f] if f < 15 else 0)
	check_eq(short_arc, expected_short, "jump arc uses normal table")
	check_eq(a.cell, Vector2i(2, 4), "jump one cell")
	world.force_step(a, TDir.DOWN, TMotion.JUMP_IN_PLACE)
	check_eq(TCoreFixtures.run_until_idle(world, a), 16, "jump in place 16 frames")
	check_eq(a.cell, Vector2i(2, 4), "jump in place keeps cell")


func _test_tile_size_scaling() -> void:
	var world: TWorld = _open_world(10, 10, 32)
	var a: TActor = TActor.new(Vector2i(1, 1))
	world.add_actor(a)
	check_eq(_deltas(world, a, TDir.RIGHT, TMotion.WALK).size(), 16, "walk frames independent of tile size")
	check_eq(a.pixel, Vector2i(64, 32), "walk ends on 32 px grid")
	check_eq(TMotion.for_tile_size(32).offsets[TMotion.CURRENT], PackedInt32Array([4, 10, 16, 20, 26, 32]), "current scaled")
	check_eq(TMotion.for_tile_size(8).offsets[TMotion.WALK][15], 8, "8 px walk total")
	check_eq(TMotion.for_tile_size(16).offsets[TMotion.WALK][15], 16, "16 px walk total")
	check(TMotion.for_tile_size(16) == TMotion.for_tile_size(16), "tables cached")


func _player_world(rows: PackedStringArray, cell: Vector2i, facing: int = TDir.DOWN) -> Array:
	var world: TWorld = TWorld.new(TCoreFixtures.grid_from_rows(rows))
	var p: TActor = TActor.new(cell, facing)
	var pc: TPlayerController = TPlayerController.new()
	p.controller = pc
	world.add_actor(p)
	return [world, p, pc]


func _test_player_continuous_walk() -> void:
	var s: Array = _player_world(["........"], Vector2i(0, 0), TDir.RIGHT)
	var world: TWorld = s[0]
	var p: TActor = s[1]
	var pc: TPlayerController = s[2]
	pc.set_input(TDir.RIGHT, false)
	TCoreFixtures.run_ticks(world, 48)
	check_eq(p.pixel.x, 48, "three tiles in 48 frames, no gaps")
	check_eq(p.cell, Vector2i(3, 0), "three cells walked")
	check(not p.is_moving(), "idle exactly at frame 48")


func _test_turn_in_place() -> void:
	var s: Array = _player_world(["........"], Vector2i(2, 0), TDir.DOWN)
	var world: TWorld = s[0]
	var p: TActor = s[1]
	var pc: TPlayerController = s[2]
	pc.set_input(TDir.RIGHT, false)
	world.tick()
	check_eq(p.motion, TMotion.IN_PLACE_FAST, "tap turns in place")
	check_eq(p.facing, TDir.RIGHT, "facing changed")
	check_eq(pc.running_state, TPlayerController.TURN_DIRECTION, "turn state")
	pc.set_input(TDir.NONE, false)
	TCoreFixtures.run_ticks(world, 10)
	check_eq(p.cell, Vector2i(2, 0), "tap does not move")
	pc.set_input(TDir.LEFT, false)
	TCoreFixtures.run_ticks(world, 8)
	check_eq(p.cell, Vector2i(2, 0), "holding: turn first")
	world.tick()
	check_eq(p.cell, Vector2i(1, 0), "then walks on frame 9")
	check_eq(p.pixel.x, 31, "first walk pixel on frame 9")
	pc.set_input(TDir.NONE, false)
	TCoreFixtures.run_until_idle(world, p)
	world.tick()
	pc.set_input(TDir.LEFT, false)
	world.tick()
	check_eq(p.motion, TMotion.WALK, "same direction walks without turning")


func _test_direction_change_while_moving() -> void:
	var s: Array = _player_world(["....", "....", "...."], Vector2i(0, 0), TDir.RIGHT)
	var world: TWorld = s[0]
	var p: TActor = s[1]
	var pc: TPlayerController = s[2]
	pc.set_input(TDir.RIGHT, false)
	TCoreFixtures.run_ticks(world, 16)
	pc.set_input(TDir.DOWN, false)
	world.tick()
	check_eq(p.motion, TMotion.WALK, "held direction change walks immediately")
	check_eq(p.cell, Vector2i(1, 1), "moved down without turning")


func _test_bump() -> void:
	var s: Array = _player_world(["..#.", "...."], Vector2i(1, 0), TDir.RIGHT)
	var world: TWorld = s[0]
	var p: TActor = s[1]
	var pc: TPlayerController = s[2]
	var bumps: Array = []
	world.bumped.connect(func(_actor: TActor, dir: int, flags: int) -> void: bumps.append([dir, flags]))
	pc.set_input(TDir.RIGHT, false)
	world.tick()
	check_eq(p.motion, TMotion.IN_PLACE_SLOW, "bump walks in place slowly")
	check_eq(bumps, [[TDir.RIGHT, TCollision.BLOCKED]], "bumped signal")
	TCoreFixtures.run_ticks(world, 31)
	check(not p.is_moving(), "bump lasts 32 frames")
	world.tick()
	check_eq(bumps.size(), 2, "bump repeats while held")
	TCoreFixtures.run_ticks(world, 5)
	check(p.is_moving() and p.motion == TMotion.IN_PLACE_SLOW, "still bumping")
	pc.set_input(TDir.DOWN, false)
	world.tick()
	check_eq(p.motion, TMotion.WALK, "other direction interrupts the bump")
	check_eq(p.cell, Vector2i(1, 1), "walking down after interrupt")
	pc.set_input(TDir.NONE, false)
	TCoreFixtures.run_until_idle(world, p)
	world.place_actor(p, Vector2i(1, 0), TDir.RIGHT)
	pc.set_input(TDir.RIGHT, false)
	world.tick()
	TCoreFixtures.run_ticks(world, 3)
	world.grid.set_blocked(Vector2i(2, 0), false)
	world.tick()
	check_eq(p.motion, TMotion.IN_PLACE_SLOW, "same direction keeps bumping when the way clears (FieldPlayerGrid_CheckAllowUpdate)")
	TCoreFixtures.run_ticks(world, 27)
	check(not p.is_moving(), "bump runs its 32 frames")
	world.tick()
	check_eq(p.motion, TMotion.WALK, "walks once the bump ends")


func _test_running() -> void:
	var s: Array = _player_world(["...nn..."], Vector2i(0, 0), TDir.RIGHT)
	var world: TWorld = s[0]
	var p: TActor = s[1]
	var pc: TPlayerController = s[2]
	pc.set_input(TDir.RIGHT, true)
	world.tick()
	check_eq(p.motion, TMotion.RUN, "running")
	TCoreFixtures.run_ticks(world, 7)
	check_eq(p.pixel.x, 16, "run tile in 8 frames")
	TCoreFixtures.run_ticks(world, 16)
	check_eq(p.cell, Vector2i(3, 0), "on no-run tile")
	TCoreFixtures.run_until_idle(world, p)
	world.tick()
	check_eq(p.motion, TMotion.WALK, "no-run tile forces walking")
	pc.can_run = false
	pc.set_input(TDir.NONE, false)
	TCoreFixtures.run_until_idle(world, p)


func _test_ledge_jump() -> void:
	var s: Array = _player_world(["...", "vvv", "...", "..."], Vector2i(1, 0), TDir.DOWN)
	var world: TWorld = s[0]
	var p: TActor = s[1]
	var pc: TPlayerController = s[2]
	pc.set_input(TDir.DOWN, false)
	world.tick()
	check_eq(p.motion, TMotion.JUMP_FAR, "ledge jump")
	pc.set_input(TDir.NONE, false)
	TCoreFixtures.run_until_idle(world, p)
	check_eq(p.cell, Vector2i(1, 2), "landed below ledge")
	pc.set_input(TDir.UP, false)
	TCoreFixtures.run_ticks(world, 9)
	check_eq(p.motion, TMotion.IN_PLACE_SLOW, "cannot climb ledge")


func _test_ice_and_force() -> void:
	var s: Array = _player_world(["..iii#.", "......."], Vector2i(0, 0), TDir.RIGHT)
	var world: TWorld = s[0]
	var p: TActor = s[1]
	var pc: TPlayerController = s[2]
	pc.set_input(TDir.RIGHT, false)
	TCoreFixtures.run_ticks(world, 32)
	pc.set_input(TDir.NONE, false)
	TCoreFixtures.run_ticks(world, 40)
	check_eq(p.cell, Vector2i(4, 0), "slid across ice to the wall")
	check(not p.sliding, "slide ends at wall")
	pc.set_input(TDir.DOWN, false)
	TCoreFixtures.run_ticks(world, 30)
	check_eq(p.cell.y, 1, "control back after slide")
	var f: Array = _player_world([".rrr..."], Vector2i(0, 0), TDir.RIGHT)
	var fw: TWorld = f[0]
	var fp: TActor = f[1]
	var fpc: TPlayerController = f[2]
	fpc.set_input(TDir.RIGHT, false)
	TCoreFixtures.run_ticks(fw, 16)
	fpc.set_input(TDir.NONE, false)
	TCoreFixtures.run_ticks(fw, 64)
	check_eq(fp.cell, Vector2i(4, 0), "force tiles carry the player")


func _test_special_handler() -> void:
	var s: Array = _player_world(["...."], Vector2i(0, 0), TDir.RIGHT)
	var world: TWorld = s[0]
	var p: TActor = s[1]
	var pc: TPlayerController = s[2]
	var custom: int = TCollision.CUSTOM_START + 7
	world.register_move_resolver(func(_w: TWorld, _a: TActor, _d: int, dest: Vector2i, flags: int) -> int:
		return custom if dest == Vector2i(1, 0) else flags)
	var calls: Array[int] = []
	pc.register_special(custom, func(_c: TPlayerController, w: TWorld, a: TActor, d: int) -> bool:
		calls.append(d)
		w.force_step(a, d, TMotion.JUMP_IN_PLACE)
		return true)
	pc.set_input(TDir.RIGHT, false)
	world.tick()
	check_eq(calls, [TDir.RIGHT] as Array[int], "special handler called")
	check_eq(p.motion, TMotion.JUMP_IN_PLACE, "handler chose the motion")


func _npc_world(seed: int) -> Array:
	var world: TWorld = _open_world(12, 12)
	var actors: Array[TActor] = []
	for i: int in 4:
		var a: TActor = TActor.new(Vector2i(2 + i * 2, 5))
		a.walk_area = Vector2i(2, 2)
		a.controller = TNpcController.new(TNpcController.WANDER, seed + i)
		world.add_actor(a)
		actors.append(a)
	return [world, actors]


func _snapshot(actors: Array[TActor]) -> Array:
	var out: Array = []
	for a: TActor in actors:
		out.append([a.cell, a.pixel, a.facing])
	return out


func _test_npc_determinism() -> void:
	var w1: Array = _npc_world(42)
	var w2: Array = _npc_world(42)
	var w3: Array = _npc_world(7)
	var same: bool = true
	var differs: bool = false
	for i: int in 1500:
		(w1[0] as TWorld).tick()
		(w2[0] as TWorld).tick()
		(w3[0] as TWorld).tick()
		if _snapshot(w1[1]) != _snapshot(w2[1]):
			same = false
		if _snapshot(w1[1]) != _snapshot(w3[1]):
			differs = true
	check(same, "same seed gives identical NPC movement")
	check(differs, "different seed gives different movement")
	var moved: bool = false
	for a: TActor in w1[1]:
		if a.cell != a.home_cell:
			moved = true
	check(moved, "wanderers moved")
	var c: TNpcController = TNpcController.new(TNpcController.WANDER, 0)
	check_eq(c.random(), 0, "BW2 MATH_Rand32 first value")
	check_eq(c.rng_lo, 2531011, "BW2 MATH_Rand32 state after one draw")


func _test_npc_wander_area() -> void:
	var w: Array = _npc_world(3)
	var world: TWorld = w[0]
	var inside: bool = true
	var overlap: bool = false
	for i: int in 3000:
		world.tick()
		for a: TActor in w[1]:
			if absi(a.cell.x - a.home_cell.x) > 2 or absi(a.cell.y - a.home_cell.y) > 2:
				inside = false
		for a: TActor in w[1]:
			for b: TActor in w[1]:
				if a != b and a.cell == b.cell:
					overlap = true
	check(inside, "wanderers stay in walk area")
	check(not overlap, "wanderers never share a cell")


func _test_npc_back_and_forth() -> void:
	var world: TWorld = _open_world(10, 3)
	var a: TActor = TActor.new(Vector2i(4, 1), TDir.RIGHT)
	a.walk_area = Vector2i(2, 0)
	a.controller = TNpcController.new(TNpcController.BACK_AND_FORTH, 0, PackedInt32Array([TDir.RIGHT]))
	world.add_actor(a)
	var xs: Array[int] = []
	world.step_finished.connect(func(actor: TActor) -> void: xs.append(actor.cell.x))
	TCoreFixtures.run_ticks(world, 16 * 9)
	check_eq(xs, [5, 6, 5, 4, 5, 6, 5, 4, 5] as Array[int], "back and forth between home and range edge")


func _test_npc_rotate_route_look() -> void:
	var world: TWorld = _open_world(10, 10)
	var r: TActor = TActor.new(Vector2i(1, 1), TDir.DOWN)
	r.controller = TNpcController.new(TNpcController.ROTATE, 0)
	world.add_actor(r)
	var facings: Array[int] = []
	world.turned.connect(func(actor: TActor, dir: int) -> void:
		if actor == r:
			facings.append(dir))
	TCoreFixtures.run_ticks(world, 48 * 4)
	check_eq(facings, [TDir.LEFT, TDir.UP, TDir.RIGHT, TDir.DOWN] as Array[int], "rotate clockwise every 23 BW2 frames (46 ticks)")
	var route: TActor = TActor.new(Vector2i(5, 5))
	route.controller = TNpcController.new(TNpcController.ROUTE, 0,
		PackedInt32Array([TDir.UP, TDir.RIGHT, TDir.DOWN, TDir.LEFT]))
	world.add_actor(route)
	TCoreFixtures.run_ticks(world, 16)
	check_eq(route.cell, Vector2i(5, 4), "route first step")
	TCoreFixtures.run_ticks(world, 16)
	check_eq(route.cell, Vector2i(6, 4), "route second step")
	TCoreFixtures.run_ticks(world, 32)
	check_eq(route.cell, Vector2i(5, 5), "route loops back home")
	var look: TActor = TActor.new(Vector2i(8, 8))
	look.controller = TNpcController.new(TNpcController.LOOK_AROUND, 5)
	world.add_actor(look)
	var seen: Dictionary = {}
	for i: int in 3000:
		world.tick()
		seen[look.facing] = true
	check_eq(look.cell, Vector2i(8, 8), "look around never moves")
	check(seen.size() >= 3, "look around changes facing")


class CountComponent:
	extends TActorComponent
	var ticks: int = 0
	var finished: int = 0

	func tick(_world: TWorld, _actor: TActor) -> void:
		ticks += 1

	func on_step_finished(_world: TWorld, _actor: TActor) -> void:
		finished += 1


func _test_components() -> void:
	var world: TWorld = _open_world()
	var a: TActor = TActor.new(Vector2i(1, 1))
	var comp: CountComponent = CountComponent.new()
	a.add_component(&"count", comp)
	world.add_actor(a)
	world.try_step(a, TDir.RIGHT, TMotion.WALK)
	TCoreFixtures.run_ticks(world, 20)
	check_eq(comp.ticks, 20, "component ticks")
	check_eq(comp.finished, 1, "component step hook")
	check(a.get_component(&"count") == comp, "component lookup")
