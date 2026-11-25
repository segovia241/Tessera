extends SceneTree

const TILESET_DIR: String = "assets/emerald/tilesets/general_petalburg"
const CHARACTERS_DIR: String = "assets/emerald/characters"
const ATLASES: Array[String] = ["bottom.png", "top.png", "anim_bottom.png", "anim_top.png"]
const TILESET_OUT: String = "tilesets/emerald_general_petalburg.tres"
const COLLISION_OUT: String = "tilesets/collision_2d.tres"
const MAPS_OUT: String = "maps"
const TILE: int = 16
const BORDER: int = 12
const CAMERA_ZOOM: int = 2
const FRAME: Vector2i = Vector2i(16, 32)
const SHEET_FRAMES: Array = [[0, 3, 4], [1, 5, 6], [2, 7, 8], [2, 7, 8]]
const PLAYER_SHEET: String = "brendan"
const PLAYER_PIC: String = "graphics/object_events/pics/people/brendan/walking.png"
const ARRIVALS: Dictionary = {"LittlerootTown": Vector2i(5, 9), "PetalburgCity": Vector2i(20, 17)}
const BEHAVIORS: Dictionary = {
	"MB_TALL_GRASS": "tall_grass", "MB_LONG_GRASS": "tall_grass", "MB_POND_WATER": "water", "MB_DEEP_WATER": "water",
	"MB_INTERIOR_DEEP_WATER": "water", "MB_OCEAN_WATER": "water", "MB_WATERFALL": "water", "MB_NO_SURFACING": "water",
	"MB_JUMP_SOUTH": "ledge_down", "MB_JUMP_NORTH": "ledge_up", "MB_JUMP_EAST": "ledge_right", "MB_JUMP_WEST": "ledge_left",
	"MB_ICE": "ice", "MB_COUNTER": "counter",
}
const DOORS: Array[String] = ["MB_ANIMATED_DOOR", "MB_NON_ANIMATED_DOOR"]
const FACING: Dictionary = {"DOWN": TDir.DOWN, "UP": TDir.UP, "LEFT": TDir.LEFT, "RIGHT": TDir.RIGHT}
const MASKS: Dictionary = {"DOWN": 1, "UP": 2, "LEFT": 4, "RIGHT": 8}

var _emerald: String = ""
var _root: String = "res://"
var _out: String = "res://"
var _mb: Dictionary = {}


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("usage: -- tileset <pokeemerald> [<assets root> <output root>] | -- map <pokeemerald> <MapName> [<assets root> <output root>]")
		quit(1)
		return
	_emerald = args[1]
	var rest: int = 3 if args[0] == "map" else 2
	if args.size() >= rest + 2:
		_root = args[rest]
		_out = args[rest + 1]
	_mb = _behavior_indices()
	if args[0] == "tileset":
		_save(_tileset(), _out.path_join(TILESET_OUT))
		_save(_collision_tileset(), _out.path_join(COLLISION_OUT))
	elif args[0] == "map":
		var map: TesseraMap = _map(args[2])
		var packed: PackedScene = PackedScene.new()
		packed.pack(map)
		map.free()
		_save(packed, _out.path_join(MAPS_OUT).path_join(args[2].to_snake_case() + ".tscn"))
	quit()


