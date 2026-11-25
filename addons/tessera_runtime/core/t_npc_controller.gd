class_name TNpcController
extends TController
## NPC movement modeled on the BW2 grid move codes: look around, wander, face one way, spin, swing,
## pace back and forth and patrol a route, plus a free list of steps (ROUTE). Every pattern but
## ROUTE decides once every two ticks, at BW2's 30 Hz field rate, so BW2's frame counts apply
## unchanged and a BW2 8-frame walk is a 16-tick WALK. Randomness is BW2's 64-bit linear
## congruential generator with one stream per controller, seeded by the caller, so equal seeds
## give equal movement on every peer. `from_move_code` builds the controller of a BW2 move code id.

const FACE: int = 0
const LOOK_AROUND: int = 1
const WANDER: int = 2
const BACK_AND_FORTH: int = 3
const ROTATE: int = 4
const ROUTE: int = 5
const SWING: int = 6
const PATROL: int = 7
const FIXED_DIR: int = 8

const SET_TURN_ALL: int = 0
const SET_TURN_LAST: int = 10
const SET_WALK_ALL: int = 11
const SET_WALK_UP_DOWN: int = 12
const SET_WALK_LEFT_RIGHT: int = 13
const SET_PATROL_FIRST: int = 14
const SET_LOOP_FIRST: int = 30
const SET_PATROL_LAST: int = 37
const SET_COUNT: int = 38

const ALL_DIRECTIONS: PackedInt32Array = [TDir.UP, TDir.DOWN, TDir.LEFT, TDir.RIGHT]
const WAIT_TIMES: PackedInt32Array = [16, 32, 48, 64]
const SPIN_INTERVAL: int = 24
const PATROL_LIMIT: int = 2
const FIELD_TICKS: int = 2

const DIR_SETS: PackedInt32Array = [
	2, 1, 3, 4, 2, 3, 0, 0, 2, 4, 0, 0, 1, 3, 0, 0, 1, 4, 0, 0, 2, 1, 3, 0, 2, 1, 4, 0, 2, 3, 4, 0,
	1, 3, 4, 0, 2, 1, 0, 0, 3, 4, 0, 0, 2, 1, 3, 4, 2, 1, 0, 0, 3, 4, 0, 0, 2, 4, 3, 1, 4, 3, 1, 2,
	1, 2, 4, 3, 3, 1, 2, 4, 3, 4, 1, 2, 3, 4, 1, 2, 1, 2, 3, 4, 4, 1, 2, 3, 3, 2, 1, 4, 2, 1, 4, 3,
	4, 3, 2, 1, 1, 4, 3, 2, 4, 2, 1, 3, 2, 1, 3, 4, 3, 4, 2, 1, 1, 3, 4, 2, 2, 3, 1, 4, 1, 4, 2, 3,
	3, 1, 4, 2, 4, 2, 3, 1, 2, 4, 1, 3, 1, 3, 2, 4, 3, 2, 4, 1, 4, 1, 3, 2,
]
const PATROL_AXIS: PackedInt32Array = [0, 0, 1, 1, 0, 0, 1, 1, 1, 1, 0, 0, 1, 1, 0, 0, 1, 1, 0, 0, 1, 1, 0, 0]

const MOVE_CODE_COUNT: int = 68
const MOVE_CODE_WALK_RANDOM_LEFT_RIGHT_BUMP: int = 67
const _CODE_KINDS: PackedInt32Array = [
	0, 0, 1, 2, 2, 2, 1, 1, 1, 1, 1, 1, 1, 1, 8, 8, 8, 8, 4, 4, 3, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7,
	7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 1, 1, -1, -1, 6, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
	-1, -1, -1, -1, -1, -1, -1, 2,
]
const _CODE_PARAMS: PackedInt32Array = [
	0, 0, 0, 11, 12, 13, 1, 2, 3, 4, 5, 6, 7, 8, 2, 1, 3, 4, 0, 1, 0, 14, 15, 16, 17, 18, 19, 20,
	21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 9, 10, 0, 0, 0, 0, 0, 0, 0,
	0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 13,
]

const _RNG_MUL_HI: int = 0x5D588B65
const _RNG_MUL_LO: int = 0x6C078965
const _RNG_ADD: int = 0x269EC3
const _U32: int = 0xFFFFFFFF

const _WANDER_FACE: int = 0
const _WANDER_WAIT_FACE: int = 1
const _WANDER_WAIT: int = 2
const _WANDER_WAIT_WALK: int = 3

var kind: int = FACE
var directions: PackedInt32Array = PackedInt32Array()
var speed: int = TMotion.WALK
var clockwise: bool = true
var bump: bool = false
var patrol_set: int = SET_PATROL_FIRST
var route_loop: bool = true
var route_index: int = 0
var rng_lo: int = 0
var rng_hi: int = 0

var _started: bool = false
var _state: int = 0
var _timer: int = 0
var _count: int = 0
var _flip: bool = false
var _dir_index: int = 0
var _turn_clockwise: bool = true
var _default_dir: int = TDir.DOWN


