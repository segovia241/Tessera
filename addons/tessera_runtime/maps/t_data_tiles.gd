@tool
class_name TDataTiles
extends RefCounted
## The tile set of the data layers of a map (the "Collision" and "Behavior" TileMapLayers of a
## [TesseraMap]): readable tiles, a colour and a label per value, that say what a cell is instead of
## how it looks. Source 0 holds the collision tiles (column = elevation 0..15, row 0 walkable, row 1
## blocked, the layout of Porymap's collision selector and of the earlier collision tile set) and
## source 1 one tile per registered [TBehavior], at column id % 8, row id / 8. Every tile has the
## custom data `data_fields`, the fields it sets (FIELD_BLOCKED, FIELD_ELEVATION, FIELD_BEHAVIOR),
## so a data layer only overrides what its tiles say. Build it with [method build] or the tool
## `tools/maps/make_data_tiles.gd`, which writes it as a .tres.
@warning_ignore_start("integer_division")

const DATA_BLOCKED: String = "blocked"
const DATA_ELEVATION: String = "elevation"
const DATA_BEHAVIOR: String = "behavior"
const DATA_FIELDS: String = "data_fields"
const FIELD_BLOCKED: int = 1
const FIELD_ELEVATION: int = 2
const FIELD_BEHAVIOR: int = 4
const FIELDS_COLLISION: int = FIELD_BLOCKED | FIELD_ELEVATION
const SOURCE_COLLISION: int = 0
const SOURCE_BEHAVIOR: int = 1
const BEHAVIOR_COLUMNS: int = 8
const ELEVATIONS: int = 16
const FILL_ALPHA: float = 0.5
const BLOCKED_COLOR: Color = Color(0.86, 0.12, 0.12)
const INK: Color = Color(1.0, 1.0, 1.0)
const OUTLINE: Color = Color(0.05, 0.05, 0.08)

const GLYPHS: Dictionary[String, String] = {
	"0": "111101101101111", "1": "010110010010111", "2": "111001111100111", "3": "111001011001111",
	"4": "101101111001001", "5": "111100111001111", "6": "111100111101111", "7": "111001001010010",
	"8": "111101111101111", "9": "111101111001111", "A": "010101111101101", "B": "110101110101110",
	"C": "011100100100011", "D": "110101101101110", "E": "111100110100111", "F": "111100110100100",
	"G": "011100101101011", "H": "101101111101101", "I": "111010010010111", "J": "001001001101010",
	"K": "101101110101101", "L": "100100100100111", "M": "101111111101101", "N": "110101101101101",
	"O": "010101101101010", "P": "110101110100100", "Q": "010101101110011", "R": "110101110101101",
	"S": "011100010001110", "T": "111010010010010", "U": "101101101101111", "V": "101101101101010",
	"W": "101101111111101", "X": "101101010101101", "Y": "101101010010010", "Z": "111001010100111",
	"^": "010111010010010", "v": "010010010111010", "<": "001011111011001", ">": "100110111110100",
	"-": "000000111000000", "_": "000000000000111", " ": "000000000000000",
}

const ARROWS: Dictionary[String, String] = {"down": "v", "up": "^", "left": "<", "right": ">"}

static var _labels: Dictionary[String, String] = {}
static var _atlases: Dictionary[String, Texture2D] = {}
static var _colors: Dictionary[String, Color] = {}


## Sets the label (up to two lines of four characters, separated by "\n") and the colour of the
## tile of a behavior. Modules call it for their behaviors; unknown ones get a label from their
## name and a colour from its hash.
static func set_style(behavior_name: String, label: String, color: Color) -> void:
	_labels[behavior_name.strip_edges().to_lower()] = label.to_upper()
	_colors[behavior_name.strip_edges().to_lower()] = color


