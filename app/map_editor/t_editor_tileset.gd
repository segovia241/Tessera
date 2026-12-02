class_name TEditorTileSet
extends RefCounted
## A project's `TileSet` (`.tres`) as the map editor draws it: its tile size and, per atlas source,
## the texture (loaded from the project's image files) and how its cells are laid out. Tile sets
## made in code (the data layers' generated tiles, embedded images) are not read here.
@warning_ignore_start("integer_division")

## One atlas source: its texture and the layout of its cells.
class Source:
	extends RefCounted
	var texture: Texture2D = null
	## The project path of the sheet's image ("" for the data layers' drawn pages).
	var image_path: String = ""
	var region_size: Vector2i = Vector2i(16, 16)
	var margins: Vector2i = Vector2i.ZERO
	var separation: Vector2i = Vector2i.ZERO
	## The atlas cells that hold a tile (`x:y/0 = 0` lines).
	var tiles: Array[Vector2i] = []
	## Animated tiles (Godot's tile animation): atlas cell -> {durations (seconds per frame),
	## separation (cells between frames), columns (0: one row), speed}.
	var animations: Dictionary[Vector2i, Dictionary] = {}
	## The behavior a tile gives the cell it is on (its custom data `behavior`, as the tile set
	## writes it: a name such as "water", or an id), by atlas cell; tiles without one are not here.
	var behaviors: Dictionary[Vector2i, String] = {}

	## Where the tile at `atlas` is in the texture.
	func region(atlas: Vector2i) -> Rect2:
		return Rect2(Vector2(margins + atlas * (region_size + separation)), Vector2(region_size))

	## Where the tile at `atlas` is at `seconds` of its animation (the tile itself when still).
	func region_at(atlas: Vector2i, seconds: float) -> Rect2:
		var animation: Dictionary = animations.get(atlas, {})
		if animation.is_empty():
			return region(atlas)
		var durations: PackedFloat32Array = animation["durations"]
		var total: float = 0.0
		for d: float in durations:
			total += d
		if total <= 0.0:
			return region(atlas)
		var t: float = fmod(seconds * float(animation.get("speed", 1.0)), total)
		var frame: int = 0
		while frame < durations.size() - 1 and t >= durations[frame]:
			t -= durations[frame]
			frame += 1
		var gap: Vector2i = animation.get("separation", Vector2i.ZERO)
		var columns: int = int(animation.get("columns", 0))
		var step: Vector2i = Vector2i.ONE + gap
		var offset: Vector2i = Vector2i(frame * step.x, 0) if columns <= 0 else Vector2i((frame % columns) * step.x, (frame / columns) * step.y)
		return region(atlas + offset)

	## How many cells the texture holds across and down.
	func grid_size() -> Vector2i:
		if texture == null:
			return Vector2i.ZERO
		var step: Vector2i = region_size + separation
		return Vector2i((texture.get_width() - margins.x + separation.x) / maxi(1, step.x),
			(texture.get_height() - margins.y + separation.y) / maxi(1, step.y))

## Where animated tile sheets added by the editor go in a project.
const ANIMATED_DIR: String = "res://assets/tiles/animated"
## Where tile sheets added by the editor go in a project.
const ATLAS_DIR: String = "res://assets/tiles/atlases"
## Emerald's tile animation step (16 frames at 60 Hz), the default for a new animated tile.
const DEFAULT_FRAME_SECONDS: float = 0.26666668

var path: String = ""
var tile_size: Vector2i = Vector2i(16, 16)
var last_error: String = ""
var sources: Dictionary[int, Source] = {}

static var _cache: Dictionary[String, TEditorTileSet] = {}
static var _tile_line: RegEx = null
static var _animation_line: RegEx = null
static var _custom_line: RegEx = null


## The data layers' tile set (`TDataTiles`, made in code, as the game makes it): source 0 the
## collision tiles (column = elevation, row 0 walkable, row 1 blocked), source 1 a tile per
## registered behavior. Their pictures carry the labels the Godot editor overlay shows.
static func data(p_tile_size: Vector2i) -> TEditorTileSet:
	var key: String = "data:%d" % p_tile_size.x
	if _cache.has(key):
		return _cache[key]
	TGameBoot.ensure()
	var tile_set: TEditorTileSet = TEditorTileSet.new()
	tile_set.path = key
	tile_set.tile_size = p_tile_size
	var collision: Source = Source.new()
	collision.texture = TDataTiles.atlas(p_tile_size.x, TDataTiles.SOURCE_COLLISION)
	collision.region_size = p_tile_size
	for row: int in 2:
		for elevation: int in TDataTiles.ELEVATIONS:
			collision.tiles.append(Vector2i(elevation, row))
	tile_set.sources[TDataTiles.SOURCE_COLLISION] = collision
	var behaviors: Source = Source.new()
	behaviors.texture = TDataTiles.atlas(p_tile_size.x, TDataTiles.SOURCE_BEHAVIOR)
	behaviors.region_size = p_tile_size
	for id: int in TDataTiles.behavior_ids():
		behaviors.tiles.append(TDataTiles.behavior_coords(id))
	tile_set.sources[TDataTiles.SOURCE_BEHAVIOR] = behaviors
	_cache[key] = tile_set
	return tile_set


