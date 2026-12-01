class_name TEditorMap
extends RefCounted
## A project's map (a `.tscn` whose root runs `tessera_map.gd`) as the map editor sees it: its tile
## layers in drawing order with their cells and tile sets, read with `TGodotText` (the file's
## text is kept for saving). Data layers (`Collision`, `Behavior`, or the `tessera_data` group)
## are marked so the editor can show them apart.
@warning_ignore_start("integer_division")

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
	## How see-through it is drawn (its node's `modulate` alpha).
	var opacity: float = 1.0
	var visible: bool = true
	var data: bool = false
	var section: TGodotText.Section = null

var project_dir: String = ""
var res_path: String = ""
var name: String = ""
var text: TGodotText = null
var layers: Array[Layer] = []
## The player's start, characters and warps (`TMapEvent`), in the file's order.
var events: Array[TMapEvent] = []
var history: TMapHistory = TMapHistory.new()
var _sheets: Dictionary[String, Texture2D] = {}


## The maps of a project: the `res://` paths of its scenes whose root is a Tessera map, sorted.
static func list(p_project_dir: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	_collect(p_project_dir, "", out)
	out.sort()
	return out


## Reads the map at `res_path` of the project; null when it is not a Tessera map.
static func load_from(p_project_dir: String, p_res_path: String) -> TEditorMap:
	var content: TGodotText = TGodotText.open(TGodotText.project_file(p_project_dir, p_res_path))
	if content == null or not _is_map(content):
		return null
	var map: TEditorMap = TEditorMap.new()
	map.project_dir = p_project_dir
	map.res_path = p_res_path
	map.text = content
	var nodes: Array[TGodotText.Section] = content.of_kind("node")
	map.name = nodes[0].attribute("name") if not nodes.is_empty() else p_res_path.get_file().get_basename()
	for node: TGodotText.Section in nodes:
		if node.attribute("type") != "TileMapLayer":
			continue
		var map_layer: Layer = Layer.new()
		map_layer.name = node.attribute("name")
		map_layer.section = node
		map_layer.cells = TTileCells.from_value(node.property("tile_map_data", ""))
		map_layer.z_index = node.property("z_index", "0").to_int()
		map_layer.visible = node.property("visible", "true") != "false"
		var modulate: String = node.property("modulate", "")
		if modulate.begins_with("Color("):
			var parts: PackedStringArray = modulate.trim_prefix("Color(").trim_suffix(")").split(",")
			if parts.size() == 4:
				map_layer.opacity = parts[3].strip_edges().to_float()
		map_layer.data = map_layer.name in DATA_LAYER_NAMES or node.attribute("groups").contains("tessera_data")
		map_layer.tile_set_value = node.property("tile_set")
		var tile_set_ref: TGodotText.Section = content.ext_resource(TGodotText.reference_id(map_layer.tile_set_value))
		if tile_set_ref != null:
			map_layer.tile_set_path = tile_set_ref.attribute("path")
			if not map_layer.data:
				map_layer.tile_set = TEditorTileSet.load_from(p_project_dir, map_layer.tile_set_path)
		map.layers.append(map_layer)
	var data_set: TEditorTileSet = TEditorTileSet.data(map.tile_size())
	for map_layer: Layer in map.layers:
		if map_layer.data:
			map_layer.tile_set = data_set
	map._add_missing_data_layers()
	map.events = map._read_events()
	map.history.map_ref = weakref(map)
	return map


## The map's event nodes: direct children of its root running the player, actor or warp script.
func _read_events() -> Array[TMapEvent]:
	var out: Array[TMapEvent] = []
	var tile: Vector2i = tile_size()
	var nodes: Array[TGodotText.Section] = text.of_kind("node")
	for node: TGodotText.Section in nodes:
		if node.attribute("parent") != ".":
			continue
		var script: TGodotText.Section = text.ext_resource(TGodotText.reference_id(node.property("script")))
		var script_path: String = script.attribute("path") if script != null else ""
		var event: TMapEvent = TMapEvent.new()
		if script_path.ends_with("tessera_player.gd"):
			event.kind = TMapEvent.Kind.PLAYER
		elif script_path.ends_with("tessera_actor.gd"):
			event.kind = TMapEvent.Kind.CHARACTER
		elif script_path.ends_with("tessera_warp.gd"):
			event.kind = TMapEvent.Kind.WARP
		else:
			continue
		event.name = node.attribute("name")
		event.unique_id = node.attribute("unique_id")
		var position: String = node.property("position", "Vector2(0, 0)")
		var inside: PackedStringArray = position.get_slice("(", 1).get_slice(")", 0).split(",")
		var at: Vector2 = Vector2(inside[0].to_float(), inside[1].to_float()) if inside.size() == 2 else Vector2.ZERO
		event.cell = TMapEvent.cell_for(at, tile, event.kind == TMapEvent.Kind.WARP)
		var sheet: TGodotText.Section = text.ext_resource(TGodotText.reference_id(node.property("sheet")))
		event.sheet = sheet.attribute("path") if sheet != null else ""
		for key: String in node.properties:
			if not TMapEvent.MANAGED.has(key):
				event.properties[key] = node.properties[key]
		for child: TGodotText.Section in nodes:
			var parent: String = child.attribute("parent")
			if parent != event.name and not parent.begins_with(event.name + "/"):
				continue
			if parent == event.name and child.attribute("name") == TMapEvent.EVENT_CHILD:
				event.has_event = true
				for key: String in child.properties:
					if key != "script":
						event.event[key] = child.properties[key]
			elif parent == event.name and TMapEvent.component_scripts.has(child.attribute("name")):
				event.component_name = child.attribute("name")
				for key: String in child.properties:
					if key != "script":
						event.component[key] = child.properties[key]
			else:
				event.other_children.append(text.lines.slice(child.start, child.end))
		out.append(event)
	return out


## The warp names of a project map (read from its file), in order.
static func warp_names(p_project_dir: String, p_res_path: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var content: TGodotText = TGodotText.open(TGodotText.project_file(p_project_dir, p_res_path))
	if content == null:
		return out
	for node: TGodotText.Section in content.of_kind("node"):
		var script: TGodotText.Section = content.ext_resource(TGodotText.reference_id(node.property("script")))
		if node.attribute("parent") == "." and script != null and script.attribute("path").ends_with("tessera_warp.gd"):
			out.append(node.attribute("name"))
	return out


## The character sheets of a project: the PNGs in its `characters` folders, sorted.
static func character_sheets(p_project_dir: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	_collect_sheets(p_project_dir, "assets", false, out)
	out.sort()
	return out


static func _collect_sheets(p_project_dir: String, relative: String, inside: bool, out: PackedStringArray) -> void:
	var dir: String = p_project_dir.path_join(relative)
	var here: bool = inside or relative.get_file() == "characters"
	if here:
		for file: String in DirAccess.get_files_at(dir):
			if file.get_extension() == "png":
				out.append("res://" + relative.path_join(file))
	for sub: String in DirAccess.get_directories_at(dir):
		if not sub.begins_with("."):
			_collect_sheets(p_project_dir, relative.path_join(sub), here, out)


## The character sheet of an event as a texture (read from the project once), or null.
func sheet_texture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if not _sheets.has(path):
		var image: Image = Image.load_from_file(TGodotText.project_file(project_dir, path))
		_sheets[path] = ImageTexture.create_from_image(image) if image != null and not image.is_empty() else null
	return _sheets[path]


## The event at a cell (the last one drawn there), or null.
func event_at(cell: Vector2i) -> TMapEvent:
	for i: int in range(events.size() - 1, -1, -1):
		var event: TMapEvent = events[i]
		if Rect2i(event.cell, event.size()).has_point(cell):
			return event
	return null


func event_named(event_name: String) -> TMapEvent:
	for event: TMapEvent in events:
		if event.name == event_name:
			return event
	return null


## A name no event (or other root child) has yet: `base`, then `base2`, `base3`…
func free_name(base: String) -> String:
	var taken: Dictionary[String, bool] = {}
	for node: TGodotText.Section in text.of_kind("node"):
		if node.attribute("parent") == ".":
			taken[node.attribute("name")] = true
	for event: TMapEvent in events:
		taken[event.name] = true
	var candidate: String = base
	var n: int = 2
	while taken.has(candidate):
		candidate = "%s%d" % [base, n]
		n += 1
	return candidate


## Changes the events as one undoable action: `change` gets the events to edit.
func edit_events(change: Callable, label: String = "") -> void:
	var before: Array[TMapEvent] = copy_events()
	change.call()
	history.record_events(before, copy_events(), label)


func copy_events() -> Array[TMapEvent]:
	var out: Array[TMapEvent] = []
	for event: TMapEvent in events:
		out.append(event.copy())
	return out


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
	for map_layer: Layer in layers:
		var used: Rect2i = map_layer.cells.used_rect()
		if used.size == Vector2i.ZERO:
			continue
		rect = used if rect.size == Vector2i.ZERO else rect.merge(used)
	return rect


## The tile size of the map (its first drawn layer's tile set).
func tile_size() -> Vector2i:
	for map_layer: Layer in layers:
		if map_layer.tile_set != null:
			return map_layer.tile_set.tile_size
	return Vector2i(16, 16)


## Lays `stamp` with its top-left corner on `cell` (the pencil). Part of the open history action,
## which already holds the layer (`_target` keeps the call shaped as `fill`).
func paint(_target: Layer, cell: Vector2i, stamp: TTileStamp) -> bool:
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
	if history.events_changed():
		_write_events()
	_fit_border()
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


## Replaces the event nodes in the text with `events`: where the first one was (after the layers
## when the map had none), every other line as it was.
func _write_events() -> void:
	var old: Array[TMapEvent] = _read_events()
	var names: Dictionary[String, bool] = {}
	for event: TMapEvent in old:
		names[event.name] = true
	var ranges: Array[Vector2i] = []
	for node: TGodotText.Section in text.of_kind("node"):
		var parent: String = node.attribute("parent")
		var top: String = parent.get_slice("/", 0)
		if (parent == "." and names.has(node.attribute("name"))) or (parent != "." and names.has(top)):
			ranges.append(Vector2i(node.start, node.end))
	var insert_at: int = -1
	if not ranges.is_empty():
		insert_at = ranges[0].x
	else:
		for item: Layer in layers:
			if item.section != null:
				insert_at = maxi(insert_at, item.section.end)
		if insert_at < 0:
			insert_at = text.lines.size()
	var lines: PackedStringArray = text.lines
	for i: int in range(ranges.size() - 1, -1, -1):
		for line: int in range(ranges[i].y - 1, ranges[i].x - 1, -1):
			lines.remove_at(line)
	text.lines = lines
	var block: PackedStringArray = PackedStringArray()
	var tile: Vector2i = tile_size()
	var ext: Callable = ext_id
	var ext_lines_before: int = text.lines.size()
	for event: TMapEvent in events:
		var event_lines: PackedStringArray = event.to_lines(ext, tile)
		block.append_array(event_lines)
	insert_at += text.lines.size() - ext_lines_before
	var at: int = mini(insert_at, text.lines.size())
	if at > 0 and at <= text.lines.size() and not text.lines[at - 1].is_empty():
		block.insert(0, "")
	text.lines = text.lines.slice(0, at) + block + text.lines.slice(at)
	reparse()


## Changes the map's size as porymap: from its top-left corner, cells past the new size are
## cleared on every layer and new ones of the first tile layer get `fill` (null: left empty). One undo
## step. Events stay where they are.
func resize(new_size: Vector2i, p_fill: TTileCells.Tile) -> void:
	var origin: Vector2i = bounds().position
	var area: Rect2i = Rect2i(origin, new_size)
	var ground: Layer = null
	for item: Layer in layers:
		if ground == null and not item.data and item.tile_set != null:
			ground = item
	history.begin_group()
	for item: Layer in layers:
		history.begin(item)
		for cell: Vector2i in item.cells.cells.keys():
			if not area.has_point(cell):
				history.change(cell, null)
		if item == ground and p_fill != null:
			for y: int in new_size.y:
				for x: int in new_size.x:
					var cell: Vector2i = origin + Vector2i(x, y)
					if item.cells.get_tile(cell) == null:
						history.change(cell, p_fill)
		history.finish()
	history.end_group()


## Makes a new map at `res_path` from `template` (its layers, tile sets, border and root settings,
## and the player's start in the middle): `size` cells of `fill` on the first tile layer, every
## other layer empty, no other events, no map scripts, fresh properties. Null when it cannot be
## written.
static func create(template: TEditorMap, p_res_path: String, size: Vector2i, p_fill: TTileCells.Tile) -> TEditorMap:
	var file: String = TGodotText.project_file(template.project_dir, p_res_path)
	if FileAccess.file_exists(file):
		return null
	DirAccess.make_dir_recursive_absolute(file.get_base_dir())
	var source: String = FileAccess.get_file_as_string(TGodotText.project_file(template.project_dir, template.res_path))
	var out: FileAccess = FileAccess.open(file, FileAccess.WRITE)
	if out == null:
		return null
	out.store_string(source)
	out.close()
	var made: TEditorMap = load_from(template.project_dir, p_res_path)
	if made == null:
		return null
	TMapConnections.write(made, [])
	made._reset_new()
	made.history.begin_group()
	for item: Layer in made.layers:
		made.history.begin(item)
		for cell: Vector2i in item.cells.cells.keys():
			made.history.change(cell, null)
		made.history.finish()
	made.history.end_group()
	made.resize(size, p_fill)
	var player: TMapEvent = null
	for event: TMapEvent in made.events:
		if event.kind == TMapEvent.Kind.PLAYER:
			player = event
	made.edit_events(func() -> void:
		made.events.clear()
		if player != null:
			player.cell = size / 2
			made.events.append(player))
	if made.save() != OK:
		return null
	return load_from(template.project_dir, p_res_path)


## For a new map: the root named after the file, the properties down to their script, and the map
## scripts node gone.
func _reset_new() -> void:
	var root: TGodotText.Section = text.of_kind("node")[0]
	name = res_path.get_file().get_basename().to_pascal_case()
	text.lines[root.start] = text.lines[root.start].replace("name=\"%s\"" % root.attribute("name"), "name=\"%s\"" % name)
	var props: TGodotText.Section = TMapPropertiesText.new(self).section()
	var lines: PackedStringArray = text.lines
	if props != null:
		for i: int in range(props.end - 1, props.start, -1):
			if not lines[i].begins_with("script = ") and not lines[i].is_empty():
				lines.remove_at(i)
	text.lines = lines
	reparse()
	for node: TGodotText.Section in text.of_kind("node"):
		var script: TGodotText.Section = text.ext_resource(TGodotText.reference_id(node.property("script")))
		if node.attribute("parent") == "." and script != null and script.attribute("path").ends_with("tessera_map_scripts.gd"):
			var trimmed: PackedStringArray = text.lines
			for i: int in range(node.end - 1, node.start - 1, -1):
				trimmed.remove_at(i)
			text.lines = trimmed
			reparse()
			break


## Sizes the border sprite (a `Border` Sprite2D drawing a region around the map) to the map.
func _fit_border() -> void:
	for node: TGodotText.Section in text.of_kind("node"):
		if node.attribute("name") != "Border" or node.attribute("type") != "Sprite2D" or node.property("region_enabled") != "true":
			continue
		var at: String = node.property("position", "Vector2(0, 0)")
		var parts: PackedStringArray = at.get_slice("(", 1).get_slice(")", 0).split(",")
		var margin: Vector2 = -Vector2(parts[0].to_float(), parts[1].to_float()) if parts.size() == 2 else Vector2.ZERO
		var rect: Rect2i = bounds()
		var size_px: Vector2 = Vector2(rect.end * tile_size()) + margin * 2.0
		text.set_property(node, "region_rect", "Rect2(0, 0, %d, %d)" % [int(size_px.x), int(size_px.y)])


## Reads the text again after its lines changed, and points the layers at their new sections.
func reparse() -> void:
	text.parse("\n".join(text.lines))
	for node: TGodotText.Section in text.of_kind("node"):
		var item: Layer = layer(node.attribute("name"))
		if item != null and node.attribute("type") == "TileMapLayer":
			item.section = node


## Inserts lines into the text before line `at` and reads it again.
func insert_text_lines(at: int, new_lines: PackedStringArray) -> void:
	text.lines = text.lines.slice(0, at) + new_lines + text.lines.slice(at)
	reparse()


## The id of the map's ext resource with this type and path, added after the others when missing.
func ext_id(type: String, path: String) -> String:
	for section: TGodotText.Section in text.of_kind("ext_resource"):
		if section.attribute("path") == path:
			return section.attribute("id")
	var last: int = 1
	for section: TGodotText.Section in text.of_kind("ext_resource"):
		last = maxi(last, section.end)
	var id: String = "%d_%s" % [text.of_kind("ext_resource").size() + 1, str(randi()).md5_text().substr(0, 5)]
	var line: String = "[ext_resource type=\"%s\" path=\"%s\" id=\"%s\"]" % [type, path, id]
	var lines: PackedStringArray = text.lines
	var at: int = last
	while at > 0 and lines[at - 1].is_empty() and text.of_kind("ext_resource").size() > 0:
		at -= 1
	lines.insert(at, line)
	text.lines = lines
	reparse()
	var header: TGodotText.Section = text.sections[0] if not text.sections.is_empty() else null
	if header != null and header.attributes.has("load_steps"):
		text.lines[header.start] = text.lines[header.start].replace("load_steps=%s" % header.attribute("load_steps"), "load_steps=%d" % (header.attribute("load_steps").to_int() + 1))
	return id


## The tile sets of a project (`.tres` files of type TileSet, outside `addons/`), sorted.
static func tile_sets(p_project_dir: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	_collect_tile_sets(p_project_dir, "", out)
	out.sort()
	return out


static func _collect_tile_sets(p_project_dir: String, relative: String, out: PackedStringArray) -> void:
	var dir: String = p_project_dir.path_join(relative)
	for file: String in DirAccess.get_files_at(dir):
		if file.get_extension() == "tres" and _head(dir.path_join(file)).begins_with("[gd_resource type=\"TileSet\""):
			out.append("res://" + relative.path_join(file).trim_prefix("/"))
	for sub: String in DirAccess.get_directories_at(dir):
		if sub.begins_with(".") or (relative.is_empty() and sub in SKIPPED_DIRS):
			continue
		_collect_tile_sets(p_project_dir, relative.path_join(sub), out)


## The layers painted with tiles (not the data layers), in drawing order.
func tile_layers() -> Array[Layer]:
	var out: Array[Layer] = []
	for item: Layer in layers:
		if not item.data:
			out.append(item)
	return out


## Whether `layer_name` can name a new or renamed layer: a node name not used by another child of
## the map's root.
func can_name_layer(layer_name: String, renaming: Layer = null) -> bool:
	if layer_name.strip_edges().is_empty() or layer_name != layer_name.validate_node_name():
		return false
	for node: TGodotText.Section in text.of_kind("node"):
		if node.attribute("parent") == "." and node.attribute("name") == layer_name and (renaming == null or renaming.section != node):
			return false
	return true


## The layer editing below changes the map's file at once and writes it (the caller saves pending
## edits first and opens the map again after): `TMapHistory` does not undo it.

## Adds an empty tile layer painted with the tile set at `tile_set_path`, drawn just over `under`
## (null: under every other tile layer), over the characters when `above`.
func add_layer(layer_name: String, tile_set_path: String, above: bool, under: Layer) -> Error:
	if not can_name_layer(layer_name):
		return ERR_ALREADY_EXISTS
	var tile_set_id: String = ext_id("TileSet", tile_set_path)
	var block: PackedStringArray = ["[node name=\"%s\" type=\"TileMapLayer\" parent=\".\"]" % layer_name]
	if above:
		block.append("z_index = 1")
	block.append_array(["tile_set = ExtResource(\"%s\")" % tile_set_id, ""])
	var at: int = -1
	if under != null and under.section != null:
		at = under.section.end
	else:
		for item: Layer in tile_layers():
			if item.section != null:
				at = item.section.start
				break
	if at < 0:
		at = text.of_kind("node")[0].end
	insert_text_lines(at, block)
	return text.save()


## Removes a tile layer and its cells.
func remove_layer(item: Layer) -> Error:
	if item == null or item.data or item.section == null:
		return ERR_INVALID_PARAMETER
	var lines: PackedStringArray = text.lines
	for i: int in range(item.section.end - 1, item.section.start - 1, -1):
		lines.remove_at(i)
	text.lines = lines
	reparse()
	return text.save()


func rename_layer(item: Layer, new_name: String) -> Error:
	if item == null or item.data or item.section == null:
		return ERR_INVALID_PARAMETER
	if new_name == item.name:
		return OK
	if not can_name_layer(new_name, item):
		return ERR_ALREADY_EXISTS
	text.lines[item.section.start] = text.lines[item.section.start].replace("name=\"%s\"" % item.name, "name=\"%s\"" % new_name)
	reparse()
	return text.save()


## Moves a tile layer `steps` places in the drawing order among the tile layers (positive: drawn
## later, over the others).
func move_layer(item: Layer, steps: int) -> Error:
	var order: Array[Layer] = tile_layers()
	var from: int = order.find(item)
	var to: int = clampi(from + steps, 0, order.size() - 1)
	if from < 0 or item.section == null or to == from:
		return ERR_INVALID_PARAMETER if from < 0 else OK
	var block: PackedStringArray = text.lines.slice(item.section.start, item.section.end)
	var target: Layer = order[to]
	var lines: PackedStringArray = text.lines
	var insert_at: int = target.section.end if to > from else target.section.start
	for i: int in range(item.section.end - 1, item.section.start - 1, -1):
		lines.remove_at(i)
	if insert_at > item.section.start:
		insert_at -= block.size()
	text.lines = lines.slice(0, insert_at) + block + lines.slice(insert_at)
	reparse()
	return text.save()


## Paints a tile layer with another tile set (its cells stay: they name the new set's tiles).
func set_layer_tile_set(item: Layer, tile_set_path: String) -> Error:
	if item == null or item.data or item.section == null:
		return ERR_INVALID_PARAMETER
	var tile_set_id: String = ext_id("TileSet", tile_set_path)
	text.set_property(item.section, "tile_set", "ExtResource(\"%s\")" % tile_set_id)
	return text.save()


## Draws a tile layer see-through (`modulate`'s alpha; 1 removes the line).
func set_layer_opacity(item: Layer, alpha: float) -> Error:
	if item == null or item.data or item.section == null:
		return ERR_INVALID_PARAMETER
	var lines: PackedStringArray = text.lines
	for i: int in range(item.section.start + 1, item.section.end):
		if lines[i].begins_with("modulate = "):
			lines.remove_at(i)
			break
	text.lines = lines
	reparse()
	if alpha < 0.999:
		text.set_property(item.section, "modulate", "Color(1, 1, 1, %s)" % str(snappedf(clampf(alpha, 0.0, 1.0), 0.01)))
	return text.save()


## Copies a tile layer, its cells and settings, as `copy_name` just over it.
func duplicate_layer(item: Layer, copy_name: String) -> Error:
	if item == null or item.data or item.section == null:
		return ERR_INVALID_PARAMETER
	if not can_name_layer(copy_name):
		return ERR_ALREADY_EXISTS
	var block: PackedStringArray = text.lines.slice(item.section.start, item.section.end)
	var header: String = block[0].replace("name=\"%s\"" % item.name, "name=\"%s\"" % copy_name)
	var unique: RegEx = RegEx.create_from_string(" unique_id=\\d+")
	block[0] = unique.sub(header, "")
	if block[block.size() - 1] != "":
		block.append("")
	insert_text_lines(item.section.end, block)
	return text.save()


## Draws a tile layer over the characters (`z_index` 1) or under them (no `z_index`, 0).
func set_layer_above(item: Layer, above: bool) -> Error:
	if item == null or item.data or item.section == null:
		return ERR_INVALID_PARAMETER
	var lines: PackedStringArray = text.lines
	for i: int in range(item.section.start + 1, item.section.end):
		if lines[i].begins_with("z_index = "):
			lines.remove_at(i)
			break
	text.lines = lines
	reparse()
	if above:
		text.set_property(item.section, "z_index", "1")
	return text.save()


static func _same(a: TTileCells.Tile, b: TTileCells.Tile) -> bool:
	return (a == null and b == null) or (a != null and a.equals(b))


func layer(layer_name: String) -> Layer:
	for item: Layer in layers:
		if item.name == layer_name:
			return item
	return null


static func _is_map(p_text: TGodotText) -> bool:
	var nodes: Array[TGodotText.Section] = p_text.of_kind("node")
	if nodes.is_empty():
		return false
	var script: TGodotText.Section = p_text.ext_resource(TGodotText.reference_id(nodes[0].property("script")))
	return script != null and script.attribute("path").ends_with(MAP_SCRIPT)


static func _collect(p_project_dir: String, relative: String, out: PackedStringArray) -> void:
	var dir: String = p_project_dir.path_join(relative)
	for file: String in DirAccess.get_files_at(dir):
		if file.get_extension() == "tscn":
			var content: String = _head(dir.path_join(file))
			if content.contains(MAP_SCRIPT):
				var map_res_path: String = "res://" + relative.path_join(file).trim_prefix("/")
				var loaded: TGodotText = TGodotText.open(dir.path_join(file))
				if loaded != null and _is_map(loaded):
					out.append(map_res_path)
	for sub: String in DirAccess.get_directories_at(dir):
		if sub.begins_with(".") or (relative.is_empty() and sub in SKIPPED_DIRS):
			continue
		_collect(p_project_dir, relative.path_join(sub), out)


## The first lines of a file: enough to see the scripts a scene uses.
static func _head(file: String) -> String:
	var handle: FileAccess = FileAccess.open(file, FileAccess.READ)
	if handle == null:
		return ""
	var content: String = handle.get_buffer(mini(handle.get_length(), 8192)).get_string_from_utf8()
	handle.close()
	return content
