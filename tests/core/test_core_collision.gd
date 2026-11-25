extends TTest


func run() -> void:
	_test_dir()
	_test_behavior_registry()
	_test_walls_and_bounds()
	_test_walk_area()
	_test_elevation()
	_test_bridge()
	_test_double_cell_occupancy()
	_test_footprint()
	_test_ledges()
	_test_directional_walls()
	_test_water()
	_test_busy_and_force()
	_test_move_resolver()
	_test_remove_and_interact()
	_test_non_solid_interact()


func _world(rows: PackedStringArray) -> TWorld:
	return TWorld.new(TCoreFixtures.grid_from_rows(rows))


func _test_dir() -> void:
	check_eq(TDir.vector(TDir.DOWN), Vector2i(0, 1), "down vector")
	check_eq(TDir.vector(TDir.LEFT), Vector2i(-1, 0), "left vector")
	check_eq(TDir.opposite(TDir.UP), TDir.DOWN, "opposite up")
	check_eq(TDir.opposite(TDir.RIGHT), TDir.LEFT, "opposite right")
	check_eq(TDir.from_vector(Vector2i(3, 1)), TDir.RIGHT, "from vector right")
	check_eq(TDir.from_vector(Vector2i(0, -2)), TDir.UP, "from vector up")
	check_eq(TDir.from_vector(Vector2i.ZERO), TDir.NONE, "from vector none")
	check_eq(TDir.clockwise(TDir.DOWN), TDir.LEFT, "clockwise down")
	check_eq(TDir.counterclockwise(TDir.DOWN), TDir.RIGHT, "counterclockwise down")


func _test_behavior_registry() -> void:
	check_eq(TBehavior.id_of("ledge_down"), TBehavior.LEDGE_DOWN, "ledge name")
	check_eq(TBehavior.from_value("wall_up"), TBehavior.WALL_UP, "from string")
	check_eq(TBehavior.from_value(4), TBehavior.ICE, "from int")
	check_eq(TBehavior.flags(9999), 0, "unknown id acts as normal")
	check_eq(TBehavior.id_of("nope"), TBehavior.NORMAL, "unknown name is normal")
	TBehavior.register(200, "test_custom", TBehavior.F_CUSTOM_START)
	check_eq(TBehavior.id_of("test_custom"), 200, "custom registered")
	check_eq(TBehavior.flags(200), TBehavior.F_CUSTOM_START, "custom flags")
	var world: TWorld = _world(["...."])
	world.grid.set_behavior(Vector2i(1, 0), 9999)
	var a: TActor = TActor.new(Vector2i(0, 0))
	world.add_actor(a)
	check_eq(world.check_move(a, TDir.RIGHT), TCollision.NONE, "unknown behavior passable")


func _test_walls_and_bounds() -> void:
	var world: TWorld = _world([
		"...",
		".#.",
		"...",
	])
	var a: TActor = TActor.new(Vector2i(1, 0))
	world.add_actor(a)
	check_eq(world.check_move(a, TDir.DOWN), TCollision.BLOCKED, "wall blocks")
	check_eq(world.check_move(a, TDir.UP), TCollision.BLOCKED | TCollision.OUT_OF_BOUNDS, "outside map")
	check_eq(world.check_move(a, TDir.LEFT), TCollision.NONE, "free cell")
	check_eq(world.try_step(a, TDir.DOWN, TMotion.WALK), TCollision.BLOCKED, "try_step refuses")
	check(not a.is_moving(), "no step on wall")


