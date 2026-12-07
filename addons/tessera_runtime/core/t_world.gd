class_name TWorld
extends RefCounted
## One map's grid and its actors, advanced in fixed 60 Hz ticks. Collision checks return TCollision
## flags; steps update an O(1) occupancy Dictionary when they start and end.

signal step_started(actor: TActor, from_cell: Vector2i, dir: int, speed: int)
signal step_finished(actor: TActor)
signal bumped(actor: TActor, dir: int, flags: int)
signal turned(actor: TActor, dir: int)
signal cell_entered(actor: TActor, cell: Vector2i, behavior: int)
signal interacted(actor: TActor, target: TActor, cell: Vector2i)
signal actor_added(actor: TActor)
signal actor_removed(actor: TActor)

const PLAYERS_PASS_THROUGH_SETTING: String = "tessera/multiplayer/players_pass_through"

var grid: TMapGrid
var motion_table: TMotion
@warning_ignore("shadowed_global_identifier")
var seed: int = 0
var frame: int = 0
var players_pass_through: bool = true
## While on, only the players' actors are updated: the others (people, wild Pokémon) do not decide
## anything new, a step already started ends. Set by the map from `TGameScreens.field_paused`.
var others_paused: bool = false

var _actors: Array[TActor] = []
var _by_id: Dictionary[int, TActor] = {}
var _occupancy: Dictionary[Vector2i, Array] = {}
var _next_id: int = 1
var _ticking: bool = false
var _pending_removals: Array[int] = []
var _move_resolvers: Array[Callable] = []
var _landing_reservations: Array[TActor] = []
var _talks: TTalk


func _init(p_grid: TMapGrid = null, p_seed: int = 0) -> void:
	grid = p_grid if p_grid != null else TMapGrid.new()
	motion_table = TMotion.for_tile_size(grid.tile_size)
	seed = p_seed


static func project_players_pass_through() -> bool:
	return bool(ProjectSettings.get_setting(PLAYERS_PASS_THROUGH_SETTING, true))


func passes_through(actor: TActor, other: TActor) -> bool:
	if actor.ghost or other.ghost:
		return true
	if other.follower and (actor.is_player or actor.follower):
		return true
	return players_pass_through and actor.is_player and other.is_player


static func elevations_compatible(a: int, b: int) -> bool:
	if a == TMapGrid.ELEVATION_TRANSITION or b == TMapGrid.ELEVATION_TRANSITION:
		return true
	return a == b


func is_elevation_mismatch(elevation: int, cell: Vector2i) -> bool:
	if elevation == TMapGrid.ELEVATION_TRANSITION:
		return false
	var map_elevation: int = grid.elevation_at(cell)
	if map_elevation == TMapGrid.ELEVATION_TRANSITION or map_elevation == TMapGrid.ELEVATION_MULTI_LEVEL:
		return false
	return map_elevation != elevation


func add_actor(actor: TActor) -> TActor:
	if actor.id <= 0:
		while _by_id.has(_next_id):
			_next_id += 1
		actor.id = _next_id
		_next_id += 1
	elif _by_id.has(actor.id):
		push_error("TWorld: actor id %d already exists" % actor.id)
		return null
	actor.removed = false
	actor.motion = -1
	actor.previous_cell = actor.cell
	actor.pixel = grid.cell_to_pixel(actor.cell)
	actor.jump_offset = 0
	if actor.elevation < 0:
		var e: int = grid.elevation_at(actor.cell)
		actor.elevation = TMapGrid.ELEVATION_DEFAULT if e == TMapGrid.ELEVATION_MULTI_LEVEL else e
	_update_elevation(actor)
	if actor.draw_elevation == TMapGrid.ELEVATION_DEFAULT and actor.elevation != TMapGrid.ELEVATION_TRANSITION:
		actor.draw_elevation = actor.elevation
	_actors.append(actor)
	_by_id[actor.id] = actor
	_occupy(actor, actor.cell)
	for c: TActorComponent in actor.components:
		c.on_added(self, actor)
	actor_added.emit(actor)
	return actor