## Loads the tile set at `res_path` of the project (kept until `forget`).
static func load_from(project_dir: String, res_path: String) -> TEditorTileSet:
	var file: String = TGodotText.project_file(project_dir, res_path)
	if _cache.has(file):
		return _cache[file]
	var text: TGodotText = TGodotText.open(file)
	if text == null:
		return null
	var tile_set: TEditorTileSet = TEditorTileSet.new()
	tile_set.path = res_path
	var resource: TGodotText.Section = text.resource()
	if resource != null:
		tile_set.tile_size = TGodotText.vector2i(resource.property("tile_size", "Vector2i(16, 16)"), Vector2i(16, 16))
		var behavior_data: int = -1
		for key: String in resource.properties:
			if key.begins_with("custom_data_layer_") and key.ends_with("/name") and resource.properties[key].strip_edges().trim_prefix("\"").trim_suffix("\"") == TesseraMap.DATA_BEHAVIOR:
				behavior_data = key.trim_prefix("custom_data_layer_").get_slice("/", 0).to_int()
		for key: String in resource.properties:
			if key.begins_with("sources/"):
				var source_section: TGodotText.Section = text.sub_resource(TGodotText.reference_id(resource.properties[key]))
				var source: Source = _read_source(project_dir, text, source_section, tile_set.tile_size, behavior_data)
				if source != null:
					tile_set.sources[key.get_slice("/", 1).to_int()] = source
	_cache[file] = tile_set
	return tile_set


static func forget() -> void:
	_cache.clear()


static func _read_source(project_dir: String, text: TGodotText, section: TGodotText.Section, p_tile_size: Vector2i, behavior_data: int = -1) -> Source:
	if section == null or section.attribute("type") != "TileSetAtlasSource":
		return null
	var source: Source = Source.new()
	source.region_size = TGodotText.vector2i(section.property("texture_region_size", ""), p_tile_size)
	source.margins = TGodotText.vector2i(section.property("margins", ""), Vector2i.ZERO)
	source.separation = TGodotText.vector2i(section.property("separation", ""), Vector2i.ZERO)
	var texture: TGodotText.Section = text.ext_resource(TGodotText.reference_id(section.property("texture")))
	if texture != null:
		var image: Image = Image.load_from_file(TGodotText.project_file(project_dir, texture.attribute("path")))
		if image != null and not image.is_empty():
			source.texture = ImageTexture.create_from_image(image)
			source.image_path = texture.attribute("path")
	if _tile_line == null:
		_tile_line = RegEx.create_from_string("^(\\d+):(\\d+)/0$")
		_animation_line = RegEx.create_from_string("^(\\d+):(\\d+)/animation_(frame_(\\d+)/duration|separation|columns|speed)$")
		_custom_line = RegEx.create_from_string("^(\\d+):(\\d+)/0/custom_data_(\\d+)$")
	for key: String in section.properties:
		var found: RegExMatch = _tile_line.search(key)
		if found != null:
			source.tiles.append(Vector2i(found.get_string(1).to_int(), found.get_string(2).to_int()))
			continue
		var custom: RegExMatch = _custom_line.search(key)
		if custom != null:
			if behavior_data >= 0 and custom.get_string(3).to_int() == behavior_data:
				var cell_of: Vector2i = Vector2i(custom.get_string(1).to_int(), custom.get_string(2).to_int())
				source.behaviors[cell_of] = section.properties[key].strip_edges().trim_prefix("\"").trim_suffix("\"")
			continue
		var animated: RegExMatch = _animation_line.search(key)
		if animated == null:
			continue
		var cell: Vector2i = Vector2i(animated.get_string(1).to_int(), animated.get_string(2).to_int())
		if not source.animations.has(cell):
			source.animations[cell] = {"durations": PackedFloat32Array(), "separation": Vector2i.ZERO, "columns": 0, "speed": 1.0}
		var animation: Dictionary = source.animations[cell]
		var value: String = section.properties[key]
		if not animated.get_string(4).is_empty():
			var index: int = animated.get_string(4).to_int()
			var durations: PackedFloat32Array = animation["durations"]
			if durations.size() <= index:
				durations.resize(index + 1)
			durations[index] = value.to_float()
			animation["durations"] = durations
		elif animated.get_string(3) == "separation":
			animation["separation"] = TGodotText.vector2i(value)
		elif animated.get_string(3) == "columns":
			animation["columns"] = value.to_int()
		else:
			animation["speed"] = value.to_float()
	return source


