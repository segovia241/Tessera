class_name TEditorTileSet
extends RefCounted
## A project's `TileSet` (`.tres`) as the map editor draws it: its tile size and, per atlas source,
## the texture (loaded from the project's image files) and how its cells are laid out. Tile sets
## made in code (the data layers' generated tiles, embedded images) are not read here.

## One atlas source: its texture and the layout of its cells.
class Source:
	extends RefCounted
	var texture: Texture2D = null
	var region_size: Vector2i = Vector2i(16, 16)
	var margins: Vector2i = Vector2i.ZERO
	var separation: Vector2i = Vector2i.ZERO
	## The atlas cells that hold a tile (`x:y/0 = 0` lines).
	var tiles: Array[Vector2i] = []

	## Where the tile at `atlas` is in the texture.
	func region(atlas: Vector2i) -> Rect2:
		return Rect2(Vector2(margins + atlas * (region_size + separation)), Vector2(region_size))

	## How many cells the texture holds across and down.
	func grid_size() -> Vector2i:
		if texture == null:
			return Vector2i.ZERO
		var step: Vector2i = region_size + separation
		return Vector2i((texture.get_width() - margins.x + separation.x) / maxi(1, step.x),
			(texture.get_height() - margins.y + separation.y) / maxi(1, step.y))

var path: String = ""
var tile_size: Vector2i = Vector2i(16, 16)
var sources: Dictionary[int, Source] = {}

static var _cache: Dictionary[String, TEditorTileSet] = {}
static var _tile_line: RegEx = null


## The data layers' tile set (`TDataTiles`, made in code, as the game makes it): source 0 the
## collision tiles (column = elevation, row 0 walkable, row 1 blocked), source 1 a tile per
## registered behavior. Their pictures carry the labels the Godot editor overlay shows.
static func data(tile_size: Vector2i) -> TEditorTileSet:
	var key: String = "data:%d" % tile_size.x
	if _cache.has(key):
		return _cache[key]
	TGameBoot.ensure()
	var tile_set: TEditorTileSet = TEditorTileSet.new()
	tile_set.path = key
	tile_set.tile_size = tile_size
	var collision: Source = Source.new()
	collision.texture = TDataTiles.atlas(tile_size.x, TDataTiles.SOURCE_COLLISION)
	collision.region_size = tile_size
	for row: int in 2:
		for elevation: int in TDataTiles.ELEVATIONS:
			collision.tiles.append(Vector2i(elevation, row))
	tile_set.sources[TDataTiles.SOURCE_COLLISION] = collision
	var behaviors: Source = Source.new()
	behaviors.texture = TDataTiles.atlas(tile_size.x, TDataTiles.SOURCE_BEHAVIOR)
	behaviors.region_size = tile_size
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
		for key: String in resource.properties:
			if key.begins_with("sources/"):
				var source_section: TGodotText.Section = text.sub_resource(TGodotText.reference_id(resource.properties[key]))
				var source: Source = _read_source(project_dir, text, source_section, tile_set.tile_size)
				if source != null:
					tile_set.sources[key.get_slice("/", 1).to_int()] = source
	_cache[file] = tile_set
	return tile_set


static func forget() -> void:
	_cache.clear()


static func _read_source(project_dir: String, text: TGodotText, section: TGodotText.Section, tile_size: Vector2i) -> Source:
	if section == null or section.attribute("type") != "TileSetAtlasSource":
		return null
	var source: Source = Source.new()
	source.region_size = TGodotText.vector2i(section.property("texture_region_size", ""), tile_size)
	source.margins = TGodotText.vector2i(section.property("margins", ""), Vector2i.ZERO)
	source.separation = TGodotText.vector2i(section.property("separation", ""), Vector2i.ZERO)
	var texture: TGodotText.Section = text.ext_resource(TGodotText.reference_id(section.property("texture")))
	if texture != null:
		var image: Image = Image.load_from_file(TGodotText.project_file(project_dir, texture.attribute("path")))
		if image != null and not image.is_empty():
			source.texture = ImageTexture.create_from_image(image)
	if _tile_line == null:
		_tile_line = RegEx.create_from_string("^(\\d+):(\\d+)/0$")
	for key: String in section.properties:
		var found: RegExMatch = _tile_line.search(key)
		if found != null:
			source.tiles.append(Vector2i(found.get_string(1).to_int(), found.get_string(2).to_int()))
	return source