func _save(res: Resource, path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	print("saved ", path, " (", error_string(ResourceSaver.save(res, path)), ")")


func _behavior_indices() -> Dictionary:
	var out: Dictionary = {}
	var index: int = 0
	for line: String in FileAccess.get_file_as_string(_emerald.path_join("include/constants/metatile_behaviors.h")).split("\n"):
		var t: String = line.strip_edges()
		if not t.begins_with("MB_"):
			continue
		var name: String = t.get_slice(",", 0).get_slice("=", 0).strip_edges()
		if t.contains("="):
			var v: String = t.get_slice("=", 1).get_slice(",", 0).strip_edges()
			index = v.hex_to_int() if v.begins_with("0x") else v.to_int()
		out[name] = index
		index += 1
	return out


func _metatiles() -> Dictionary:
	return (JSON.parse_string(FileAccess.get_file_as_string(_root.path_join(TILESET_DIR).path_join("tileset.json"))) as Dictionary).metatiles


func _tileset() -> TileSet:
	var names: Dictionary = {}
	for mb: String in BEHAVIORS:
		names[_mb.get(mb, -1)] = BEHAVIORS[mb]
	var ts: TileSet = TileSet.new()
	ts.tile_size = Vector2i(TILE, TILE)
	for layer: Array in [["blocked", TYPE_BOOL], ["elevation", TYPE_INT], ["behavior", TYPE_STRING], ["metatile", TYPE_INT]]:
		ts.add_custom_data_layer()
		ts.set_custom_data_layer_name(ts.get_custom_data_layers_count() - 1, layer[0])
		ts.set_custom_data_layer_type(ts.get_custom_data_layers_count() - 1, layer[1])
	var sources: Array[TileSetAtlasSource] = []
	for i: int in ATLASES.size():
		var atlas: TileSetAtlasSource = TileSetAtlasSource.new()
		atlas.texture = load(_root.path_join(TILESET_DIR).path_join(ATLASES[i]))
		atlas.texture_region_size = Vector2i(TILE, TILE)
		ts.add_source(atlas, i)
		sources.append(atlas)
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_root.path_join(TILESET_DIR).path_join("tileset.json")))
	var anims: Dictionary = manifest.get("anims", {})
	var metatiles: Dictionary = manifest.metatiles
	for key: String in metatiles:
		var m: Dictionary = metatiles[key]
		for p: int in 2:
			var part: String = ["bottom", "top"][p]
			var at: Variant = m.get(part)
			if not at is Array:
				continue
			var atlas: TileSetAtlasSource = sources[int(at[0])]
			var coords: Vector2i = Vector2i(int(at[1]), int(at[2]))
			if not atlas.has_tile(coords):
				atlas.create_tile(coords)
				var anim: Dictionary = anims.get("%s:%d" % [key, p], {})
				if int(anim.get("frames", 1)) > 1:
					atlas.set_tile_animation_frames_count(coords, int(anim.frames))
					for f: int in int(anim.frames):
						atlas.set_tile_animation_frame_duration(coords, f, float(anim.duration))
			if part == "bottom":
				var td: TileData = atlas.get_tile_data(coords, 0)
				td.set_custom_data("metatile", key.to_int())
				td.set_custom_data("behavior", String(names.get(int(m.get("behavior", 0)), "")))
	return ts


func _collision_tileset() -> TileSet:
	var ts: TileSet = TileSet.new()
	ts.tile_size = Vector2i(TILE, TILE)
	for layer: Array in [["blocked", TYPE_BOOL], ["elevation", TYPE_INT]]:
		ts.add_custom_data_layer()
		ts.set_custom_data_layer_name(ts.get_custom_data_layers_count() - 1, layer[0])
		ts.set_custom_data_layer_type(ts.get_custom_data_layers_count() - 1, layer[1])
	var img: Image = Image.create(TILE * 16, TILE * 2, false, Image.FORMAT_RGBA8)
	for y: int in 2:
		for x: int in 16:
			var c: Color = Color(1.0, 0.2, 0.2, 0.5) if y == 1 else Color.from_hsv(x / 16.0, 0.6, 1.0, 0.35)
			img.fill_rect(Rect2i(x * TILE + 1, y * TILE + 1, TILE - 2, TILE - 2), c)
	var atlas: TileSetAtlasSource = TileSetAtlasSource.new()
	atlas.texture = ImageTexture.create_from_image(img)
	atlas.texture_region_size = Vector2i(TILE, TILE)
	ts.add_source(atlas, 0)
	for y: int in 2:
		for x: int in 16:
			atlas.create_tile(Vector2i(x, y))
			var td: TileData = atlas.get_tile_data(Vector2i(x, y), 0)
			td.set_custom_data("blocked", y == 1)
			td.set_custom_data("elevation", x)
	return ts


