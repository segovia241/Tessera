class_name TMotion
extends RefCounted
## Motion ids (the "speed" of a step) and their per-frame pixel and jump-arc tables. Tables are
## defined at 16 px tiles and scaled for other tile sizes; frame counts never change.
@warning_ignore_start("integer_division")

const WALK_SLOW: int = 0
const WALK: int = 1
const RUN: int = 2
const FAST: int = 3
const CURRENT: int = 4
const FASTER: int = 5
const FASTEST: int = 6
const JUMP: int = 7
const JUMP_FAR: int = 8
const JUMP_IN_PLACE: int = 9
const HOP: int = 10
const IN_PLACE_SLOW: int = 11
const IN_PLACE: int = 12
const IN_PLACE_FAST: int = 13
const IN_PLACE_FASTER: int = 14
const COUNT: int = 15

const BASE_TILE: int = 16

const JUMP_Y_HIGH: PackedInt32Array = [-4, -6, -8, -10, -11, -12, -12, -12, -11, -10, -9, -8, -6, -4, 0, 0]
const JUMP_Y_LOW: PackedInt32Array = [0, -2, -3, -4, -5, -6, -6, -6, -5, -5, -4, -3, -2, 0, 0, 0]
const JUMP_Y_NORMAL: PackedInt32Array = [-2, -4, -6, -8, -9, -10, -10, -10, -9, -8, -6, -5, -3, -2, 0, 0]

const _LENGTHS: PackedInt32Array = [31, 16, 8, 8, 6, 4, 2, 16, 32, 16, 32, 32, 16, 8, 4]
const _START_CELLS: PackedInt32Array = [1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 1, 0, 0, 0, 0]
const _HALFWAY: PackedInt32Array = [0, 0, 0, 0, 0, 0, 0, 0, 16, 0, 0, 0, 0, 0, 0]
const _NAMES: PackedStringArray = ["walk_slow", "walk", "run", "fast", "current", "faster", "fastest",
	"jump", "jump_far", "jump_in_place", "hop", "in_place_slow", "in_place", "in_place_fast",
	"in_place_faster"]

static var _cache: Dictionary[int, TMotion] = {}

var tile_size: int = BASE_TILE
var offsets: Array[PackedInt32Array] = []
var arcs: Array[PackedInt32Array] = []


static func for_tile_size(size: int) -> TMotion:
	var key: int = maxi(size, 1)
	if _cache.has(key):
		return _cache[key]
	var table: TMotion = TMotion.new()
	table._build(key)
	_cache[key] = table
	return table


static func is_valid(motion: int) -> bool:
	return motion >= 0 and motion < COUNT


static func length(motion: int) -> int:
	return _LENGTHS[motion] if is_valid(motion) else 0


static func start_cells(motion: int) -> int:
	return _START_CELLS[motion] if is_valid(motion) else 0


static func halfway(motion: int) -> int:
	return _HALFWAY[motion] if is_valid(motion) else 0


static func cells(motion: int) -> int:
	return start_cells(motion) + (1 if halfway(motion) > 0 else 0)


static func is_in_place(motion: int) -> bool:
	return is_valid(motion) and cells(motion) == 0


static func is_jump(motion: int) -> bool:
	return motion == JUMP or motion == JUMP_FAR or motion == JUMP_IN_PLACE or motion == HOP


static func is_walk(motion: int) -> bool:
	return motion >= WALK_SLOW and motion <= FASTEST


static func name_of(motion: int) -> String:
	return _NAMES[motion] if is_valid(motion) else ""


static func id_of(name: String) -> int:
	return _NAMES.find(name)


static func base_step_pixels(motion: int) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	var n: int = length(motion)
	out.resize(n)
	for f: int in n:
		match motion:
			WALK_SLOW, HOP:
				out[f] = 1 if f % 2 == 0 else 0
			WALK, JUMP, JUMP_FAR:
				out[f] = 1
			RUN, FAST:
				out[f] = 2
			CURRENT:
				out[f] = 2 if f % 3 == 0 else 3
			FASTER:
				out[f] = 4
			FASTEST:
				out[f] = 8
			_:
				out[f] = 0
	return out


static func base_arc(motion: int) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	var n: int = length(motion)
	var source: PackedInt32Array
	var shift: int = 0
	match motion:
		JUMP:
			source = JUMP_Y_NORMAL
		JUMP_FAR, HOP:
			source = JUMP_Y_HIGH
			shift = 1
		JUMP_IN_PLACE:
			source = JUMP_Y_HIGH
		_:
			return out
	out.resize(n)
	for f: int in n:
		out[f] = source[f >> shift]
	out[n - 1] = 0
	return out


func _build(size: int) -> void:
	tile_size = size
	offsets.resize(COUNT)
	arcs.resize(COUNT)
	for m: int in COUNT:
		var steps: PackedInt32Array = base_step_pixels(m)
		var cumulative: PackedInt32Array = PackedInt32Array()
		cumulative.resize(steps.size())
		var total: int = 0
		for f: int in steps.size():
			total += steps[f]
			cumulative[f] = total * size / BASE_TILE
		offsets[m] = cumulative
		var arc: PackedInt32Array = base_arc(m)
		for f: int in arc.size():
			arc[f] = arc[f] * size / BASE_TILE
		arcs[m] = arc
