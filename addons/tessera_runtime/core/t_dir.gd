class_name TDir
extends RefCounted
## Grid directions. NONE, DOWN, UP, LEFT, RIGHT map to 0..4.

const NONE: int = 0
const DOWN: int = 1
const UP: int = 2
const LEFT: int = 3
const RIGHT: int = 4

const _VECTORS: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0)]
const _OPPOSITE: PackedInt32Array = [0, 2, 1, 4, 3]
const _CLOCKWISE: PackedInt32Array = [0, 3, 4, 2, 1]
const _COUNTERCLOCKWISE: PackedInt32Array = [0, 4, 3, 1, 2]
const _NAMES: PackedStringArray = ["none", "down", "up", "left", "right"]


static func is_valid(dir: int) -> bool:
	return dir >= DOWN and dir <= RIGHT


static func vector(dir: int) -> Vector2i:
	if dir < NONE or dir > RIGHT:
		return Vector2i.ZERO
	return _VECTORS[dir]


static func opposite(dir: int) -> int:
	if dir < NONE or dir > RIGHT:
		return NONE
	return _OPPOSITE[dir]


static func clockwise(dir: int) -> int:
	if dir < NONE or dir > RIGHT:
		return NONE
	return _CLOCKWISE[dir]


static func counterclockwise(dir: int) -> int:
	if dir < NONE or dir > RIGHT:
		return NONE
	return _COUNTERCLOCKWISE[dir]


static func from_vector(v: Vector2i) -> int:
	if v == Vector2i.ZERO:
		return NONE
	if absi(v.x) > absi(v.y):
		return RIGHT if v.x > 0 else LEFT
	return DOWN if v.y > 0 else UP


static func toward(from: Vector2i, to: Vector2i) -> int:
	return from_vector(to - from)


static func name_of(dir: int) -> String:
	if dir < NONE or dir > RIGHT:
		return "none"
	return _NAMES[dir]


static func from_letter(letter: String) -> int:
	match letter.to_upper():
		"D":
			return DOWN
		"U":
			return UP
		"L":
			return LEFT
		"R":
			return RIGHT
	return NONE