func _map(map_name: String) -> TesseraMap:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_emerald.path_join("data/maps/%s/map.json" % map_name)))
	var layout: Dictionary = {}
	for l: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string(_emerald.path_join("data/layouts/layouts.json"))) as Dictionary).layouts:
		if l.get("id", "") == info.layout:
			layout = l
	var size: Vector2i = Vector2i(int(layout.width), int(layout.height))
	var blocks: PackedByteArray = FileAccess.get_file_as_bytes(_emerald.path_join(layout.blockdata_filepath))
	var border: PackedByteArray = FileAccess.get_file_as_bytes(_emerald.path_join(layout.border_filepath))
	var metatiles: Dictionary = _metatiles()
	var map: TesseraMap = TesseraMap.new()
	map.name = map_name
	map.camera_zoom = CAMERA_ZOOM
	var ts: TileSet = load(_out.path_join(TILESET_OUT))
	var edge: Node2D = Node2D.new()
	edge.name = "Border"
	_own(map, map, edge)
	var border_ground: TileMapLayer = _layer(map, edge, "BorderGround", ts, 0)
	var border_top: TileMapLayer = _layer(map, edge, "BorderTop", ts, 1)
	for layer: TileMapLayer in [border_ground, border_top]:
		layer.add_to_group(TesseraMap.DECORATION_GROUP, true)
	var ground: TileMapLayer = _layer(map, map, "Ground", ts, 0)
	var cover: TileMapLayer = _layer(map, map, "Cover", ts, 0)
	var over: TileMapLayer = _layer(map, map, "Over", ts, 1)
	var collision: TileMapLayer = _layer(map, map, TesseraMap.COLLISION_LAYER_NAME, load(_out.path_join(COLLISION_OUT)), 0)
	for y: int in range(-BORDER, size.y + BORDER):
		for x: int in range(-BORDER, size.x + BORDER):
			var cell: Vector2i = Vector2i(x, y)
			var inside: bool = x >= 0 and y >= 0 and x < size.x and y < size.y
			var value: int = blocks.decode_u16((y * size.x + x) * 2) if inside else border.decode_u16(((y & 1) * 2 + (x & 1)) * 2)
			var m: Dictionary = metatiles.get(str(value & 0x3ff), {})
			var low: TileMapLayer = ground if inside else border_ground
			var high: TileMapLayer = (cover if int(m.get("layer_type", 0)) == 1 else over) if inside else border_top
			if m.get("bottom") is Array:
				low.set_cell(cell, int(m.bottom[0]), Vector2i(int(m.bottom[1]), int(m.bottom[2])))
			if m.get("top") is Array:
				high.set_cell(cell, int(m.top[0]), Vector2i(int(m.top[1]), int(m.top[2])))
			if inside:
				collision.set_cell(cell, 0, Vector2i((value >> 12) & 15, 1 if (value >> 10) & 3 != 0 else 0))
	var pics: Dictionary = _pic_paths()
	_actor(map, TesseraPlayer.new(), "Player", _sheet(PLAYER_SHEET, PLAYER_PIC), ARRIVALS.get(map_name, Vector2i.ZERO), TDir.DOWN)
	for o: Dictionary in info.get("object_events", []):
		var flag: String = str(o.get("flag", "0"))
		var gfx: String = str(o.get("graphics_id", ""))
		if flag.begins_with("FLAG_HIDE_") or not pics.has(gfx):
			continue
		var a: TesseraActor = TesseraActor.new()
		_movement(a, str(o.get("movement_type", "")), Vector2i(int(o.get("movement_range_x", 0)), int(o.get("movement_range_y", 0))))
		var sheet_name: String = gfx.trim_prefix("OBJ_EVENT_GFX_").to_lower()
		_actor(map, a, sheet_name.to_pascal_case(), _sheet(sheet_name, pics[gfx]), Vector2i(int(o.x), int(o.y)), a.facing)
	var signs: int = 0
	for b: Dictionary in info.get("bg_events", []):
		if b.get("type", "") != "sign":
			continue
		var sign: TesseraActor = TesseraActor.new()
		sign.solid = false
		sign.turns_to_talker = false
		signs += 1
		_actor(map, sign, "Sign%d" % signs, null, Vector2i(int(b.x), int(b.y)), TDir.DOWN)
	var warps: Array = info.get("warp_events", [])
	for i: int in warps.size():
		var cell: Vector2i = Vector2i(int(warps[i].x), int(warps[i].y))
		var behavior: int = int((metatiles.get(str(blocks.decode_u16((cell.y * size.x + cell.x) * 2) & 0x3ff), {}) as Dictionary).get("behavior", 0))
		var w: TesseraWarp = TesseraWarp.new()
		w.name = "warp_%d" % i
		w.kind = TesseraWarp.Kind.DOOR if DOORS.any(func(mb: String) -> bool: return _mb.get(mb, -1) == behavior) else TesseraWarp.Kind.STEP
		w.arrival_facing = TDir.DOWN
		w.position = Vector2(cell.x * TILE + TILE / 2.0, cell.y * TILE + TILE / 2.0)
		_own(map, map, w)
	var ui: CanvasLayer = CanvasLayer.new()
	ui.name = "UI"
	_own(map, map, ui)
	var pad: TesseraTouchPad = TesseraTouchPad.new()
	pad.name = "TouchPad"
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	_own(map, ui, pad)
	return map