func remove_actor(id: int) -> void:
	var actor: TActor = _by_id.get(id)
	if actor == null:
		return
	if _ticking:
		if not actor.removed:
			actor.removed = true
			_pending_removals.append(id)
		return
	actor.removed = true
	_vacate(actor, actor.cell, actor.cell, actor.cell, true)
	_vacate(actor, actor.previous_cell, actor.previous_cell, actor.previous_cell, true)
	actor.motion = -1
	_landing_reservations.erase(actor)
	_actors.erase(actor)
	_by_id.erase(id)
	actor_removed.emit(actor)


func get_actor(id: int) -> TActor:
	return _by_id.get(id)


func get_actors() -> Array[TActor]:
	return _actors


func order_after(actor: TActor, leader: TActor) -> void:
	var index: int = _actors.find(actor)
	if index < 0 or not _actors.has(leader) or actor == leader:
		return
	_actors.remove_at(index)
	_actors.insert(_actors.find(leader) + 1, actor)


func actor_count() -> int:
	return _actors.size()


func occupants(cell: Vector2i) -> Array:
	return _occupancy.get(cell, [])


func actor_at(cell: Vector2i, elevation: int = -1, ignore: TActor = null) -> TActor:
	var list: Variant = _occupancy.get(cell)
	if list == null:
		return null
	var player: TActor = null
	for other: TActor in list:
		if other == ignore or not other.footprint_has(other.cell, cell):
			continue
		if elevation >= 0 and not elevations_compatible(elevation, other.elevation):
			continue
		if not other.is_player:
			return other
		if player == null:
			player = other
	return player


func place_actor(actor: TActor, cell: Vector2i, facing: int = TDir.NONE) -> void:
	_vacate(actor, actor.cell, actor.cell, actor.cell, true)
	_vacate(actor, actor.previous_cell, actor.previous_cell, actor.previous_cell, true)
	actor.motion = -1
	_landing_reservations.erase(actor)
	actor.jump_offset = 0
	actor.cell = cell
	actor.previous_cell = cell
	actor.pixel = grid.cell_to_pixel(cell)
	if TDir.is_valid(facing):
		actor.facing = facing
		actor.movement_dir = facing
	_occupy(actor, cell)
	_update_elevation(actor)


func is_outside_walk_area(actor: TActor, cell: Vector2i) -> bool:
	if actor.walk_area.x >= 0 and absi(cell.x - actor.home_cell.x) > actor.walk_area.x:
		return true
	if actor.walk_area.y >= 0 and absi(cell.y - actor.home_cell.y) > actor.walk_area.y:
		return true
	return false


func check_move(actor: TActor, dir: int) -> int:
	return check_cell(actor, actor.cell + TDir.vector(dir), dir)


func check_cell(actor: TActor, dest: Vector2i, dir: int) -> int:
	var result: int = TCollision.NONE
	if is_outside_walk_area(actor, dest):
		result |= TCollision.OUT_OF_RANGE
	var water_to_land: bool = false
	for dy: int in actor.size.y:
		for dx: int in actor.size.x:
			var c: Vector2i = Vector2i(dest.x + dx, dest.y - dy)
			if not grid.is_inside(c):
				result |= TCollision.BLOCKED | TCollision.OUT_OF_BOUNDS
				continue
			if grid.is_blocked(c):
				result |= TCollision.BLOCKED
				continue
			var f: int = grid.behavior_flags_at(c)
			if f & (TBehavior.F_LEDGE | TBehavior.F_COUNTER):
				result |= TCollision.BLOCKED
			if f & TBehavior.F_WATER:
				if not actor.swimming and grid.elevation_at(c) != TMapGrid.ELEVATION_MULTI_LEVEL:
					result |= TCollision.BLOCKED
			elif actor.swimming:
				water_to_land = true
	if TBehavior.blocks_exit(grid.behavior_at(actor.cell), dir) or TBehavior.blocks_enter(grid.behavior_at(dest), dir):
		result |= TCollision.BLOCKED
	if water_to_land or is_elevation_mismatch(actor.elevation, dest):
		result |= TCollision.HEIGHT
	if _actor_collides(actor, dest):
		result |= TCollision.ACTOR
	return result


func can_enter_water_at(actor: TActor, dest: Vector2i) -> bool:
	return not is_elevation_mismatch(actor.elevation, dest) or actor.elevation == TMapGrid.ELEVATION_DEFAULT