## Adds an animated tile (or block) to the tile set from a sprite sheet: `file` holds `frames`
## frames of `frame_size` pixels in a row (a multiple of the tile size). The sheet is copied into
## the project (`ANIMATED_DIR`), the tile set file gets a new atlas source whose first frame's tiles
## play the row (Godot's tile animation, `animation_separation` for blocks), each frame `duration`
## seconds. Returns the new source id, or -1 (and `last_error`).
func add_animated(project_dir: String, file: String, frame_size: Vector2i, frames: int, duration: float) -> int:
	last_error = ""
	var image: Image = Image.load_from_file(file)
	if image == null or image.is_empty():
		last_error = "APP_EDITOR_ANIM_ERROR_READ"
		return -1
	if frame_size.x <= 0 or frame_size.y <= 0 or frame_size.x % tile_size.x != 0 or frame_size.y % tile_size.y != 0 \
			or frames < 1 or frame_size.x * frames > image.get_width() or frame_size.y > image.get_height():
		last_error = "APP_EDITOR_ANIM_ERROR_SIZE"
		return -1
	var text: TGodotText = TGodotText.open(TGodotText.project_file(project_dir, path))
	if text == null or text.resource() == null:
		last_error = "APP_EDITOR_ANIM_ERROR_TILESET"
		return -1
	var base: String = file.get_file().get_basename().to_snake_case().validate_filename()
	var target: String = ANIMATED_DIR.path_join(base + ".png")
	var n: int = 2
	while FileAccess.file_exists(TGodotText.project_file(project_dir, target)):
		target = ANIMATED_DIR.path_join("%s_%d.png" % [base, n])
		n += 1
	DirAccess.make_dir_recursive_absolute(TGodotText.project_file(project_dir, target).get_base_dir())
	image.save_png(TGodotText.project_file(project_dir, target))
	var id: int = 0
	for existing: int in sources:
		id = maxi(id, existing + 1)
	var tag: String = "anim_%s_%d" % [target.get_file().get_basename(), id]
	var ext_at: int = 0
	for section: TGodotText.Section in text.of_kind("ext_resource"):
		ext_at = section.end
	if ext_at == 0:
		ext_at = 1
	text.insert_lines(ext_at, PackedStringArray(["[ext_resource type=\"Texture2D\" path=\"%s\" id=\"%s\"]" % [target, tag]]))
	var block: Vector2i = Vector2i(frame_size.x / tile_size.x, frame_size.y / tile_size.y)
	var source_lines: PackedStringArray = ["", "[sub_resource type=\"TileSetAtlasSource\" id=\"TileSetAtlasSource_%s\"]" % tag,
		"texture = ExtResource(\"%s\")" % tag]
	var added: Source = Source.new()
	added.texture = ImageTexture.create_from_image(image)
	added.image_path = target
	added.region_size = tile_size
	var durations: PackedFloat32Array = PackedFloat32Array()
	for i: int in frames:
		durations.append(duration)
	for y: int in block.y:
		for x: int in block.x:
			var cell: String = "%d:%d" % [x, y]
			if block.x > 1:
				source_lines.append("%s/animation_separation = Vector2i(%d, 0)" % [cell, block.x - 1])
			for i: int in frames:
				source_lines.append("%s/animation_frame_%d/duration = %s" % [cell, i, str(duration)])
			source_lines.append("%s/0 = 0" % cell)
			added.tiles.append(Vector2i(x, y))
			added.animations[Vector2i(x, y)] = {"durations": durations, "separation": Vector2i(block.x - 1, 0), "columns": 0, "speed": 1.0}
	text.insert_lines(text.resource().start, source_lines)
	text.set_property(text.resource(), "sources/%d" % id, "SubResource(\"TileSetAtlasSource_%s\")" % tag)
	var header: TGodotText.Section = text.sections[0]
	if header.attributes.has("load_steps"):
		text.lines[header.start] = text.lines[header.start].replace("load_steps=%s" % header.attribute("load_steps"), "load_steps=%d" % (header.attribute("load_steps").to_int() + 2))
	if text.save() != OK:
		last_error = "APP_EDITOR_ANIM_ERROR_TILESET"
		return -1
	sources[id] = added
	return id


