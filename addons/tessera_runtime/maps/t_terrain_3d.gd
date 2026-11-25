class_name TTerrain3D
extends RefCounted
## The terrain of a 3D map before it becomes GridMap cells: for each cell, its ground tile, its level
## and, optionally, a ramp, an object and a collision override. `apply` paints it with the items of a
## library made by TTileLibrary3D, choosing each cell's piece from its neighbors, so edges, steps and
## cliffs come out on their own. Tiles are named by their tileset key.
##
## - A tile with border pieces joins the neighbors of its group that are at its level.
## - A tile with step pieces slopes down toward each lower neighbor. A ramp counts as high for the cell
##   it climbs to (the one to its north), and the edge of the terrain counts as lower.
## - Under a raised cell go cliff walls down to level 0.
## - Ramps and objects go one level above their cell's ground.

const BLOCKED: int = 0
const FREE: int = 1

var library: MeshLibrary
var ground: Dictionary[Vector2i, String] = {}
var level: Dictionary[Vector2i, int] = {}
var ramps: Dictionary[Vector2i, String] = {}
var objects: Dictionary[Vector2i, String] = {}
var collision: Dictionary[Vector2i, int] = {}

var _items: Dictionary
var _autotile: Dictionary
var _steps: Dictionary
var _groups: Dictionary


func _init(p_library: MeshLibrary) -> void:
	library = p_library
	_items = library.get_meta(TTileLibrary3D.ITEMS, {})
	_autotile = library.get_meta(TTileLibrary3D.AUTOTILE, {})
	_steps = library.get_meta(TTileLibrary3D.STEPS, {})
	_groups = library.get_meta(TTileLibrary3D.GROUPS, {})


func has(cell: Vector2i) -> bool:
	return ground.has(cell)


func has_tile(key: String) -> bool:
	return _items.has(key)


func paint(cell: Vector2i, key: String, at_level: int = -1) -> void:
	ground[cell] = key
	if at_level >= 0 or not level.has(cell):
		level[cell] = maxi(at_level, 0)


func fill(area: Rect2i, key: String, at_level: int = -1, only_existing: bool = false) -> void:
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			if not only_existing or ground.has(Vector2i(x, y)):
				paint(Vector2i(x, y), key, at_level)


func set_level(cell: Vector2i, at_level: int) -> void:
	if ground.has(cell):
		level[cell] = maxi(at_level, 0)


func level_of(cell: Vector2i) -> int:
	return level.get(cell, 0)


func set_ramp(cell: Vector2i, key: String) -> void:
	if key.is_empty():
		ramps.erase(cell)
	else:
		ramps[cell] = key


func set_object(cell: Vector2i, key: String) -> void:
	if key.is_empty():
		objects.erase(cell)
	else:
		objects[cell] = key


func block(cell: Vector2i) -> void:
	collision[cell] = BLOCKED


func allow(cell: Vector2i) -> void:
	collision[cell] = FREE


func erase(cell: Vector2i) -> void:
	for d: Dictionary in [ground, level, ramps, objects, collision]:
		d.erase(cell)


func item_for(cell: Vector2i) -> int:
	var key: String = ground[cell]
	var own: int = level[cell]
	if _steps.has(key):
		var high: int = TAutotile47.mask_of(cell, func(n: Vector2i) -> bool: return _height_seen(n, cell) >= own)
		return (_steps[key] as PackedInt32Array)[TAutotile47.piece(high)]
	if _autotile.has(key):
		var same: int = TAutotile47.mask_of(cell, func(n: Vector2i) -> bool: return _joins(n, key, own))
		return (_autotile[key] as PackedInt32Array)[TAutotile47.piece(same)]
	return _items.get(key, GridMap.INVALID_CELL_ITEM)


func apply(terrain: GridMap, collision_map: GridMap = null) -> void:
	terrain.clear()
	var wall: int = _items.get(TTileLibrary3D.WALL_KEY, GridMap.INVALID_CELL_ITEM)
	for cell: Vector2i in ground:
		var own: int = level[cell]
		for y: int in own:
			terrain.set_cell_item(Vector3i(cell.x, y, cell.y), wall)
		terrain.set_cell_item(Vector3i(cell.x, own, cell.y), item_for(cell))
	for cell: Vector2i in ramps:
		terrain.set_cell_item(Vector3i(cell.x, level_of(cell) + 1, cell.y), _items.get(ramps[cell], GridMap.INVALID_CELL_ITEM))
	for cell: Vector2i in objects:
		terrain.set_cell_item(Vector3i(cell.x, level_of(cell) + 1, cell.y), _items.get(objects[cell], GridMap.INVALID_CELL_ITEM))
	if collision_map == null:
		return
	collision_map.clear()
	for cell: Vector2i in collision:
		collision_map.set_cell_item(Vector3i(cell.x, level_of(cell) + 1, cell.y), collision[cell])


func _joins(n: Vector2i, key: String, own: int) -> bool:
	if not ground.has(n):
		return true
	return _groups.get(ground[n], ground[n]) == _groups.get(key, key) and level[n] == own


func _height_seen(n: Vector2i, from: Vector2i) -> int:
	if not ground.has(n):
		return -1
	return level[n] + (1 if ramps.has(n) and n.y == from.y + 1 else 0)