func _movement(a: TesseraActor, movement: String, area: Vector2i) -> void:
	var kind: String = movement.trim_prefix("MOVEMENT_TYPE_")
	a.walk_area = area
	if kind.begins_with("FACE_") and kind.contains("_AND_"):
		a.movement = TesseraActor.Movement.LOOK_AROUND
		a.directions = 0
		for part: String in kind.trim_prefix("FACE_").split("_AND_"):
			a.directions |= int(MASKS.get(part, 0))
	elif kind.begins_with("FACE_"):
		a.facing = int(FACING.get(kind.trim_prefix("FACE_"), TDir.DOWN))
	elif kind == "LOOK_AROUND":
		a.movement = TesseraActor.Movement.LOOK_AROUND
	elif kind.begins_with("WANDER_"):
		a.movement = TesseraActor.Movement.WANDER
		a.directions = {"WANDER_UP_AND_DOWN": 3, "WANDER_LEFT_AND_RIGHT": 12}.get(kind, 15)
	elif kind.begins_with("WALK_") and kind.contains("_AND_"):
		a.movement = TesseraActor.Movement.BACK_AND_FORTH
		a.route = kind.trim_prefix("WALK_").substr(0, 1)
	elif kind.begins_with("ROTATE_"):
		a.movement = TesseraActor.Movement.ROTATE
		a.clockwise = kind == "ROTATE_CLOCKWISE"