func _test_walk_area() -> void:
	var world: TWorld = _world(["........"])
	var a: TActor = TActor.new(Vector2i(4, 0))
	a.walk_area = Vector2i(1, 0)
	world.add_actor(a)
	check_eq(world.check_move(a, TDir.RIGHT), TCollision.NONE, "inside walk area")
	world.place_actor(a, Vector2i(5, 0))
	check_eq(world.check_move(a, TDir.RIGHT), TCollision.OUT_OF_RANGE, "outside walk area")
	check_eq(world.check_move(a, TDir.LEFT), TCollision.NONE, "back to home")
	world.grid.set_blocked(Vector2i(6, 0), true)
	check_eq(world.check_move(a, TDir.RIGHT), TCollision.OUT_OF_RANGE | TCollision.BLOCKED, "flags combine")
	check_eq(TCollision.primary(TCollision.OUT_OF_RANGE | TCollision.BLOCKED), TCollision.OUT_OF_RANGE, "range has priority")
	var free: TActor = TActor.new(Vector2i(0, 0))
	world.add_actor(free)
	check_eq(world.is_outside_walk_area(free, Vector2i(7, 0)), false, "-1 means no limit")


func _test_elevation() -> void:
	var world: TWorld = _world([
		"..HH",
		".sHH",
		"....",
	])
	var a: TActor = TActor.new(Vector2i(1, 0))
	world.add_actor(a)
	check_eq(a.elevation, 3, "spawn takes cell elevation")
	check_eq(world.check_move(a, TDir.RIGHT), TCollision.HEIGHT, "3 to 4 mismatch")
	check_eq(world.check_move(a, TDir.DOWN), TCollision.NONE, "3 to transition")
	world.try_step(a, TDir.DOWN, TMotion.WALK)
	check_eq(a.elevation, 0, "elevation updates at step start")
	TCoreFixtures.run_until_idle(world, a)
	check_eq(a.elevation, 0, "on transition tile")
	check_eq(world.check_move(a, TDir.RIGHT), TCollision.NONE, "transition goes anywhere")
	world.try_step(a, TDir.RIGHT, TMotion.WALK)
	TCoreFixtures.run_until_idle(world, a)
	check_eq(a.elevation, 4, "on platform")
	check_eq(a.draw_elevation, 4, "draw elevation follows")
	check_eq(world.check_move(a, TDir.DOWN), TCollision.HEIGHT, "4 to 3 mismatch")
	check_eq(world.check_move(a, TDir.LEFT), TCollision.NONE, "4 to stairs")
	var low: TActor = TActor.new(Vector2i(0, 1))
	world.add_actor(low)
	var high: TActor = TActor.new(Vector2i(3, 0))
	world.add_actor(high)
	world.place_actor(low, Vector2i(3, 2))
	check_eq(world.check_cell(low, Vector2i(3, 1), TDir.UP), TCollision.HEIGHT, "only height, no actor clash")
	check(TWorld.elevations_compatible(0, 7), "0 compatible with all")
	check(not TWorld.elevations_compatible(3, 4), "3 and 4 incompatible")


func _test_bridge() -> void:
	var world: TWorld = _world([
		"..~..",
		"HHWHH",
		"..~..",
	])
	world.grid.set_elevation(Vector2i(2, 0), 3)
	world.grid.set_elevation(Vector2i(2, 2), 3)
	var top: TActor = TActor.new(Vector2i(1, 1))
	world.add_actor(top)
	check_eq(top.elevation, 4, "top actor on 4")
	check_eq(world.try_step(top, TDir.RIGHT, TMotion.WALK), TCollision.NONE, "walk onto bridge")
	TCoreFixtures.run_until_idle(world, top)
	check_eq(top.cell, Vector2i(2, 1), "on bridge")
	check_eq(top.elevation, 4, "bridge keeps elevation")
	var under: TActor = TActor.new(Vector2i(2, 2))
	under.swimming = true
	under.elevation = 3
	world.add_actor(under)
	check_eq(world.check_move(under, TDir.UP), TCollision.NONE, "under bridge free despite actor above")
	world.try_step(under, TDir.UP, TMotion.FAST)
	TCoreFixtures.run_until_idle(world, under)
	check_eq(under.cell, Vector2i(2, 1), "swimmer under the bridge")
	check_eq(under.elevation, 3, "swimmer keeps 3")
	check_eq(world.check_move(top, TDir.DOWN), TCollision.BLOCKED | TCollision.HEIGHT, "top cannot drop into water")
	check_eq(world.check_move(top, TDir.RIGHT), TCollision.NONE, "top continues to 4")
	var ghost: TActor = TActor.new(Vector2i(3, 1))
	ghost.elevation = 0
	world.place_actor(top, Vector2i(2, 1))
	check_eq(world.check_cell(ghost, Vector2i(2, 1), TDir.LEFT) & TCollision.ACTOR, TCollision.ACTOR, "elevation 0 actor collides with all")


