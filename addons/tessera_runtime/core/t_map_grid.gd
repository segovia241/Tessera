class_name TMapGrid
extends RefCounted
## Per-cell map data in packed arrays: blocked flag, elevation (0 transition, 1..14 levels,
## 15 multi-level bridge) and behavior id. Cells are addressed in map coordinates inside `rect`.

const ELEVATION_TRANSITION: int = 0
const ELEVATION_DEFAULT: int = 3
const ELEVATION_MULTI_LEVEL: int = 15

var rect: Rect2i
var tile_size: int = 16
var size: Vector2i:
	get:
		return rect.size

var _blocked: PackedByteArray = PackedByteArray()
var _elevation: PackedByteArray = PackedByteArray()
var _behavior: PackedInt32Array = PackedInt32Array()


func _init(p_size: Vector2i = Vector2i(1, 1), p_tile_size: int = 16, p_origin: Vector2i = Vector2i.ZERO,
		p_elevation: int = ELEVATION_DEFAULT) -> void:
	tile_size = maxi(p_tile_size, 1)
	resize(Rect2i(p_origin, p_size), p_elevation)


func resize(p_rect: Rect2i, p_elevation: int = ELEVATION_DEFAULT) -> void:
	rect = Rect2i(p_rect.position, Vector2i(maxi(p_rect.size.x, 0), maxi(p_rect.size.y, 0)))
	var n: int = rect.size.x * rect.size.y
	_blocked.resize(n)
	_blocked.fill(0)
	_elevation.resize(n)
	_elevation.fill(clampi(p_elevation, 0, 15))
	_behavior.resize(n)
	_behavior.fill(0)


func is_inside(cell: Vector2i) -> bool:
	return rect.has_point(cell)


func index_of(cell: Vector2i) -> int:
	if not rect.has_point(cell):
		return -1
	return (cell.y - rect.position.y) * rect.size.x + (cell.x - rect.position.x)


func is_blocked(cell: Vector2i) -> bool:
	var i: int = index_of(cell)
	return i < 0 or _blocked[i] != 0


func elevation_at(cell: Vector2i) -> int:
	var i: int = index_of(cell)
	return 0 if i < 0 else _elevation[i]


func behavior_at(cell: Vector2i) -> int:
	var i: int = index_of(cell)
	return TBehavior.NORMAL if i < 0 else _behavior[i]


func behavior_flags_at(cell: Vector2i) -> int:
	return TBehavior.flags(behavior_at(cell))


func is_water(cell: Vector2i) -> bool:
	return (behavior_flags_at(cell) & TBehavior.F_WATER) != 0


func is_tall_grass(cell: Vector2i) -> bool:
	return (behavior_flags_at(cell) & TBehavior.F_GRASS) != 0


func set_cell(cell: Vector2i, blocked: bool, elevation: int, behavior: int) -> void:
	var i: int = index_of(cell)
	if i < 0:
		return
	_blocked[i] = 1 if blocked else 0
	_elevation[i] = clampi(elevation, 0, 15)
	_behavior[i] = behavior


func set_blocked(cell: Vector2i, blocked: bool) -> void:
	var i: int = index_of(cell)
	if i >= 0:
		_blocked[i] = 1 if blocked else 0


func set_elevation(cell: Vector2i, elevation: int) -> void:
	var i: int = index_of(cell)
	if i >= 0:
		_elevation[i] = clampi(elevation, 0, 15)


func set_behavior(cell: Vector2i, behavior: int) -> void:
	var i: int = index_of(cell)
	if i >= 0:
		_behavior[i] = behavior


func fill(area: Rect2i, blocked: bool, elevation: int, behavior: int) -> void:
	var r: Rect2i = area.intersection(rect)
	for y: int in range(r.position.y, r.end.y):
		for x: int in range(r.position.x, r.end.x):
			set_cell(Vector2i(x, y), blocked, elevation, behavior)


func cell_to_pixel(cell: Vector2i) -> Vector2i:
	return cell * tile_size


func pixel_to_cell(pixel: Vector2i) -> Vector2i:
	return Vector2i(floori(float(pixel.x) / tile_size), floori(float(pixel.y) / tile_size))
