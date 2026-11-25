class_name TNpcController
extends TController
## Data-driven NPC movement. `kind` picks the pattern, `directions` holds the allowed directions
## (look around, wander), the starting direction (back and forth) or the route. Randomness comes
## from a seeded linear congruential generator, so equal seeds give equal behavior on every peer.

const FACE := 0
const LOOK_AROUND := 1
const WANDER := 2
const BACK_AND_FORTH := 3
const ROTATE := 4
const ROUTE := 5

const DEFAULT_DELAYS: PackedInt32Array = [32, 64, 96, 128]
const ALL_DIRECTIONS: PackedInt32Array = [TDir.DOWN, TDir.UP, TDir.LEFT, TDir.RIGHT]

var kind: int = FACE
var directions: PackedInt32Array = ALL_DIRECTIONS
var speed: int = TMotion.WALK
var delays: PackedInt32Array = DEFAULT_DELAYS
var rotate_delay: int = 48
var clockwise: bool = true
var route_loop: bool = true
var rng_state: int = 0
var route_index: int = 0
var reversed: bool = false

var _timer: int = 0


func _init(p_kind: int = FACE, p_seed: int = 0, p_directions: PackedInt32Array = ALL_DIRECTIONS) -> void:
	kind = p_kind
	rng_state = p_seed & 0xFFFFFFFF
	directions = p_directions


func random() -> int:
	rng_state = (rng_state * 1103515245 + 24691) & 0xFFFFFFFF
	return rng_state >> 16


func reset() -> void:
	_timer = 0
	route_index = 0
	reversed = false


func update(world: TWorld, actor: TActor) -> void:
	if actor.is_moving():
		return
	match kind:
		LOOK_AROUND:
			if _wait_delay():
				var d: int = _random_direction()
				if TDir.is_valid(d):
					world.face(actor, d)
		WANDER:
			if _wait_delay():
				var d: int = _random_direction()
				if TDir.is_valid(d):
					world.face(actor, d)
					world.try_step(actor, d, speed)
		BACK_AND_FORTH:
			_back_and_forth(world, actor)
		ROTATE:
			if _timer <= 0:
				_timer = rotate_delay
			_timer -= 1
			if _timer == 0:
				var turn: int = TDir.clockwise(actor.facing) if clockwise else TDir.counterclockwise(actor.facing)
				world.face(actor, turn)
		ROUTE:
			_route(world, actor)


func _wait_delay() -> bool:
	if _timer <= 0:
		_timer = delays[random() % delays.size()] if not delays.is_empty() else 1
	_timer -= 1
	return _timer == 0


func _random_direction() -> int:
	if directions.is_empty():
		return TDir.NONE
	return directions[random() % directions.size()]


func _back_and_forth(world: TWorld, actor: TActor) -> void:
	var start: int = directions[0] if not directions.is_empty() else actor.facing
	if reversed and actor.cell == actor.home_cell:
		reversed = false
	var d: int = TDir.opposite(start) if reversed else start
	var flags: int = world.check_move(actor, d)
	if flags & TCollision.OUT_OF_RANGE:
		reversed = not reversed
		d = TDir.opposite(d)
		flags = world.check_move(actor, d)
	if flags != TCollision.NONE:
		world.force_step(actor, d, TMotion.IN_PLACE)
	else:
		world.force_step(actor, d, speed)


func _route(world: TWorld, actor: TActor) -> void:
	if directions.is_empty():
		return
	if route_index >= directions.size():
		if not route_loop:
			return
		route_index = 0
	var d: int = directions[route_index]
	if not TDir.is_valid(d):
		route_index += 1
		return
	var flags: int = world.check_move(actor, d)
	if flags == TCollision.NONE:
		world.force_step(actor, d, speed)
		route_index += 1
	else:
		world.face(actor, d)