## Adds a sheet of tiles (an atlas PNG) to the tile set: `file` is copied into the project
## (`ATLAS_DIR`) and the tile set file gets a new atlas source of `tile_size` tiles, one for each cell
## of the sheet that is not fully clear (a part past the last whole tile is left out). Returns the new
## source id, or -1 (and `last_error`).
func add_atlas(project_dir: String, file: String) -> int:
	last_error = ""
	var image: Image = Image.load_from_file(file)
	if image == null or image.is_empty():
		last_error = "APP_EDITOR_ANIM_ERROR_READ"
		return -1
	var grid: Vector2i = Vector2i(image.get_width() / tile_size.x, image.get_height() / tile_size.y)
	if grid.x < 1 or grid.y < 1:
		last_error = "APP_EDITOR_ATLAS_ERROR_SIZE"
		return -1
	var text: TGodotText = TGodotText.open(TGodotText.project_file(project_dir, path))
	if text == null or text.resource() == null:
		last_error = "APP_EDITOR_ANIM_ERROR_TILESET"
		return -1
	var base: String = file.get_file().get_basename().to_snake_case().validate_filename()
	var target: String = ATLAS_DIR.path_join(base + ".png")
	var n: int = 2
	while FileAccess.file_exists(TGodotText.project_file(project_dir, target)):
		target = ATLAS_DIR.path_join("%s_%d.png" % [base, n])
		n += 1
	DirAccess.make_dir_recursive_absolute(TGodotText.project_file(project_dir, target).get_base_dir())
	image.save_png(TGodotText.project_file(project_dir, target))
	var id: int = 0
	for existing: int in sources:
		id = maxi(id, existing + 1)
	var tag: String = "atlas_%s_%d" % [target.get_file().get_basename(), id]
	var ext_at: int = 0
	for section: TGodotText.Section in text.of_kind("ext_resource"):
		ext_at = section.end
	if ext_at == 0:
		ext_at = 1
	text.insert_lines(ext_at, PackedStringArray(["[ext_resource type=\"Texture2D\" path=\"%s\" id=\"%s\"]" % [target, tag]]))
	var source_lines: PackedStringArray = ["", "[sub_resource type=\"TileSetAtlasSource\" id=\"TileSetAtlasSource_%s\"]" % tag,
		"texture = ExtResource(\"%s\")" % tag, "texture_region_size = Vector2i(%d, %d)" % [tile_size.x, tile_size.y]]
	var added: Source = Source.new()
	added.texture = ImageTexture.create_from_image(image)
	added.image_path = target
	added.region_size = tile_size
	var used: Image = image.duplicate() as Image
	used.convert(Image.FORMAT_RGBA8)
	for y: int in grid.y:
		for x: int in grid.x:
			if used.get_region(Rect2i(Vector2i(x, y) * tile_size, tile_size)).is_invisible():
				continue
			source_lines.append("%d:%d/0 = 0" % [x, y])
			added.tiles.append(Vector2i(x, y))
	if added.tiles.is_empty():
		last_error = "APP_EDITOR_ATLAS_ERROR_EMPTY"
		return -1
	text.insert_lines(text.resource().start, source_lines)
	text.set_property(text.resource(), "sources/%d" % id, "SubResource(\"TileSetAtlasSource_%s\")" % tag)
	var header: TGodotText.Section = text.sections[0]
	if header.attributes.has("load_steps"):
		text.lines[header.start] = text.lines[header.start].replace("load_steps=%s" % header.attribute("load_steps"), "load_steps=%d" % (header.attribute("load_steps").to_int() + 2))
	if text.save() != OK:
		last_error = "APP_EDITOR_ANIM_ERROR_TILESET"
		return -1
	sources[id] = added
	return id


## The frames a sprite sheet probably holds: square frames as tall as the image when its width is a
## multiple of its height, else one frame. Returns (frame size in pixels, frame count).
static func guess_frames(image: Image) -> Array:
	var w: int = image.get_width()
	var h: int = image.get_height()
	if h > 0 and w > h and w % h == 0:
		return [Vector2i(h, h), w / h]
	return [Vector2i(w, h), 1]


## Whether any tile of the set is animated.
func has_animations() -> bool:
	for id: int in sources:
		if not sources[id].animations.is_empty():
			return true
	return false
