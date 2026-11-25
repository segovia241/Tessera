class_name TTileRules3D
extends RefCounted
## Which 3D tile a 2D map cell becomes when TMapConverter3D turns the map into 3D. Written as JSON:
## - `data`: the custom data layer of the 2D tileset that names each tile (a metatile number, a name...).
##   Without it, a tile is named by its atlas cell, "source:x:y".
## - `tiles`: tile name -> rule. `behaviors`: 2D behavior name -> rule, for tiles without their own.
##   `default`: the ground of everything else.
## - `cells`: "x,y" -> rule, for one map's unique pieces (a building on its door cell...). It wins over
##   everything else.
## A rule is {`ground`: 3D tile key, `object`: 3D object key placed `at` [dx, dy] from the cell}, or
## with `objects`: [{`object`, `at`}, ...] for more than one (a door and the house around it). Rules
## only choose the look: collision, elevation and behavior always come from the 2D map.

var data: String = ""
var default_ground: String = "grass"
var tiles: Dictionary = {}
var behaviors: Dictionary = {}
var cells: Dictionary = {}


static func load_json(path: String) -> TTileRules3D:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		push_error("TTileRules3D: %s is not a rule file" % path)
		return null
	return from_dictionary(parsed)


static func from_dictionary(d: Dictionary) -> TTileRules3D:
	var r: TTileRules3D = TTileRules3D.new()
	r.data = String(d.get("data", ""))
	r.default_ground = String(d.get("default", "grass"))
	r.tiles = d.get("tiles", {})
	r.behaviors = d.get("behaviors", {})
	r.cells = d.get("cells", {})
	return r


static func objects_of(rule: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if rule.has("object"):
		out.append({"object": rule.object, "at": rule.get("at", [0, 0])})
	for o: Dictionary in rule.get("objects", []):
		out.append({"object": o.get("object", ""), "at": o.get("at", [0, 0])})
	return out


func tile_id(layer: TileMapLayer, cell: Vector2i) -> String:
	if not data.is_empty():
		var td: TileData = layer.get_cell_tile_data(cell)
		if td != null and td.has_custom_data(data):
			return str(td.get_custom_data(data))
	return "%d:%d:%d" % [layer.get_cell_source_id(cell), layer.get_cell_atlas_coords(cell).x, layer.get_cell_atlas_coords(cell).y]


func rule_for(cell: Vector2i, id: String, behavior: String) -> Dictionary:
	var key: String = "%d,%d" % [cell.x, cell.y]
	if cells.has(key):
		return cells[key]
	if tiles.has(id):
		return tiles[id]
	if behaviors.has(behavior):
		return behaviors[behavior]
	return {"ground": default_ground}