static func label_of(id: int) -> String:
	var behavior_name: String = TBehavior.name_of(id)
	if _labels.has(behavior_name):
		return _labels[behavior_name]
	var dir: String = _direction_suffix(behavior_name)
	if behavior_name == "normal":
		return "NORM"
	if behavior_name == "tall_grass":
		return "GRAS"
	if behavior_name == "water":
		return "WATR"
	if behavior_name == "water_edge":
		return "WATR\nEDGE"
	if behavior_name == "shore":
		return "SHOR"
	if behavior_name == "lava":
		return "LAVA"
	if behavior_name == "lava_edge":
		return "LAVA\nEDGE"
	if behavior_name == "waterfall":
		return "WATR\nFALL"
	if behavior_name == "dry_grass":
		return "DRY\nGRAS"
	if behavior_name == "no_run":
		return "NO\nRUN"
	if behavior_name == "ice":
		return "ICE"
	if behavior_name == "counter":
		return "CNTR"
	if behavior_name.begins_with("ledge_") and dir != "":
		return "LDG\n" + ARROWS[dir]
	if behavior_name.begins_with("force_") and dir != "":
		return "FRC\n" + ARROWS[dir]
	if behavior_name.begins_with("wall_"):
		var sides: String = ""
		for part: String in behavior_name.trim_prefix("wall_").split("_"):
			sides += ARROWS.get(part, "")
		return "WL\n" + sides
	var letters: String = ""
	for i: int in behavior_name.length():
		var c: String = behavior_name[i].to_upper()
		if GLYPHS.has(c) and c != " " and c != "_":
			letters += c
	if letters.is_empty():
		letters = str(id)
	if letters.length() <= 4:
		return letters
	return letters.substr(0, 4) + "\n" + letters.substr(4, 4)


static func color_of(id: int) -> Color:
	var behavior_name: String = TBehavior.name_of(id)
	if _colors.has(behavior_name):
		return _colors[behavior_name]
	var f: int = TBehavior.flags(id)
	if behavior_name == "normal":
		return Color(0.55, 0.55, 0.6)
	if behavior_name == "shore":
		return Color(0.85, 0.75, 0.45)
	if behavior_name == "dry_grass":
		return Color(0.8, 0.68, 0.2)
	if behavior_name == "sand":
		return Color(0.93, 0.83, 0.55)
	if behavior_name == "deep_snow":
		return Color(0.88, 0.93, 1.0)
	if behavior_name == "mud":
		return Color(0.45, 0.33, 0.2)
	if behavior_name == "deep_sand":
		return Color(0.85, 0.62, 0.35)
	if f & TBehavior.F_LAVA:
		return Color(0.95, 0.55, 0.1) if f & TBehavior.F_SHORE else Color(0.9, 0.25, 0.05)
	if f & TBehavior.F_SHORE:
		return Color(0.35, 0.75, 0.95)
	if f & TBehavior.F_WATER:
		return Color(0.15, 0.45, 0.95)
	if f & TBehavior.F_GRASS:
		return Color(0.2, 0.7, 0.25)
	if f & TBehavior.F_NO_RUN:
		return Color(0.9, 0.75, 0.1)
	if f & TBehavior.F_SLIDE:
		return Color(0.35, 0.85, 0.95)
	if f & TBehavior.F_LEDGE:
		return Color(0.6, 0.4, 0.2)
	if f & TBehavior.F_FORCE:
		return Color(0.6, 0.3, 0.85)
	if f & TBehavior.F_COUNTER:
		return Color(0.75, 0.6, 0.4)
	if f & (TBehavior.F_WALL_DOWN | TBehavior.F_WALL_UP | TBehavior.F_WALL_LEFT | TBehavior.F_WALL_RIGHT):
		return Color(0.95, 0.5, 0.1)
	return Color.from_hsv(float(behavior_name.hash() & 0xff) / 256.0, 0.6, 0.85)


static func collision_color(elevation: int) -> Color:
	return Color.from_hsv(float(clampi(elevation, 0, 15)) / 16.0, 0.55, 0.9)


static func collision_coords(blocked: bool, elevation: int) -> Vector2i:
	return Vector2i(clampi(elevation, 0, ELEVATIONS - 1), 1 if blocked else 0)


static func behavior_coords(id: int) -> Vector2i:
	return Vector2i(id % BEHAVIOR_COLUMNS, id / BEHAVIOR_COLUMNS)


static func behavior_at_coords(coords: Vector2i) -> int:
	return coords.y * BEHAVIOR_COLUMNS + coords.x


## Every registered behavior id, built-in and from modules, in id order.
static func behavior_ids() -> PackedInt32Array:
	return TBehavior.ids()


