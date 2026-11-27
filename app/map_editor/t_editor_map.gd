class_name TEditorMap
extends RefCounted
## A project's map (a `.tscn` whose root runs `tessera_map.gd`) as the map editor sees it: its tile
## layers in drawing order with their cells and tile sets, read with `TGodotText` (the file's
## text is kept for saving). Data layers (`Collision`, `Behavior`, or the `tessera_data` group)
## are marked so the editor can show them apart.

const MAP_SCRIPT: String = "tessera_map.gd"
const DATA_LAYER_NAMES: PackedStringArray = ["Collision", "Behavior"]
const SKIPPED_DIRS: PackedStringArray = ["addons", ".godot", ".import", "screens"]

## One `TileMapLayer` of the map.
class Layer:
	extends RefCounted
	var name: String = ""
	var cells: TTileCells = null
	var tile_set: TEditorTileSet = null
	var tile_set_path: String = ""
	## The `tile_set` value of its node (`ExtResource("id")`), reused for a layer the editor adds.
	var tile_set_value: String = ""
	var z_index: int = 0
	var visible: bool = true
	var data: bool = false
	var section: TGodotText.Section = null

var project_dir: String = ""
var res_path: String = ""
var name: String = ""
var text: TGodotText = null
var layers: Array[Layer] = []
var history: TMapHistory = TMapHistory.new()