func _init(p_kind: int = FACE, p_seed: int = 0, p_directions: PackedInt32Array = PackedInt32Array()) -> void:
	kind = p_kind
	seed_random(p_seed)
	directions = p_directions
	if directions.is_empty():
		if kind == LOOK_AROUND:
			directions = set_directions(SET_TURN_ALL)
		elif kind == WANDER:
			directions = set_directions(SET_WALK_ALL)


## The controller of an actor's movement settings (TesseraActor and TesseraActor3D share them): `kind`
## is FACE to ROUTE ... PATROL, `directions` a Down/Up/Left/Right mask, `route` letters U, D, L, R.
static func from_settings(kind: int, p_seed: int, facing: int, directions: int, bump: bool, route: String,
		clockwise: bool, patrol: int, speed: int) -> TNpcController:
	var steps: PackedInt32Array = PackedInt32Array()
	for i: int in route.length():
		var d: int = TDir.from_letter(route[i])
		if d != TDir.NONE:
			steps.append(d)
	var c: TNpcController = null
	match kind:
		LOOK_AROUND:
			c = TNpcController.new(LOOK_AROUND, p_seed, directions_for_mask(directions, false))
		WANDER:
			c = TNpcController.new(WANDER, p_seed, directions_for_mask(directions, true))
			c.bump = bump
		BACK_AND_FORTH:
			c = TNpcController.new(BACK_AND_FORTH, p_seed, PackedInt32Array([steps[0] if not steps.is_empty() else facing]))
		ROTATE:
			c = TNpcController.new(ROTATE, p_seed)
			c.clockwise = clockwise
		ROUTE:
			c = TNpcController.new(ROUTE, p_seed, steps)
		SWING:
			c = TNpcController.new(SWING, p_seed)
		PATROL:
			c = TNpcController.new(PATROL, p_seed)
			c.patrol_set = patrol
	if c != null:
		c.speed = speed
	return c


static func from_move_code(code: int, p_seed: int = 0) -> TNpcController:
	if code < 0 or code >= MOVE_CODE_COUNT or _CODE_KINDS[code] < 0:
		return null
	var k: int = _CODE_KINDS[code]
	var param: int = _CODE_PARAMS[code]
	var c: TNpcController = TNpcController.new(k, p_seed)
	match k:
		LOOK_AROUND, WANDER:
			c.directions = set_directions(param)
		FIXED_DIR:
			c.directions = PackedInt32Array([param])
		ROTATE:
			c.clockwise = param == 1
		PATROL:
			c.patrol_set = param
	c.bump = code == MOVE_CODE_WALK_RANDOM_LEFT_RIGHT_BUMP
	return c


static func set_directions(index: int) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	if index < 0 or index >= SET_COUNT:
		return out
	for i: int in 4:
		var d: int = DIR_SETS[index * 4 + i]
		if d != TDir.NONE:
			out.append(d)
	return out


static func set_mask(index: int) -> int:
	var mask: int = 0
	for d: int in set_directions(index):
		mask |= 1 << (d - 1)
	return mask


static func set_for_mask(mask: int, walking: bool) -> int:
	if walking:
		for i: int in range(SET_WALK_ALL, SET_WALK_LEFT_RIGHT + 1):
			if set_mask(i) == mask:
				return i
	for i: int in range(SET_TURN_ALL, SET_TURN_LAST + 1):
		if set_mask(i) == mask:
			return i
	return -1


static func directions_for_mask(mask: int, walking: bool) -> PackedInt32Array:
	var index: int = set_for_mask(mask, walking)
	if index >= 0:
		return set_directions(index)
	var out: PackedInt32Array = PackedInt32Array()
	for d: int in range(TDir.DOWN, TDir.RIGHT + 1):
		if mask & (1 << (d - 1)):
			out.append(d)
	return out


static func patrol_axis(index: int) -> int:
	if index < SET_PATROL_FIRST or index > SET_PATROL_LAST:
		return 0
	return PATROL_AXIS[index - SET_PATROL_FIRST]


func seed_random(p_seed: int) -> void:
	rng_lo = p_seed & _U32
	rng_hi = (p_seed >> 32) & _U32


func random(max_value: int = 0) -> int:
	var a0: int = rng_lo & 0xFFFF
	var a1: int = rng_lo >> 16
	var b0: int = _RNG_MUL_LO & 0xFFFF
	var b1: int = _RNG_MUL_LO >> 16
	var mid: int = a0 * b1 + a1 * b0
	var low: int = a0 * b0 + ((mid & 0xFFFF) << 16)
	var high: int = a1 * b1 + (mid >> 16) + (low >> 32)
	var cross: int = (_mul32(rng_hi, _RNG_MUL_LO) + _mul32(rng_lo, _RNG_MUL_HI)) & _U32
	low = (low & _U32) + _RNG_ADD
	rng_hi = (high + cross + (low >> 32)) & _U32
	rng_lo = low & _U32
	if max_value <= 0:
		return rng_hi
	return (rng_hi * max_value) >> 32


func reset() -> void:
	_started = false
	_state = 0
	_timer = 0
	_count = 0
	_flip = false
	_dir_index = 0
	route_index = 0