func _test_double_cell_occupancy() -> void:
	var world: TWorld = _world(["....", "...."])
	var a: TActor = TActor.new(Vector2i(1, 0))
	var b: TActor = TActor.new(Vector2i(0, 1))
	world.add_actor(a)
	world.add_actor(b)
	world.try_step(a, TDir.RIGHT, TMotion.WALK)
	check_eq(a.cell, Vector2i(2, 0), "cell is destination at start")
	check_eq(a.previous_cell, Vector2i(1, 0), "previous is origin")
	world.tick()
	check_eq(world.check_cell(b, Vector2i(1, 0), TDir.UP), TCollision.ACTOR, "origin occupied mid-step")
	check_eq(world.check_cell(b, Vector2i(2, 0), TDir.UP), TCollision.ACTOR, "destination occupied mid-step")
	check(world.occupants(Vector2i(1, 0)).has(a), "occupancy has origin")
	check(world.occupants(Vector2i(2, 0)).has(a), "occupancy has destination")
	check_eq(world.actor_at(Vector2i(1, 0)), null, "actor_at uses current cell")
	check_eq(world.actor_at(Vector2i(2, 0)), a, "actor_at destination")
	TCoreFixtures.run_until_idle(world, a)
	check(not world.occupants(Vector2i(1, 0)).has(a), "origin freed at end")
	check_eq(world.check_cell(b, Vector2i(1, 0), TDir.UP), TCollision.NONE, "origin passable after step")


func _test_footprint() -> void:
	var world: TWorld = _world([
		"......",
		"......",
		"......",
		"....#.",
	])
	var big: TActor = TActor.new(Vector2i(1, 2))
	big.size = Vector2i(2, 2)
	world.add_actor(big)
	for c: Vector2i in [Vector2i(1, 2), Vector2i(2, 2), Vector2i(1, 1), Vector2i(2, 1)]:
		check(world.occupants(c).has(big), "footprint occupies %s" % c)
	check(not world.occupants(Vector2i(1, 3)).has(big), "footprint grows up")
	var small: TActor = TActor.new(Vector2i(3, 1))
	world.add_actor(small)
	check_eq(world.check_move(small, TDir.LEFT), TCollision.ACTOR, "small blocked by big footprint")
	check_eq(world.check_move(big, TDir.RIGHT), TCollision.ACTOR, "big blocked by small")
	world.place_actor(small, Vector2i(5, 0))
	world.place_actor(big, Vector2i(3, 2))
	check_eq(world.check_move(big, TDir.DOWN), TCollision.BLOCKED, "any footprint cell on wall blocks")
	check_eq(world.check_move(big, TDir.UP), TCollision.NONE, "free above")
	world.try_step(big, TDir.UP, TMotion.WALK)
	world.tick()
	check(world.occupants(Vector2i(3, 2)).has(big), "big occupies old bottom row mid-step")
	check(world.occupants(Vector2i(4, 0)).has(big), "big occupies new top row mid-step")
	TCoreFixtures.run_until_idle(world, big)
	check(not world.occupants(Vector2i(3, 2)).has(big), "old bottom row freed")
	check(world.occupants(Vector2i(4, 1)).has(big), "shared row kept")