func can_land_at(actor: TActor, dest: Vector2i) -> bool:
	return not is_elevation_mismatch(actor.elevation, dest) or grid.elevation_at(dest) == TMapGrid.ELEVATION_DEFAULT


func register_move_resolver(resolver: Callable) -> void:
	if not _move_resolvers.has(resolver):
		_move_resolvers.append(resolver)


func unregister_move_resolver(resolver: Callable) -> void:
	_move_resolvers.erase(resolver)


func resolve_move(actor: TActor, dir: int) -> int:
	var dest: Vector2i = actor.cell + TDir.vector(dir)
	var flags: int = check_cell(actor, dest, dir)
	for resolver: Callable in _move_resolvers:
		var r: int = resolver.call(self, actor, dir, dest, flags)
		if r != flags:
			return r
	if not actor.swimming and TBehavior.ledge_dir(grid.behavior_at(dest)) == dir:
		var landing_flags: int = _landing_flags(actor, dest + TDir.vector(dir), dir)
		return TCollision.LEDGE_JUMP if landing_flags == TCollision.NONE else landing_flags
	if actor.swimming and flags == TCollision.HEIGHT and not grid.is_water(dest) and can_land_at(actor, dest):
		if _actor_collides_at(actor, dest, _level_at(actor, dest)):
			return flags | TCollision.ACTOR
		return TCollision.LEAVE_WATER
	return flags


func check_step(actor: TActor, dir: int, speed: int) -> int:
	if actor.is_moving():
		return TCollision.BUSY
	if not TMotion.is_valid(speed) or not TDir.is_valid(dir):
		return TCollision.BLOCKED
	if TMotion.is_in_place(speed):
		return TCollision.NONE
	var r: int = resolve_move(actor, dir)
	match speed:
		TMotion.JUMP_FAR:
			if r == TCollision.LEDGE_JUMP:
				return TCollision.NONE
		TMotion.HOP:
			if r == TCollision.LEAVE_WATER:
				return TCollision.NONE
			var dest: Vector2i = actor.cell + TDir.vector(dir)
			if not actor.swimming and grid.is_water(dest):
				actor.swimming = true
				var swim_flags: int = check_cell(actor, dest, dir)
				actor.swimming = false
				if swim_flags & TCollision.HEIGHT and can_enter_water_at(actor, dest):
					swim_flags &= ~TCollision.HEIGHT
					if _actor_collides_at(actor, dest, _level_at(actor, dest)):
						swim_flags |= TCollision.ACTOR
				return swim_flags
		_:
			if not TCollision.is_special(r):
				return r
	if TCollision.is_special(r) or r == TCollision.NONE:
		return TCollision.BLOCKED
	return r


func try_step(actor: TActor, dir: int, speed: int) -> int:
	var r: int = check_step(actor, dir, speed)
	if r == TCollision.NONE:
		force_step(actor, dir, speed)
	return r


func force_step(actor: TActor, dir: int, speed: int) -> void:
	if not TMotion.is_valid(speed) or not TDir.is_valid(dir):
		return
	if actor.is_moving():
		_complete_motion(actor, false)
	var from: Vector2i = actor.cell
	var v: Vector2i = TDir.vector(dir)
	actor.facing = dir
	actor.movement_dir = dir
	actor.motion = speed
	actor.motion_frame = 0
	actor.motion_dir = dir
	actor.motion_from = from
	actor.motion_to = from + v * TMotion.cells(speed)
	actor.motion_rate = step_rate(actor, from, actor.motion_to, speed)
	actor.motion_carry = 0.0
	actor.origin_pixel = grid.cell_to_pixel(from)
	actor.pixel = actor.origin_pixel
	actor.jump_offset = 0
	actor.step_count += 1
	if speed == TMotion.HOP:
		actor.swimming = grid.is_water(actor.motion_to)
	if TMotion.halfway(speed) > 0 and not _landing_reservations.has(actor):
		_landing_reservations.append(actor)
	var start: int = TMotion.start_cells(speed)
	if start > 0:
		_shift(actor, from + v * start)
	for c: TActorComponent in actor.components:
		c.on_step_started(self, actor, from, dir, speed)
	step_started.emit(actor, from, dir, speed)


