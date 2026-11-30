extends SceneTree
@warning_ignore_start("integer_division")

const TILESETS_DIR: String = "assets/emerald/tilesets"
const CHARACTERS_DIR: String = "assets/bw2/characters"
const ATLASES: Array[String] = ["bottom.png", "top.png", "anim_bottom.png", "anim_top.png"]
const TILESET_OUT: String = "tilesets/emerald_%s.tres"
const MAPS: Array[String] = ["LittlerootTown", "PetalburgCity", "Route102", "Route104", "Route101", "OldaleTown", "InsideOfTruck",
	"LittlerootTown_BrendansHouse_1F", "LittlerootTown_BrendansHouse_2F", "LittlerootTown_ProfessorBirchsLab", "OldaleTown_Mart",
	"OldaleTown_PokemonCenter_1F", "PetalburgWoods", "GraniteCave_1F"]
const SIDES: Dictionary = {"up": TDir.UP, "down": TDir.DOWN, "left": TDir.LEFT, "right": TDir.RIGHT}
const COLLISION_OUT: String = "tilesets/collision_tiles.tres"
const MAPS_OUT: String = "maps"
const TILE: int = 16
const BORDER: int = 12
const CAMERA_ZOOM: int = 2
## The players' name tags use the module's small pixel font at its own size (pixels of the map).
const NAME_TAG_FONT: String = "res://addons/tessera_pokebw2/fonts/power_green_small.ttf"
const NAME_TAG_FONT_SIZE: int = 9
const PLAYER_SHEET: String = "nate"
const DEFAULT_SHEET: String = "youngster"
const SHEETS: Dictionary = {
	"youngster": ["BOY_1", "BOY_2", "BOY_3", "LITTLE_BOY", "RS_LITTLE_BOY", "SCHOOL_KID_M", "RICH_BOY", "YOUNGSTER", "BUG_CATCHER",
		"NINJA_BOY", "CAMPER", "TUBER_M", "GAMEBOY_KID", "SWIMMER_M"],
	"lass": ["TWIN", "GIRL_1", "GIRL_2", "GIRL_3", "LITTLE_GIRL", "LASS", "PICNICKER", "BEAUTY", "WOMAN_1", "WOMAN_2", "WOMAN_3",
		"WOMAN_4", "WOMAN_5", "POKEFAN_F", "OLD_WOMAN", "TUBER_F", "SWIMMER_F", "EXPERT_F", "REPORTER_F"],
	"hiker": ["FAT_MAN", "HIKER", "MAN_1", "MAN_2", "MAN_3", "MAN_4", "MAN_5", "BLACK_BELT", "FISHERMAN", "SAILOR", "POKEFAN_M",
		"OLD_MAN", "GENTLEMAN", "EXPERT_M", "CAMERAMAN", "COOK"],
	"scientist_m": ["SCIENTIST_1", "SCIENTIST_2", "PROF_BIRCH", "DEVON_EMPLOYEE", "REPORTER_M"],
	"nurse": ["NURSE"],
	"clerk_m": ["MART_EMPLOYEE"],
	"clerk_f": ["TEALA", "LINK_RECEPTIONIST"],
	"rival": ["WALLY", "STEVEN"],
	"bianca": ["MOM", "MAY_NORMAL"],
	"nate": ["BRENDAN_NORMAL"],
	"item_ball": ["ITEM_BALL"],
}
const ARRIVALS: Dictionary = {"LittlerootTown": Vector2i(5, 9), "PetalburgCity": Vector2i(20, 17)}
const BEHAVIORS: Dictionary = {
	"MB_TALL_GRASS": "tall_grass", "MB_LONG_GRASS": "tall_grass", "MB_POND_WATER": "water", "MB_DEEP_WATER": "water",
	"MB_INTERIOR_DEEP_WATER": "water", "MB_OCEAN_WATER": "water", "MB_WATERFALL": "water", "MB_NO_SURFACING": "water",
	"MB_JUMP_SOUTH": "ledge_down", "MB_JUMP_NORTH": "ledge_up", "MB_JUMP_EAST": "ledge_right", "MB_JUMP_WEST": "ledge_left",
	"MB_ICE": "ice", "MB_COUNTER": "counter",
}
const DOORS: Array[String] = ["MB_ANIMATED_DOOR"]
## pokeemerald's stairs inside buildings: a walkable cell taken by stepping onto it, the player coming
## in on it and walking one step off (`Task_ExitNonAnimDoor`).
const STAIRS: String = "MB_NON_ANIMATED_DOOR"
## pokeemerald's arrow warps (the mats of a house's exit): taken by pressing that way standing on them,
## and the player arrives on them.
const ARROWS: Dictionary = {"MB_SOUTH_ARROW_WARP": TDir.DOWN, "MB_NORTH_ARROW_WARP": TDir.UP,
	"MB_EAST_ARROW_WARP": TDir.RIGHT, "MB_WEST_ARROW_WARP": TDir.LEFT}
