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
	var z_index: int = 0
	var visible: bool = true
	var data: bool = false
	var section: TGodotText.Section = null

var project_dir: String = ""
var res_path: String = ""
var name: String = ""
var text: TGodotText = null
var layers: Array[Layer] = []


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
		var tile_set_ref: TGodotText.Section = text.ext_resource(TGodotText.reference_id(node.property("tile_set")))
		if tile_set_ref != null:
			layer.tile_set_path = tile_set_ref.attribute("path")
			if not layer.data:
				layer.tile_set = TEditorTileSet.load_from(project_dir, layer.tile_set_path)
		map.layers.append(layer)
	return map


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