func _test_ledges() -> void:
	var world: TWorld = _world([
		"...",
		"vvv",
		"...",
		"...",
	])
	var p: TActor = TActor.new(Vector2i(1, 0))
	world.add_actor(p)
	check_eq(world.check_move(p, TDir.DOWN), TCollision.BLOCKED, "ledge blocks plain walking")
	check_eq(world.resolve_move(p, TDir.DOWN), TCollision.LEDGE_JUMP, "ledge jump down")
	check_eq(world.check_step(p, TDir.DOWN, TMotion.WALK), TCollision.BLOCKED, "walking speed cannot use ledge")
	world.place_actor(p, Vector2i(1, 2))
	check_eq(world.resolve_move(p, TDir.UP), TCollision.BLOCKED, "ledge is one way")
	world.place_actor(p, Vector2i(1, 0))
	var other: TActor = TActor.new(Vector2i(1, 2))
	world.add_actor(other)
	check_eq(world.resolve_move(p, TDir.DOWN), TCollision.ACTOR, "landing occupied")
	world.place_actor(other, Vector2i(2, 3))
	check_eq(world.try_step(p, TDir.DOWN, TMotion.JUMP_FAR), TCollision.NONE, "jump starts")
	check_eq(p.cell, Vector2i(1, 1), "jump first cell")
	check_eq(p.previous_cell, Vector2i(1, 0), "jump origin kept")
	TCoreFixtures.run_ticks(world, 16)
	check_eq(p.cell, Vector2i(1, 2), "jump halfway shift")
	check_eq(p.previous_cell, Vector2i(1, 1), "jump previous is ledge")
	check(not world.occupants(Vector2i(1, 0)).has(p), "origin freed at halfway")
	TCoreFixtures.run_until_idle(world, p)
	check_eq(p.pixel, Vector2i(16, 32), "landing pixel")
	var npc: TActor = TActor.new(Vector2i(0, 0))
	world.add_actor(npc)
	check_eq(world.check_move(npc, TDir.DOWN), TCollision.BLOCKED, "npc check sees ledge as blocked")


func _test_directional_walls() -> void:
	var world: TWorld = _world([
		"...",
		"._.",
		"...",
	])
	var a: TActor = TActor.new(Vector2i(1, 1))
	world.add_actor(a)
	check_eq(world.check_move(a, TDir.UP), TCollision.BLOCKED, "cannot exit through the top edge")
	check_eq(world.check_move(a, TDir.DOWN), TCollision.NONE, "exit down ok")
	check_eq(world.check_move(a, TDir.LEFT), TCollision.NONE, "exit left ok")
	world.place_actor(a, Vector2i(1, 0))
	check_eq(world.check_move(a, TDir.DOWN), TCollision.BLOCKED, "cannot enter through the top edge")
	world.place_actor(a, Vector2i(1, 2))
	check_eq(world.check_move(a, TDir.UP), TCollision.NONE, "enter from below ok")
	world.place_actor(a, Vector2i(0, 1))
	check_eq(world.check_move(a, TDir.RIGHT), TCollision.NONE, "enter from side ok")


func _test_water() -> void:
	var world: TWorld = _world(["..~~"])
	var a: TActor = TActor.new(Vector2i(1, 0))
	world.add_actor(a)
	check_eq(world.check_move(a, TDir.RIGHT), TCollision.BLOCKED, "water blocks walkers")
	check_eq(world.check_step(a, TDir.RIGHT, TMotion.HOP), TCollision.NONE, "hop into water allowed")
	world.try_step(a, TDir.RIGHT, TMotion.HOP)
	check(a.swimming, "hop into water sets swimming")
	check_eq(TCoreFixtures.run_until_idle(world, a), 32, "hop takes 32 frames")
	check_eq(world.check_move(a, TDir.RIGHT), TCollision.NONE, "swimmer moves in water")
	check_eq(world.check_move(a, TDir.LEFT), TCollision.HEIGHT, "swimmer cannot walk onto land")
	check_eq(world.resolve_move(a, TDir.LEFT), TCollision.LEAVE_WATER, "leave water special")
	world.try_step(a, TDir.LEFT, TMotion.HOP)
	check(not a.swimming, "hop to land clears swimming")