const FACING: Dictionary = {"DOWN": TDir.DOWN, "UP": TDir.UP, "LEFT": TDir.LEFT, "RIGHT": TDir.RIGHT}
const MASKS: Dictionary = {"DOWN": 1, "UP": 2, "LEFT": 4, "RIGHT": 8}

var _emerald: String = ""
var _root: String = "res://"
var _out: String = "res://"
var _mb: Dictionary = {}


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("usage: -- tileset <pokeemerald> <primary_secondary> [<assets root> <output root>] | -- map <pokeemerald> <MapName> [<assets root> <output root>]")
		quit(1)
		return
	_emerald = args[1]
	var rest: int = 3
	if args.size() >= rest + 2:
		_root = args[rest]
		_out = args[rest + 1]
	_mb = _behavior_indices()
	if args[0] == "tileset":
		_save(_tileset(args[2]), _out.path_join(TILESET_OUT % args[2]))
		if not ResourceLoader.exists(_out.path_join(COLLISION_OUT)):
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


func _metatiles(pair: String) -> Dictionary:
	return (JSON.parse_string(FileAccess.get_file_as_string(_root.path_join(TILESETS_DIR).path_join(pair).path_join("tileset.json"))) as Dictionary).metatiles


func _tileset(pair: String) -> TileSet:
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
		atlas.texture = load(_root.path_join(TILESETS_DIR).path_join(pair).path_join(ATLASES[i]))
		atlas.texture_region_size = Vector2i(TILE, TILE)
		ts.add_source(atlas, i)
		sources.append(atlas)
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_root.path_join(TILESETS_DIR).path_join(pair).path_join("tileset.json")))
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
	var pair: String = "%s_%s" % [String(layout.primary_tileset).trim_prefix("gTileset_").to_snake_case(), String(layout.secondary_tileset).trim_prefix("gTileset_").to_snake_case()]
	var metatiles: Dictionary = _metatiles(pair)
	var map: TesseraMap = TesseraMap.new()
	map.name = map_name
	map.camera_zoom = CAMERA_ZOOM
	map.properties = _properties(info)
	var ts: TileSet = load(_out.path_join(TILESET_OUT % pair))
	map.camera_margin = BORDER
	var edge: Sprite2D = Sprite2D.new()
	edge.name = "Border"
	edge.texture = ImageTexture.create_from_image(_border_image(pair, metatiles, border))
	edge.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	edge.centered = false
	edge.region_enabled = true
	edge.region_rect = Rect2(Vector2.ZERO, Vector2((size + Vector2i(BORDER, BORDER) * 2) * TILE))
	edge.position = Vector2(-BORDER * TILE, -BORDER * TILE)
	edge.z_index = -1
	_own(map, map, edge)
	var ground: TileMapLayer = _layer(map, map, "Ground", ts, 0)
	var cover: TileMapLayer = _layer(map, map, "Cover", ts, 0)
	var over: TileMapLayer = _layer(map, map, "Over", ts, 1)
	var collision: TileMapLayer = _layer(map, map, TesseraMap.COLLISION_LAYER_NAME, load(_out.path_join(COLLISION_OUT)), 0)
	for y: int in size.y:
		for x: int in size.x:
			var cell: Vector2i = Vector2i(x, y)
			var value: int = blocks.decode_u16((y * size.x + x) * 2)
			var m: Dictionary = metatiles.get(str(value & 0x3ff), {})
			if m.get("bottom") is Array:
				ground.set_cell(cell, int(m.bottom[0]), Vector2i(int(m.bottom[1]), int(m.bottom[2])))
			if m.get("top") is Array:
				var high: TileMapLayer = cover if int(m.get("layer_type", 0)) == 1 else over
				high.set_cell(cell, int(m.top[0]), Vector2i(int(m.top[1]), int(m.top[2])))
			collision.set_cell(cell, 0, Vector2i((value >> 12) & 15, 1 if (value >> 10) & 3 != 0 else 0))
	_actor(map, TesseraPlayer.new(), "Player", _sheet(PLAYER_SHEET), ARRIVALS.get(map_name, _first_open(collision, size)), TDir.DOWN)
	for o: Dictionary in info.get("object_events", []):
		var flag: String = str(o.get("flag", "0"))
		var gfx: String = str(o.get("graphics_id", "")).trim_prefix("OBJ_EVENT_GFX_")
		if flag.begins_with("FLAG_HIDE_") or gfx.begins_with("VAR_"):
			continue
		var a: TesseraActor = TesseraActor.new()
		_movement(a, str(o.get("movement_type", "")), Vector2i(int(o.get("movement_range_x", 0)), int(o.get("movement_range_y", 0))))
		_actor(map, a, gfx.to_lower().to_pascal_case(), _sheet(_sheet_for(gfx)), Vector2i(int(o.x), int(o.y)), a.facing)
	var signs: int = 0
	for b: Dictionary in info.get("bg_events", []):
		if b.get("type", "") != "sign":
			continue
		var sign_actor: TesseraActor = TesseraActor.new()
		sign_actor.solid = false
		sign_actor.turns_to_talker = false
		signs += 1
		_actor(map, sign_actor, "Sign%d" % signs, null, Vector2i(int(b.x), int(b.y)), TDir.DOWN)
	var warps: Array = info.get("warp_events", [])
	for i: int in warps.size():
		var cell: Vector2i = Vector2i(int(warps[i].x), int(warps[i].y))
		var behavior: int = int((metatiles.get(str(blocks.decode_u16((cell.y * size.x + cell.x) * 2) & 0x3ff), {}) as Dictionary).get("behavior", 0))
		var w: TesseraWarp = TesseraWarp.new()
		w.name = "warp_%d" % i
		w.kind = TesseraWarp.Kind.DOOR if DOORS.any(func(mb: String) -> bool: return _mb.get(mb, -1) == behavior) else TesseraWarp.Kind.STEP
		w.arrival_facing = TDir.DOWN
		if _mb.get(STAIRS, -1) == behavior:
			w.kind = TesseraWarp.Kind.STAIRS
		for mb: String in ARROWS:
			if _mb.get(mb, -1) == behavior:
				w.kind = TesseraWarp.Kind.ARROW
				w.arrow_direction = ARROWS[mb]
				w.arrival_facing = TDir.NONE
		w.position = Vector2(cell.x * TILE + TILE / 2.0, cell.y * TILE + TILE / 2.0)
		_own(map, map, w)
	var net: TesseraNetwork = TesseraNetwork.new()
	net.name = "Network"
	net.shared_maps = _shared_maps(map_name)
	_own(map, map, net)
	var tags: TesseraNameTags = TesseraNameTags.new()
	tags.name = "NameTags"
	if ResourceLoader.exists(NAME_TAG_FONT):
		tags.font = load(NAME_TAG_FONT) as Font
		tags.font_size = NAME_TAG_FONT_SIZE
		tags.outline_size = 1
	_own(map, map, tags)
	return map