func update(world: TWorld, actor: TActor) -> void:
	if kind == FACE or actor.is_moving():
		return
	if kind == ROUTE:
		_route(world, actor)
		return
	if world.frame % FIELD_TICKS != 1:
		return
	if not _started:
		_start(actor)
	match kind:
		LOOK_AROUND:
			_look_around(world, actor)
		WANDER:
			_wander(world, actor)
		FIXED_DIR:
			if _state == 0:
				world.face(actor, _default_dir)
				_state = 1
		ROTATE:
			_spin(world, actor, false)
		SWING:
			_spin(world, actor, true)
		BACK_AND_FORTH:
			_back_and_forth(world, actor)
		PATROL:
			_patrol(world, actor)


func _start(actor: TActor) -> void:
	_started = true
	_state = 0
	_count = 0
	_flip = false
	_dir_index = 0
	_turn_clockwise = clockwise if kind == ROTATE else true
	_default_dir = actor.facing
	if (kind == BACK_AND_FORTH or kind == FIXED_DIR) and not directions.is_empty() and TDir.is_valid(directions[0]):
		_default_dir = directions[0]
	if kind == LOOK_AROUND:
		_timer = _random_wait()
	elif kind == WANDER:
		_state = _WANDER_FACE


func _random_wait() -> int:
	return WAIT_TIMES[random(WAIT_TIMES.size())]


func _random_direction() -> int:
	if directions.is_empty():
		return TDir.NONE
	return directions[random(directions.size())]


func _in_place(motion: int) -> int:
	match motion:
		TMotion.WALK_SLOW:
			return TMotion.IN_PLACE_SLOW
		TMotion.RUN, TMotion.FAST:
			return TMotion.IN_PLACE_FAST
	return TMotion.IN_PLACE


func _look_around(world: TWorld, actor: TActor) -> void:
	_timer -= 1
	if _timer > 0:
		return
	_timer = _random_wait()
	world.face(actor, _random_direction())


func _wander(world: TWorld, actor: TActor) -> void:
	match _state:
		_WANDER_FACE, _WANDER_WAIT_WALK:
			_state = _WANDER_WAIT_FACE
		_WANDER_WAIT_FACE:
			_timer = _random_wait() - 1
			_state = _WANDER_WAIT
			if _timer == 0:
				_wander_walk(world, actor)
		_WANDER_WAIT:
			_timer -= 1
			if _timer == 0:
				_wander_walk(world, actor)


func _wander_walk(world: TWorld, actor: TActor) -> void:
	var d: int = _random_direction()
	if not TDir.is_valid(d):
		_state = _WANDER_FACE
		return
	world.face(actor, d)
	var flags: int = world.check_move(actor, d)
	if flags != TCollision.NONE and (not bump or flags & TCollision.OUT_OF_RANGE):
		_state = _WANDER_FACE
		return
	world.force_step(actor, d, speed)
	_state = _WANDER_WAIT_WALK


func _spin(world: TWorld, actor: TActor, swing: bool) -> void:
	_count += 1
	if _count < SPIN_INTERVAL:
		return
	_count = 1
	var d: int = TDir.clockwise(actor.facing) if _turn_clockwise else TDir.counterclockwise(actor.facing)
	world.face(actor, d)
	if swing and actor.facing == _default_dir:
		_turn_clockwise = not _turn_clockwise


func _back_and_forth(world: TWorld, actor: TActor) -> void:
	var d: int = TDir.opposite(_default_dir) if _flip else _default_dir
	if _flip and actor.cell == actor.home_cell:
		d = TDir.opposite(d)
		_flip = false
	var flags: int = world.check_move(actor, d)
	if flags & TCollision.OUT_OF_RANGE:
		_flip = true
		d = TDir.opposite(d)
		flags = world.check_move(actor, d)
	world.force_step(actor, d, speed if flags == TCollision.NONE else _in_place(speed))


func _patrol(world: TWorld, actor: TActor) -> void:
	var base: int = clampi(patrol_set, SET_PATROL_FIRST, SET_PATROL_LAST) * 4
	if _dir_index == PATROL_LIMIT:
		var axis: int = patrol_axis(patrol_set)
		if (axis == 0 and actor.cell.x == actor.home_cell.x) or (axis == 1 and actor.cell.y == actor.home_cell.y):
			_dir_index += 1
	if _dir_index == 3 and actor.cell == actor.home_cell:
		_dir_index = 0
	var d: int = DIR_SETS[base + _dir_index]
	var flags: int = world.check_move(actor, d)
	if flags & TCollision.OUT_OF_RANGE:
		_dir_index = (_dir_index + 1) % 4
		d = DIR_SETS[base + _dir_index]
		flags = world.check_move(actor, d)
	world.force_step(actor, d, speed if flags == TCollision.NONE else _in_place(speed))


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


static func _mul32(a: int, b: int) -> int:
	var a0: int = a & 0xFFFF
	var a1: int = a >> 16
	var b0: int = b & 0xFFFF
	var b1: int = b >> 16
	return ((((a1 * b0 + a0 * b1) & 0xFFFF) << 16) + a0 * b0) & _U32
