extends SceneTree

const TILESET_DIR: String = "assets/emerald/tilesets/general_petalburg"
const ATLASES: Array[String] = ["bottom.png", "top.png", "anim_bottom.png", "anim_top.png"]
const TILESET_OUT: String = "tilesets/emerald_general_petalburg.tres"
const COLLISION_OUT: String = "tilesets/collision_2d.tres"
const MAP_OUT: String = "maps/villa_raiz_2d.tscn"
const ROUTE_MAP: String = "maps/ruta_101.tscn"
const CHARACTERS: String = "assets/bw2/characters/"
const SIDE: int = 20
const MARGIN: int = 6
const TILE: int = 16
const EXIT: Array[int] = [10, 11]
const ARRIVAL: Vector2i = Vector2i(5, 9)
const BEHAVIORS: Dictionary = {
	"MB_TALL_GRASS": "tall_grass", "MB_LONG_GRASS": "tall_grass", "MB_POND_WATER": "water", "MB_DEEP_WATER": "water",
	"MB_INTERIOR_DEEP_WATER": "water", "MB_OCEAN_WATER": "water", "MB_WATERFALL": "water", "MB_NO_SURFACING": "water",
	"MB_JUMP_SOUTH": "ledge_down", "MB_JUMP_NORTH": "ledge_up", "MB_JUMP_EAST": "ledge_right", "MB_JUMP_WEST": "ledge_left",
	"MB_ICE": "ice", "MB_COUNTER": "counter",
}
const PEOPLE: Array = [["Twin", "lass", Vector2i(16, 10), Vector2i(1, 2)], ["FatMan", "hiker", Vector2i(12, 13), Vector2i(2, 1)],
	["Boy", "youngster", Vector2i(14, 17), Vector2i(2, 1)]]
const SIGNS: Array = [["TownSign", Vector2i(15, 13)], ["LabSign", Vector2i(6, 17)], ["BrendansHouseSign", Vector2i(7, 8)],
	["MaysHouseSign", Vector2i(12, 8)]]
const DOORS: Array = [["MaysHouse", Vector2i(14, 8)], ["BrendansHouse", Vector2i(5, 8)], ["BirchsLab", Vector2i(7, 16)]]

var _root: String = "res://"
var _out: String = "res://"


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("usage: -- tileset <pokeemerald> [<assets root> <output root>] | -- map <pokeemerald> [<assets root> <output root>]")
		quit(1)
		return
	if args.size() >= 4:
		_root = args[2]
		_out = args[3]
	var behaviors: Dictionary = _behavior_names(args[1])
	if args[0] == "tileset":
		_save(_tileset(behaviors), _out.path_join(TILESET_OUT))
		_save(_collision_tileset(), _out.path_join(COLLISION_OUT))
	elif args[0] == "map":
		var packed: PackedScene = PackedScene.new()
		var map: TesseraMap = _map(args[1])
		packed.pack(map)
		map.free()
		_save(packed, _out.path_join(MAP_OUT))
	quit()