func _shared_maps(map_name: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for other: String in MAPS:
		if other != map_name:
			out.append(_out.path_join(MAPS_OUT).path_join(other.to_snake_case() + ".tscn"))
	return out


func _border_image(pair: String, metatiles: Dictionary, border: PackedByteArray) -> Image:
	var dir: String = _root.path_join(TILESETS_DIR).path_join(pair)
	var atlases: Array[Image] = []
	for file: String in ATLASES:
		var img: Image = Image.load_from_file(ProjectSettings.globalize_path(dir.path_join(file)))
		img.convert(Image.FORMAT_RGBA8)
		atlases.append(img)
	var out: Image = Image.create(TILE * 2, TILE * 2, false, Image.FORMAT_RGBA8)
	for i: int in 4:
		var m: Dictionary = metatiles.get(str(border.decode_u16(i * 2) & 0x3ff), {})
		var at: Vector2i = Vector2i(i % 2, i / 2) * TILE
		for part: String in ["bottom", "top"]:
			if m.get(part) is Array:
				var src: Array = m[part]
				var region: Rect2i = Rect2i(Vector2i(int(src[1]), int(src[2])) * TILE, Vector2i(TILE, TILE))
				if part == "bottom":
					out.blit_rect(atlases[int(src[0])], region, at)
				else:
					out.blend_rect(atlases[int(src[0])], region, at)
	return out


func _properties(info: Dictionary) -> TMapProperties:
	var props: TMapProperties = TMapProperties.new()
	props.kind = TMapProperties.Kind.ROUTE if String(info.name).begins_with("Route") else TMapProperties.Kind.TOWN
	match String(info.get("map_type", "")):
		"MAP_TYPE_INDOOR", "MAP_TYPE_SECRET_BASE":
			props.kind = TMapProperties.Kind.INDOOR
		"MAP_TYPE_UNDERGROUND":
			props.kind = TMapProperties.Kind.UNDERGROUND
		"MAP_TYPE_UNDERWATER":
			props.kind = TMapProperties.Kind.UNDERWATER
	if String(info.get("map_type", "")) in ["MAP_TYPE_TOWN", "MAP_TYPE_CITY", "MAP_TYPE_ROUTE"]:
		props.place_name_key = StringName("PLACE_" + String(info.name).to_snake_case().to_upper())
	var folders: Dictionary = {}
	for folder: String in DirAccess.get_directories_at(_emerald.path_join("data/maps")):
		if folder in MAPS:
			var other: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_emerald.path_join("data/maps/%s/map.json" % folder)))
			folders[other.get("id", "")] = folder
	for c: Dictionary in info.get("connections", []) if info.get("connections") is Array else []:
		if not folders.has(c.get("map", "")) or not SIDES.has(c.get("direction", "")):
			continue
		var link: TMapConnection = TMapConnection.new()
		link.side = SIDES[c.direction]
		link.offset = int(c.get("offset", 0))
		link.map = _out.path_join(MAPS_OUT).path_join(String(folders[c.map]).to_snake_case() + ".tscn")
		props.connections.append(link)
	return props