func _pic_paths() -> Dictionary:
	var pointers: String = FileAccess.get_file_as_string(_emerald.path_join("src/data/object_events/object_event_graphics_info_pointers.h"))
	var infos: String = FileAccess.get_file_as_string(_emerald.path_join("src/data/object_events/object_event_graphics_info.h"))
	var tables: String = FileAccess.get_file_as_string(_emerald.path_join("src/data/object_events/object_event_pic_tables.h"))
	var graphics: String = FileAccess.get_file_as_string(_emerald.path_join("src/data/object_events/object_event_graphics.h"))
	var out: Dictionary = {}
	var re: RegEx = RegEx.create_from_string("\\[(OBJ_EVENT_GFX_\\w+)\\]\\s*=\\s*&(\\w+)")
	for m: RegExMatch in re.search_all(pointers):
		var info: RegExMatch = RegEx.create_from_string(m.get_string(2) + " = \\{[^}]*?\\.images = (\\w+)").search(infos)
		if info == null:
			continue
		var table: RegExMatch = RegEx.create_from_string(info.get_string(1) + "\\[\\] = \\{\\s*overworld_frame\\((\\w+), 2, 4,").search(tables)
		if table == null:
			continue
		var pic: RegExMatch = RegEx.create_from_string(table.get_string(1) + "\\[\\] = INCGFX_U32\\(\"([^\"]+)\"").search(graphics)
		if pic != null:
			out[m.get_string(1)] = pic.get_string(1)
	out["OBJ_EVENT_GFX_ITEM_BALL"] = "graphics/object_events/pics/misc/item_ball.png"
	return out


func _sheet(sheet_name: String, pic: String) -> Texture2D:
	var path: String = _root.path_join(CHARACTERS_DIR).path_join(sheet_name + ".png")
	if not FileAccess.file_exists(path):
		var source: String = _emerald.path_join(pic)
		var img: Image = Image.load_from_file(source)
		var clear: Color = _palette_zero(source)
		img.convert(Image.FORMAT_RGBA8)
		var frame: Vector2i = FRAME if img.get_height() >= FRAME.y else Vector2i(img.get_height(), img.get_height())
		var sheet: Image = Image.create(frame.x * 3, frame.y * 4, false, Image.FORMAT_RGBA8)
		var count: int = img.get_width() / frame.x
		for row: int in 4:
			for col: int in 3:
				var index: int = SHEET_FRAMES[row][col] if count >= 9 else 0
				var part: Image = img.get_region(Rect2i(index * frame.x, 0, frame.x, frame.y))
				if row == 3:
					part.flip_x()
				sheet.blit_rect(part, Rect2i(Vector2i.ZERO, frame), Vector2i(col * frame.x, row * frame.y))
		for y: int in sheet.get_height():
			for x: int in sheet.get_width():
				if sheet.get_pixel(x, y).is_equal_approx(clear):
					sheet.set_pixel(x, y, Color(0, 0, 0, 0))
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
		sheet.save_png(ProjectSettings.globalize_path(path))
		print("sheet ", path)
	return load(path) if ResourceLoader.exists(path) else ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(path)))


func _palette_zero(path: String) -> Color:
	var b: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var i: int = 8
	while i + 8 <= b.size():
		var n: int = (b[i] << 24) | (b[i + 1] << 16) | (b[i + 2] << 8) | b[i + 3]
		if b.slice(i + 4, i + 8).get_string_from_ascii() == "PLTE":
			return Color8(b[i + 8], b[i + 9], b[i + 10])
		i += 12 + n
	return Color(0, 0, 0, 0)


func _layer(map: TesseraMap, parent: Node, layer_name: String, ts: TileSet, z: int) -> TileMapLayer:
	var layer: TileMapLayer = TileMapLayer.new()
	layer.name = layer_name
	layer.tile_set = ts
	layer.z_index = z
	_own(map, parent, layer)
	return layer


func _actor(map: TesseraMap, a: TesseraActor, actor_name: String, sheet: Texture2D, cell: Vector2i, facing: int) -> void:
	var unique: String = actor_name
	var n: int = 2
	while map.has_node(NodePath(unique)):
		unique = "%s%d" % [actor_name, n]
		n += 1
	a.name = unique
	a.sheet = sheet
	a.facing = facing
	a.position = Vector2(cell.x * TILE + TILE / 2.0, cell.y * TILE + TILE)
	_own(map, map, a)


func _own(map: Node, parent: Node, node: Node) -> void:
	parent.add_child(node)
	node.owner = map
