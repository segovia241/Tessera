class_name TMapWarps
extends RefCounted
## The warps of one map (TesseraMap.warps): which warp covers a cell, where the
## player comes in when arriving through TMapTravel, and the travel when the player finishes a step on
## a warp that leads out, walks into a door warp, or presses an arrow warp's direction standing on it.

var _all: Array[TWarp] = []
var _by_cell: Dictionary[Vector2i, TWarp] = {}


func add(warp: TWarp) -> void:
	_all.append(warp)
	for cell: Vector2i in warp.cells():
		_by_cell[cell] = warp


func all() -> Array[TWarp]:
	return _all


func at(cell: Vector2i) -> TWarp:
	return _by_cell.get(cell)


func named(warp_name: StringName) -> TWarp:
	for warp: TWarp in _all:
		if warp.name == warp_name:
			return warp
	return null


func arrival(info: Dictionary) -> TWarp:
	return named(info.get("warp", &"")) if not info.is_empty() else null


func should_travel(actor: TActor) -> TWarp:
	var warp: TWarp = at(actor.cell)
	if warp == null or warp.door or warp.arrow != TDir.NONE or not actor.is_player or not warp.leads_out() or TMapTravel.is_traveling():
		return null
	return warp


func door_ahead(actor: TActor, dir: int) -> TWarp:
	var warp: TWarp = at(actor.cell + TDir.vector(dir))
	if warp == null or not warp.door or not actor.is_player or not warp.leads_out() or TMapTravel.is_traveling():
		return null
	return warp


## The arrow warp `actor` stands on when it points `dir`.
func arrow_here(actor: TActor, dir: int) -> TWarp:
	var warp: TWarp = at(actor.cell)
	if warp == null or warp.arrow == TDir.NONE or warp.arrow != dir or not actor.is_player or not warp.leads_out() or TMapTravel.is_traveling():
		return null
	return warp


func travel(from: Node, warp: TWarp, cell: Vector2i) -> TMapTravel:
	var to_map: String = warp.target_map
	var to_warp: StringName = warp.target_warp
	var came_from: Dictionary = TMapTravel.origin
	if warp.back and not came_from.is_empty() and ResourceLoader.exists(String(came_from.get("map", ""))):
		to_map = String(came_from.map)
		to_warp = StringName(came_from.get("warp", &""))
	return TMapTravel.travel(from, to_map, to_warp, cell - warp.first, warp.name)