## How many frames of a step from `from` to `to` are walked per tick: the slower of the two cells'
## soft grounds (`TSoftGrounds.speed_factor`), 1 elsewhere. Only walking and running are slowed, not
## jumps, steps in place nor swimming.
func step_rate(actor: TActor, from: Vector2i, to: Vector2i, speed: int) -> float:
	if grid == null or actor.swimming or not TMotion.is_walk(speed) or TMotion.is_in_place(speed):
		return 1.0
	return minf(TSoftGrounds.speed_factor(grid.behavior_at(from)), TSoftGrounds.speed_factor(grid.behavior_at(to)))


func face(actor: TActor, dir: int) -> void:
	if not TDir.is_valid(dir):
		return
	actor.movement_dir = dir
	if actor.facing != dir:
		actor.facing = dir
		turned.emit(actor, dir)


func bump(actor: TActor, dir: int, flags: int, speed: int = TMotion.IN_PLACE_SLOW) -> void:
	force_step(actor, dir, speed)
	bumped.emit(actor, dir, flags)


func cancel_motion(actor: TActor) -> void:
	if actor.is_moving():
		_complete_motion(actor, true)


func interaction_cell(actor: TActor) -> Vector2i:
	var cell: Vector2i = actor.front_cell()
	if grid.behavior_flags_at(cell) & TBehavior.F_COUNTER:
		cell += TDir.vector(actor.facing)
	return cell


func find_interaction_target(actor: TActor) -> TActor:
	return actor_at(interaction_cell(actor), actor.elevation, actor)


func interact(actor: TActor) -> TActor:
	var cell: Vector2i = interaction_cell(actor)
	var target: TActor = actor_at(cell, actor.elevation, actor)
	interacted.emit(actor, target, cell)
	return target


func get_talks() -> TTalk:
	if _talks == null:
		_talks = TTalk.new(self)
	return _talks


func tick() -> void:
	frame += 1
	_ticking = true
	var i: int = 0
	while i < _actors.size():
		var actor: TActor = _actors[i]
		i += 1
		if actor.removed:
			continue
		var frozen: bool = others_paused and not actor.is_player
		if actor.controller != null and not actor.controller.paused and not frozen:
			actor.controller.update(self, actor)
		if not frozen:
			for c: TActorComponent in actor.components:
				c.tick(self, actor)
		if actor.motion >= 0:
			_advance(actor)
	_ticking = false
	if not _pending_removals.is_empty():
		for id: int in _pending_removals:
			var actor: TActor = _by_id.get(id)
			if actor != null:
				actor.removed = false
				remove_actor(id)
		_pending_removals.clear()


func _advance(actor: TActor) -> void:
	if actor.motion_rate < 1.0:
		actor.motion_carry += actor.motion_rate
		if actor.motion_carry < 1.0:
			return
		actor.motion_carry -= 1.0
	var m: int = actor.motion
	var f: int = actor.motion_frame
	var offsets: PackedInt32Array = motion_table.offsets[m]
	var arc: PackedInt32Array = motion_table.arcs[m]
	var v: Vector2i = TDir.vector(actor.motion_dir)
	actor.pixel = actor.origin_pixel + v * offsets[f]
	actor.jump_offset = arc[f] if f < arc.size() else 0
	f += 1
	actor.motion_frame = f
	var half: int = TMotion.halfway(m)
	if half > 0 and f == half:
		_shift(actor, actor.cell + v)
	if f >= offsets.size():
		_finish(actor)


func _complete_motion(actor: TActor, emit: bool) -> void:
	if actor.cell != actor.motion_to:
		_shift(actor, actor.motion_to)
	if emit:
		_finish(actor)
	else:
		actor.motion = -1
		actor.jump_offset = 0
		_shift_still(actor)
		actor.pixel = grid.cell_to_pixel(actor.cell)


func _finish(actor: TActor) -> void:
	actor.motion = -1
	actor.jump_offset = 0
	_shift_still(actor)
	actor.pixel = grid.cell_to_pixel(actor.cell)
	if actor.controller != null:
		actor.controller.on_step_finished(self, actor)
	for c: TActorComponent in actor.components:
		c.on_step_finished(self, actor)
	step_finished.emit(actor)