func _save(res: Resource, path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	print("saved ", path, " (", error_string(ResourceSaver.save(res, path)), ")")


func _behavior_names(pokeemerald: String) -> Dictionary:
	var out: Dictionary = {}
	var text: String = FileAccess.get_file_as_string(pokeemerald.path_join("include/constants/metatile_behaviors.h"))
	var index: int = 0
	for line: String in text.split("\n"):
		var t: String = line.strip_edges()
		if not t.begins_with("MB_"):
			continue
		var name: String = t.get_slice(",", 0).get_slice("=", 0).strip_edges()
		if t.contains("="):
			index = t.get_slice("=", 1).get_slice(",", 0).strip_edges().hex_to_int() if t.contains("0x") else t.get_slice("=", 1).get_slice(",", 0).strip_edges().to_int()
		if BEHAVIORS.has(name):
			out[index] = BEHAVIORS[name]
		index += 1
	return out


func _metatiles() -> Dictionary:
	return (JSON.parse_string(FileAccess.get_file_as_string(_root.path_join(TILESET_DIR).path_join("tileset.json"))) as Dictionary).metatiles


func _tileset(behaviors: Dictionary) -> TileSet:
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
	var metatiles: Dictionary = _metatiles()
	for key: String in metatiles:
		var m: Dictionary = metatiles[key]
		for part: String in ["bottom", "top"]:
			var at: Variant = m.get(part)
			if not at is Array:
				continue
			var atlas: TileSetAtlasSource = sources[int(at[0])]
			var coords: Vector2i = Vector2i(int(at[1]), int(at[2]))
			if not atlas.has_tile(coords):
				atlas.create_tile(coords)
			if part == "bottom":
				var td: TileData = atlas.get_tile_data(coords, 0)
				td.set_custom_data("metatile", key.to_int())
				td.set_custom_data("behavior", String(behaviors.get(int(m.get("behavior", 0)), "")))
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


func _map(pokeemerald: String) -> TesseraMap:
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(pokeemerald.path_join("data/layouts/LittlerootTown/map.bin"))
	var border: PackedByteArray = FileAccess.get_file_as_bytes(pokeemerald.path_join("data/layouts/LittlerootTown/border.bin"))
	var metatiles: Dictionary = _metatiles()
	var map: TesseraMap = TesseraMap.new()
	map.name = "VillaRaiz2D"
	var ts: TileSet = load(_out.path_join(TILESET_OUT))
	var ground: TileMapLayer = _layer(map, "Ground", ts, 0)
	var cover: TileMapLayer = _layer(map, "Cover", ts, 0)
	var over: TileMapLayer = _layer(map, "Over", ts, 1)
	var collision: TileMapLayer = _layer(map, TesseraMap.COLLISION_LAYER_NAME, load(_out.path_join(COLLISION_OUT)), 0)
	var side: int = SIDE + 2 * MARGIN
	for y: int in side:
		for x: int in side:
			var e: Vector2i = Vector2i(x, y) - Vector2i(MARGIN, MARGIN)
			var value: int = 0
			if e.x >= 0 and e.y >= 0 and e.x < SIDE and e.y < SIDE:
				value = bytes.decode_u16((e.y * SIDE + e.x) * 2)
			elif e.y < 0 and e.x in EXIT:
				value = bytes.decode_u16(e.x * 2)
			else:
				value = border.decode_u16((posmod(e.y, 2) * 2 + posmod(e.x, 2)) * 2) | (1 << 10)
			var m: Dictionary = metatiles.get(str(value & 0x3ff), {})
			var cell: Vector2i = Vector2i(x, y)
			if m.get("bottom") is Array:
				ground.set_cell(cell, int(m.bottom[0]), Vector2i(int(m.bottom[1]), int(m.bottom[2])))
			if m.get("top") is Array:
				var target: TileMapLayer = cover if int(m.get("layer_type", 0)) == 1 else over
				target.set_cell(cell, int(m.top[0]), Vector2i(int(m.top[1]), int(m.top[2])))
			collision.set_cell(cell, 0, Vector2i((value >> 12) & 15, 1 if (value >> 10) & 3 != 0 else 0))
	var m2: Vector2i = Vector2i(MARGIN, MARGIN)
	_actor(map, "Player", "nate", ARRIVAL + m2, TDir.DOWN, Vector2i(-1, -1), true)
	for p: Array in PEOPLE:
		_actor(map, p[0], p[1], (p[2] as Vector2i) + m2, TDir.DOWN, p[3], false)
	for s: Array in SIGNS:
		var sign: TesseraActor = TesseraActor.new()
		sign.name = s[0]
		sign.solid = false
		sign.turns_to_talker = false
		sign.position = _foot((s[1] as Vector2i) + m2)
		_own(map, map, sign)
	for d: Array in DOORS:
		_warp(map, d[0], (d[1] as Vector2i) + m2, Vector2i.ONE, "", &"", TDir.DOWN)
	_warp(map, "North", Vector2i(EXIT[0] + MARGIN, 0), Vector2i(EXIT.size(), 1), _out.path_join(ROUTE_MAP), &"South", TDir.DOWN)
	var ui: CanvasLayer = CanvasLayer.new()
	ui.name = "UI"
	_own(map, map, ui)
	var pad: TesseraTouchPad = TesseraTouchPad.new()
	pad.name = "TouchPad"
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	_own(map, ui, pad)
	return map


func _layer(map: TesseraMap, layer_name: String, ts: TileSet, z: int) -> TileMapLayer:
	var layer: TileMapLayer = TileMapLayer.new()
	layer.name = layer_name
	layer.tile_set = ts
	layer.z_index = z
	_own(map, map, layer)
	return layer


func _foot(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * TILE + TILE / 2.0, cell.y * TILE + TILE)


func _actor(map: TesseraMap, actor_name: String, sheet: String, cell: Vector2i, facing: int, area: Vector2i, player: bool) -> void:
	var a: TesseraActor = TesseraPlayer.new() if player else TesseraActor.new()
	a.name = actor_name
	a.sheet = load(_root.path_join(CHARACTERS) + sheet + ".png")
	a.facing = facing
	if not player:
		a.movement = TesseraActor.Movement.WANDER
		a.walk_area = area
	a.position = _foot(cell)
	_own(map, map, a)


func _warp(map: TesseraMap, warp_name: String, cell: Vector2i, size: Vector2i, target: String, target_warp: StringName, facing: int) -> void:
	var w: TesseraWarp = TesseraWarp.new()
	w.name = warp_name
	w.target_map = target
	w.target_warp = target_warp
	w.size = size
	w.arrival_facing = facing
	w.position = Vector2(cell.x * TILE + TILE / 2.0, cell.y * TILE + TILE / 2.0)
	_own(map, map, w)


func _own(map: Node, parent: Node, node: Node) -> void:
	parent.add_child(node)
	node.owner = map