func _first_open(collision: TileMapLayer, size: Vector2i) -> Vector2i:
	var center: Vector2i = size / 2
	for r: int in maxi(size.x, size.y):
		for y: int in range(center.y - r, center.y + r + 1):
			for x: int in range(center.x - r, center.x + r + 1):
				var c: Vector2i = Vector2i(x, y)
				if x >= 0 and y >= 0 and x < size.x and y < size.y and collision.get_cell_atlas_coords(c).y == 0:
					return c
	return Vector2i.ZERO


func _movement(a: TesseraActor, movement: String, area: Vector2i) -> void:
	var kind: String = movement.trim_prefix("MOVEMENT_TYPE_")
	a.walk_area = area
	if kind.begins_with("FACE_") and kind.contains("_AND_"):
		a.movement = TesseraActor.Movement.LOOK_AROUND
		a.directions = 0
		for part: String in kind.trim_prefix("FACE_").replace("_AND_", "_").split("_"):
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


func _sheet_for(gfx: String) -> String:
	for sheet: String in SHEETS:
		if gfx in SHEETS[sheet]:
			return sheet
	return DEFAULT_SHEET


func _sheet(sheet_name: String) -> Texture2D:
	return load(_root.path_join(CHARACTERS_DIR).path_join(sheet_name + ".png"))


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