func _shift(actor: TActor, new_cell: Vector2i) -> void:
	var old_previous: Vector2i = actor.previous_cell
	actor.previous_cell = actor.cell
	actor.cell = new_cell
	_occupy(actor, new_cell)
	_vacate(actor, old_previous, actor.previous_cell, actor.cell, false)
	if new_cell == actor.motion_to and not _landing_reservations.is_empty():
		_landing_reservations.erase(actor)
	_update_elevation(actor)
	cell_entered.emit(actor, new_cell, grid.behavior_at(new_cell))


func _shift_still(actor: TActor) -> void:
	var old_previous: Vector2i = actor.previous_cell
	actor.previous_cell = actor.cell
	_vacate(actor, old_previous, actor.cell, actor.cell, false)
	_update_elevation(actor)


func _update_elevation(actor: TActor) -> void:
	var current: int = grid.elevation_at(actor.cell)
	var previous: int = grid.elevation_at(actor.previous_cell)
	if current == TMapGrid.ELEVATION_MULTI_LEVEL or previous == TMapGrid.ELEVATION_MULTI_LEVEL:
		return
	actor.elevation = current
	if current != TMapGrid.ELEVATION_TRANSITION:
		actor.draw_elevation = current


func jumper_landing_at(cell: Vector2i, elevation: int = -1, ignore: TActor = null) -> TActor:
	for other: TActor in _landing_reservations:
		if other == ignore or not other.is_moving() or other.cell == other.motion_to:
			continue
		if not other.footprint_has(other.motion_to, cell):
			continue
		if elevation < 0 or elevations_compatible(elevation, other.elevation) \
				or elevations_compatible(elevation, grid.elevation_at(other.motion_to)):
			return other
	return null


func _actor_collides(actor: TActor, dest: Vector2i) -> bool:
	for dy: int in actor.size.y:
		for dx: int in actor.size.x:
			var c: Vector2i = Vector2i(dest.x + dx, dest.y - dy)
			var list: Variant = _occupancy.get(c)
			if list != null:
				for other: TActor in list:
					if other != actor and other.solid and elevations_compatible(actor.elevation, other.elevation) \
							and not passes_through(actor, other):
						return true
			if not _landing_reservations.is_empty() and _landing_reserved(actor, c):
				return true
	return false


func _actor_collides_at(actor: TActor, dest: Vector2i, elevation: int) -> bool:
	var own: int = actor.elevation
	actor.elevation = elevation
	var hit: bool = _actor_collides(actor, dest)
	actor.elevation = own
	return hit


func _level_at(actor: TActor, cell: Vector2i) -> int:
	var e: int = grid.elevation_at(cell)
	return actor.elevation if e == TMapGrid.ELEVATION_MULTI_LEVEL else e


func _landing_reserved(actor: TActor, c: Vector2i) -> bool:
	for other: TActor in _landing_reservations:
		if other == actor or not other.is_moving() or other.cell == other.motion_to:
			continue
		if passes_through(actor, other) or not other.footprint_has(other.motion_to, c):
			continue
		if elevations_compatible(actor.elevation, other.elevation) \
				or elevations_compatible(actor.elevation, grid.elevation_at(other.motion_to)):
			return other.solid
	return false


func _landing_flags(actor: TActor, landing: Vector2i, dir: int) -> int:
	var flags: int = check_cell(actor, landing, dir)
	return flags & (TCollision.BLOCKED | TCollision.OUT_OF_BOUNDS | TCollision.ACTOR)


func _occupy(actor: TActor, anchor: Vector2i) -> void:
	for dy: int in actor.size.y:
		for dx: int in actor.size.x:
			var c: Vector2i = Vector2i(anchor.x + dx, anchor.y - dy)
			var list: Variant = _occupancy.get(c)
			if list == null:
				var fresh: Array = [actor]
				_occupancy[c] = fresh
			elif not (list as Array).has(actor):
				(list as Array).append(actor)


func _vacate(actor: TActor, anchor: Vector2i, keep_a: Vector2i, keep_b: Vector2i, force: bool) -> void:
	for dy: int in actor.size.y:
		for dx: int in actor.size.x:
			var c: Vector2i = Vector2i(anchor.x + dx, anchor.y - dy)
			if not force and (actor.footprint_has(keep_a, c) or actor.footprint_has(keep_b, c)):
				continue
			var list: Variant = _occupancy.get(c)
			if list != null:
				(list as Array).erase(actor)