## The maps of a project: the `res://` paths of its scenes whose root is a Tessera map, sorted.
static func list(project_dir: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	_collect(project_dir, "", out)
	out.sort()
	return out


## Reads the map at `res_path` of the project; null when it is not a Tessera map.
static func load_from(project_dir: String, res_path: String) -> TEditorMap:
	var text: TGodotText = TGodotText.open(TGodotText.project_file(project_dir, res_path))
	if text == null or not _is_map(text):
		return null
	var map: TEditorMap = TEditorMap.new()
	map.project_dir = project_dir
	map.res_path = res_path
	map.text = text
	var nodes: Array[TGodotText.Section] = text.of_kind("node")
	map.name = nodes[0].attribute("name") if not nodes.is_empty() else res_path.get_file().get_basename()
	for node: TGodotText.Section in nodes:
		if node.attribute("type") != "TileMapLayer":
			continue
		var layer: Layer = Layer.new()
		layer.name = node.attribute("name")
		layer.section = node
		layer.cells = TTileCells.from_value(node.property("tile_map_data", ""))
		layer.z_index = node.property("z_index", "0").to_int()
		layer.visible = node.property("visible", "true") != "false"
		layer.data = layer.name in DATA_LAYER_NAMES or node.attribute("groups").contains("tessera_data")
		layer.tile_set_value = node.property("tile_set")
		var tile_set_ref: TGodotText.Section = text.ext_resource(TGodotText.reference_id(layer.tile_set_value))
		if tile_set_ref != null:
			layer.tile_set_path = tile_set_ref.attribute("path")
			if not layer.data:
				layer.tile_set = TEditorTileSet.load_from(project_dir, layer.tile_set_path)
		map.layers.append(layer)
	var data_set: TEditorTileSet = TEditorTileSet.data(map.tile_size())
	for layer: Layer in map.layers:
		if layer.data:
			layer.tile_set = data_set
	map._add_missing_data_layers()
	return map


## Gives the map the data layers it lacks (a map made before the Behavior layer existed), empty and
## not in the file yet: `save` writes them when they hold cells.
func _add_missing_data_layers() -> void:
	var template: Layer = null
	for item: Layer in layers:
		if item.data:
			template = item
	if template == null:
		return
	for layer_name: String in DATA_LAYER_NAMES:
		if layer(layer_name) != null:
			continue
		var added: Layer = Layer.new()
		added.name = layer_name
		added.cells = TTileCells.new()
		added.tile_set = template.tile_set
		added.tile_set_path = template.tile_set_path
		added.tile_set_value = template.tile_set_value
		added.data = true
		layers.append(added)


## The rectangle every layer's cells cover, in cells.
func bounds() -> Rect2i:
	var rect: Rect2i = Rect2i()
	for layer: Layer in layers:
		var used: Rect2i = layer.cells.used_rect()
		if used.size == Vector2i.ZERO:
			continue
		rect = used if rect.size == Vector2i.ZERO else rect.merge(used)
	return rect


## The tile size of the map (its first drawn layer's tile set).
func tile_size() -> Vector2i:
	for layer: Layer in layers:
		if layer.tile_set != null:
			return layer.tile_set.tile_size
	return Vector2i(16, 16)


## Lays `stamp` with its top-left corner on `cell` (the pencil). Part of the open history action.
func paint(target: Layer, cell: Vector2i, stamp: TTileStamp) -> bool:
	var changed: bool = false
	for y: int in stamp.size.y:
		for x: int in stamp.size.x:
			var at: Vector2i = cell + Vector2i(x, y)
			if history.change(at, stamp.tiles.get(Vector2i(x, y))):
				changed = true
	return changed


## Fills from `cell` the area of cells that hold the same tile as it (4-connected, inside the
## map's bounds), or with `everywhere` every such cell of the map, with `stamp` laid in a pattern
## from `cell` (the bucket). Part of the open history action.
func fill(target: Layer, cell: Vector2i, stamp: TTileStamp, everywhere: bool = false) -> int:
	var area: Rect2i = bounds()
	if not area.has_point(cell):
		return 0
	var match_tile: TTileCells.Tile = target.cells.get_tile(cell)
	var cells: Array[Vector2i] = []
	if everywhere:
		for y: int in range(area.position.y, area.end.y):
			for x: int in range(area.position.x, area.end.x):
				if _same(target.cells.get_tile(Vector2i(x, y)), match_tile):
					cells.append(Vector2i(x, y))
	else:
		var seen: Dictionary[Vector2i, bool] = {cell: true}
		var queue: Array[Vector2i] = [cell]
		while not queue.is_empty():
			var at: Vector2i = queue.pop_back()
			cells.append(at)
			for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var next: Vector2i = at + step
				if not seen.has(next) and area.has_point(next) and _same(target.cells.get_tile(next), match_tile):
					seen[next] = true
					queue.append(next)
	var count: int = 0
	for at: Vector2i in cells:
		if history.change(at, stamp.tile_for(at, cell)):
			count += 1
	return count


## Writes the layers changed since the last save back into the scene, leaving every other line as
## it was. Returns an error.
func save() -> Error:
	var added: Array[Layer] = []
	for changed: Layer in history.changed_layers():
		if changed.section == null:
			if not changed.cells.cells.is_empty():
				added.append(changed)
			continue
		text.set_property(changed.section, "tile_map_data", changed.cells.to_value())
	if not added.is_empty():
		_insert_layers(added)
	var error: Error = text.save()
	if error == OK:
		history.mark_saved()
	return error


## Writes new layer nodes after the map's last tile layer, then reads the text again so every
## layer points at its section.
func _insert_layers(added: Array[Layer]) -> void:
	var after: int = 0
	for item: Layer in layers:
		if item.section != null:
			after = maxi(after, item.section.end)
	var new_lines: PackedStringArray = PackedStringArray()
	for item: Layer in added:
		new_lines.append_array(["[node name=\"%s\" type=\"TileMapLayer\" parent=\".\"]" % item.name,
			"tile_map_data = " + item.cells.to_value(), "tile_set = " + item.tile_set_value, ""])
	var insert_at: int = after
	for i: int in new_lines.size():
		text.lines.insert(insert_at + i, new_lines[i])
	text.parse("\n".join(text.lines))
	for node: TGodotText.Section in text.of_kind("node"):
		var item: Layer = layer(node.attribute("name"))
		if item != null and node.attribute("type") == "TileMapLayer":
			item.section = node


static func _same(a: TTileCells.Tile, b: TTileCells.Tile) -> bool:
	return (a == null and b == null) or (a != null and a.equals(b))


func layer(layer_name: String) -> Layer:
	for item: Layer in layers:
		if item.name == layer_name:
			return item
	return null


static func _is_map(text: TGodotText) -> bool:
	var nodes: Array[TGodotText.Section] = text.of_kind("node")
	if nodes.is_empty():
		return false
	var script: TGodotText.Section = text.ext_resource(TGodotText.reference_id(nodes[0].property("script")))
	return script != null and script.attribute("path").ends_with(MAP_SCRIPT)


static func _collect(project_dir: String, relative: String, out: PackedStringArray) -> void:
	var dir: String = project_dir.path_join(relative)
	for file: String in DirAccess.get_files_at(dir):
		if file.get_extension() == "tscn":
			var text: String = _head(dir.path_join(file))
			if text.contains(MAP_SCRIPT):
				var res_path: String = "res://" + relative.path_join(file).trim_prefix("/")
				var loaded: TGodotText = TGodotText.open(dir.path_join(file))
				if loaded != null and _is_map(loaded):
					out.append(res_path)
	for sub: String in DirAccess.get_directories_at(dir):
		if sub.begins_with(".") or (relative.is_empty() and sub in SKIPPED_DIRS):
			continue
		_collect(project_dir, relative.path_join(sub), out)


## The first lines of a file: enough to see the scripts a scene uses.
static func _head(file: String) -> String:
	var handle: FileAccess = FileAccess.open(file, FileAccess.READ)
	if handle == null:
		return ""
	var text: String = handle.get_buffer(mini(handle.get_length(), 8192)).get_string_from_utf8()
	handle.close()
	return text