## A data tile set with the collision tiles and a tile for each behavior of `ids` (all registered
## behaviors when empty), drawn at `tile_size` pixels.
static func build(tile_size: int = 16, ids: PackedInt32Array = PackedInt32Array()) -> TileSet:
	var list: PackedInt32Array = ids if not ids.is_empty() else behavior_ids()
	var ts: TileSet = TileSet.new()
	ts.tile_size = Vector2i(tile_size, tile_size)
	add_data_layers(ts)
	var collision: TileSetAtlasSource = TileSetAtlasSource.new()
	collision.texture = texture_of(collision_image(tile_size))
	collision.texture_region_size = Vector2i(tile_size, tile_size)
	ts.add_source(collision, SOURCE_COLLISION)
	for row: int in 2:
		for e: int in ELEVATIONS:
			var coords: Vector2i = Vector2i(e, row)
			collision.create_tile(coords)
			var data: TileData = collision.get_tile_data(coords, 0)
			data.set_custom_data(DATA_BLOCKED, row == 1)
			data.set_custom_data(DATA_ELEVATION, e)
			data.set_custom_data(DATA_FIELDS, FIELDS_COLLISION)
	var behaviors: TileSetAtlasSource = TileSetAtlasSource.new()
	behaviors.texture = texture_of(behavior_image(tile_size, list))
	behaviors.texture_region_size = Vector2i(tile_size, tile_size)
	ts.add_source(behaviors, SOURCE_BEHAVIOR)
	for id: int in list:
		var coords: Vector2i = behavior_coords(id)
		behaviors.create_tile(coords)
		var data: TileData = behaviors.get_tile_data(coords, 0)
		data.set_custom_data(DATA_BEHAVIOR, TBehavior.name_of(id))
		data.set_custom_data(DATA_FIELDS, FIELD_BEHAVIOR)
	return ts


## A lossless texture that is stored compressed inside the tile set file, so a data tile set is one
## file that needs no import.
static func texture_of(img: Image) -> Texture2D:
	var tex: PortableCompressedTexture2D = PortableCompressedTexture2D.new()
	tex.keep_compressed_buffer = true
	tex.create_from_image(img, PortableCompressedTexture2D.COMPRESSION_MODE_LOSSLESS)
	return tex


## The picture of a source of the data tile set at `tile_size`, with every registered behavior,
## cached (the editor overlay draws from it).
static func atlas(tile_size: int, source: int) -> Texture2D:
	var ids: PackedInt32Array = behavior_ids()
	var key: String = "%d:%d:%d:%d" % [tile_size, source, ids.size(), ids[ids.size() - 1] if not ids.is_empty() else 0]
	if not _atlases.has(key):
		var img: Image = collision_image(tile_size) if source == SOURCE_COLLISION else behavior_image(tile_size, ids)
		_atlases[key] = ImageTexture.create_from_image(img)
	return _atlases[key]


static func add_data_layers(ts: TileSet) -> void:
	for spec: Array in [[DATA_BLOCKED, TYPE_BOOL], [DATA_ELEVATION, TYPE_INT], [DATA_BEHAVIOR, TYPE_STRING],
			[DATA_FIELDS, TYPE_INT]]:
		if ts.get_custom_data_layer_by_name(spec[0]) >= 0:
			continue
		ts.add_custom_data_layer()
		var index: int = ts.get_custom_data_layers_count() - 1
		ts.set_custom_data_layer_name(index, spec[0])
		ts.set_custom_data_layer_type(index, spec[1])


static func collision_image(tile_size: int) -> Image:
	var img: Image = Image.create(tile_size * ELEVATIONS, tile_size * 2, false, Image.FORMAT_RGBA8)
	for e: int in ELEVATIONS:
		var walk: Vector2i = Vector2i(e * tile_size, 0)
		_fill_tile(img, walk, tile_size, collision_color(e))
		_draw_text(img, str(e), walk, tile_size, 1)
		var block: Vector2i = Vector2i(e * tile_size, tile_size)
		_fill_tile(img, block, tile_size, BLOCKED_COLOR)
		_draw_cross(img, block, tile_size)
		_draw_text(img, str(e), block, tile_size, 1)
	return img