func _test_busy_and_force() -> void:
	var world: TWorld = _world([".#.."])
	var a: TActor = TActor.new(Vector2i(0, 0))
	world.add_actor(a)
	var started: Array = []
	world.step_started.connect(func(actor: TActor, from: Vector2i, dir: int, speed: int) -> void:
		started.append([actor.id, from, dir, speed]))
	world.force_step(a, TDir.RIGHT, TMotion.WALK)
	check_eq(a.cell, Vector2i(1, 0), "force_step ignores collision")
	check_eq(started.size(), 1, "step_started emitted")
	check_eq(started[0], [a.id, Vector2i(0, 0), TDir.RIGHT, TMotion.WALK], "step_started args")
	check_eq(world.try_step(a, TDir.RIGHT, TMotion.WALK), TCollision.BUSY, "busy while moving")
	world.force_step(a, TDir.RIGHT, TMotion.WALK)
	check_eq(a.previous_cell, Vector2i(1, 0), "force_step completes pending step first")
	check_eq(a.cell, Vector2i(2, 0), "second forced step")
	check(not world.occupants(Vector2i(0, 0)).has(a), "snapped origin freed")
	var entered: Array[Vector2i] = []
	world.cell_entered.connect(func(_actor: TActor, cell: Vector2i, _behavior: int) -> void:
		entered.append(cell))
	TCoreFixtures.run_until_idle(world, a)
	world.try_step(a, TDir.RIGHT, TMotion.WALK)
	check_eq(entered, [Vector2i(3, 0)] as Array[Vector2i], "cell_entered hook")


func _test_move_resolver() -> void:
	var world: TWorld = _world(["...."])
	var a: TActor = TActor.new(Vector2i(0, 0))
	world.add_actor(a)
	var custom: int = TCollision.CUSTOM_START + 1
	var resolver: Callable = func(_w: TWorld, _actor: TActor, _dir: int, dest: Vector2i, flags: int) -> int:
		return custom if dest == Vector2i(1, 0) else flags
	world.register_move_resolver(resolver)
	check_eq(world.resolve_move(a, TDir.RIGHT), custom, "module resolver result")
	world.unregister_move_resolver(resolver)
	check_eq(world.resolve_move(a, TDir.RIGHT), TCollision.NONE, "resolver removed")


func _test_remove_and_interact() -> void:
	var world: TWorld = _world(["...."])
	var a: TActor = TActor.new(Vector2i(0, 0), TDir.RIGHT)
	var b: TActor = TActor.new(Vector2i(1, 0))
	world.add_actor(a)
	world.add_actor(b)
	var hits: Array = []
	world.interacted.connect(func(_actor: TActor, target: TActor, cell: Vector2i) -> void:
		hits.append([target, cell]))
	check_eq(world.interact(a), b, "interact finds actor in front")
	check_eq(hits.size(), 1, "interacted emitted")
	world.remove_actor(b.id)
	check_eq(world.get_actor(b.id), null, "actor removed")
	check(world.occupants(Vector2i(1, 0)).is_empty(), "occupancy cleared")
	check_eq(world.interact(a), null, "nothing in front")
	check_eq(world.check_move(a, TDir.RIGHT), TCollision.NONE, "free after removal")


func _test_non_solid_interact() -> void:
	var world: TWorld = _world(["...."])
	var a: TActor = TActor.new(Vector2i(0, 0), TDir.RIGHT)
	var post: TActor = TActor.new(Vector2i(1, 0))
	post.solid = false
	world.add_actor(a)
	world.add_actor(post)
	check_eq(world.actor_at(Vector2i(1, 0)), post, "actor_at finds non-solid actor")
	check_eq(world.interact(a), post, "interact finds non-solid actor")
	check_eq(world.check_move(a, TDir.RIGHT), TCollision.NONE, "non-solid actor does not block")
	world.try_step(a, TDir.RIGHT, TMotion.WALK)
	TCoreFixtures.run_until_idle(world, a)
	check_eq(a.cell, Vector2i(1, 0), "walked onto non-solid actor")
	world.try_step(post, TDir.RIGHT, TMotion.WALK)
	TCoreFixtures.run_until_idle(world, post)
	check(not world.occupants(Vector2i(1, 0)).has(post), "non-solid origin freed")
	check(world.occupants(Vector2i(2, 0)).has(post), "non-solid occupancy follows steps")
	world.remove_actor(post.id)
	check(world.occupants(Vector2i(2, 0)).is_empty(), "non-solid occupancy cleared on removal")