static func behavior_image(tile_size: int, ids: PackedInt32Array) -> Image:
	var rows: int = 1
	for id: int in ids:
		rows = maxi(rows, behavior_coords(id).y + 1)
	var img: Image = Image.create(tile_size * BEHAVIOR_COLUMNS, tile_size * rows, false, Image.FORMAT_RGBA8)
	for id: int in ids:
		var origin: Vector2i = behavior_coords(id) * tile_size
		_fill_tile(img, origin, tile_size, color_of(id))
		var lines: PackedStringArray = label_of(id).split("\n")
		for i: int in mini(lines.size(), 2):
			_draw_text(img, lines[i], origin, tile_size, i if lines.size() > 1 else -1)
		_draw_walls(img, origin, tile_size, TBehavior.flags(id))
	return img


static func _direction_suffix(behavior_name: String) -> String:
	for dir: String in ARROWS:
		if behavior_name.ends_with("_" + dir):
			return dir
	return ""


static func _fill_tile(img: Image, origin: Vector2i, tile_size: int, color: Color) -> void:
	var fill: Color = Color(color, FILL_ALPHA)
	var edge: Color = Color(color.darkened(0.35), 0.9)
	img.fill_rect(Rect2i(origin, Vector2i(tile_size, tile_size)), edge)
	img.fill_rect(Rect2i(origin + Vector2i.ONE, Vector2i(tile_size - 2, tile_size - 2)), fill)


static func _draw_cross(img: Image, origin: Vector2i, tile_size: int) -> void:
	var ink: Color = Color(0.35, 0.0, 0.0, 0.85)
	for d: int in range(1, tile_size - 1):
		img.set_pixelv(origin + Vector2i(d, d), ink)
		img.set_pixelv(origin + Vector2i(tile_size - 1 - d, d), ink)


static func _draw_walls(img: Image, origin: Vector2i, tile_size: int, rule_flags: int) -> void:
	var bar: int = maxi(2, tile_size / 8)
	var ink: Color = Color(1.0, 0.85, 0.2, 1.0)
	if rule_flags & TBehavior.F_WALL_UP:
		img.fill_rect(Rect2i(origin, Vector2i(tile_size, bar)), ink)
	if rule_flags & TBehavior.F_WALL_DOWN:
		img.fill_rect(Rect2i(origin + Vector2i(0, tile_size - bar), Vector2i(tile_size, bar)), ink)
	if rule_flags & TBehavior.F_WALL_LEFT:
		img.fill_rect(Rect2i(origin, Vector2i(bar, tile_size)), ink)
	if rule_flags & TBehavior.F_WALL_RIGHT:
		img.fill_rect(Rect2i(origin + Vector2i(tile_size - bar, 0), Vector2i(bar, tile_size)), ink)


static func _draw_text(img: Image, text: String, origin: Vector2i, tile_size: int, line: int) -> void:
	var scale: int = maxi(1, tile_size / 16)
	var count: int = mini(text.length(), 4)
	var width: int = (count * 4 - 1) * scale
	var x: int = origin.x + (tile_size - width) / 2
	var y: int = origin.y + (tile_size - 5 * scale) / 2
	if line == 0:
		y = origin.y + 2 * scale
	elif line == 1:
		y = origin.y + 9 * scale
	var clip: Rect2i = Rect2i(origin, Vector2i(tile_size, tile_size))
	for i: int in count:
		var glyph: String = GLYPHS.get(text[i], GLYPHS[" "])
		_draw_glyph(img, glyph, Vector2i(x + i * 4 * scale, y), scale, OUTLINE, clip)
	for i: int in count:
		var glyph: String = GLYPHS.get(text[i], GLYPHS[" "])
		_draw_glyph(img, glyph, Vector2i(x + i * 4 * scale, y), scale, INK, Rect2i())


static func _draw_glyph(img: Image, glyph: String, at: Vector2i, scale: int, color: Color, outline_clip: Rect2i) -> void:
	var outline: bool = outline_clip.has_area()
	for k: int in 15:
		if glyph[k] != "1":
			continue
		var px: Vector2i = at + Vector2i(k % 3, k / 3) * scale
		if outline:
			var r: Rect2i = Rect2i(px - Vector2i.ONE, Vector2i(scale + 2, scale + 2)).intersection(outline_clip)
			img.fill_rect(r, color)
		else:
			img.fill_rect(Rect2i(px, Vector2i(scale, scale)), color)
