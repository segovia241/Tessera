extends SceneTree

const LIB: String = "tilesets/bw2_tiles3d.res"
const COLLISION_LIB: String = "tilesets/collision_3d.tres"
const CHARACTERS: String = "assets/bw2/characters/"
const SIDE: int = 20
const MARGIN: int = 6
const TOWN_MAP: String = "maps/villa_raiz.tscn"
const ROUTE_MAP: String = "maps/ruta_101.tscn"
const SKY: Color = Color(0.5161, 0.7742, 0.9677)
const M_FLOWERS: int = 0x004
const M_SAND: int = 0x201
const M_TALL_GRASS: int = 0x00D
const M_TREES: Array[int] = [0x1D4, 0x1D6]
const M_CLEARING: Array[int] = [0x1D0, 0x1D1, 0x1D2, 0x1D8, 0x1D9, 0x1DA, 0x1E0, 0x1E1, 0x1E2]
const SHEET_ROWS: Array[int] = [1, 0, 2, 3]

const TOWN_EXIT: Array[int] = [10, 11]
const TOWN_ARRIVAL: Vector2i = Vector2i(5, 10)
const BUILDINGS: Array = [
	{"item": "blue_house", "door": Vector2i(5, 8), "dx": 1, "box": [-34, -58, 56, 45], "leaf": "blue_door"},
	{"item": "blue_house", "door": Vector2i(14, 8), "dx": 1, "box": [-34, -58, 56, 45], "leaf": "blue_door"},
	{"item": "brick_house", "door": Vector2i(7, 16), "dx": 0, "box": [-35, -40, 58, 29], "leaf": "wood_door"},
]
const TOWN_SIGNS: Array = [[Vector2i(3, 9), "mailbox"], [Vector2i(12, 9), "mailbox"], [Vector2i(16, 12), "wood_sign"],
	[Vector2i(6, 17), "town_sign"]]
const TOWN_ROADS: Array = [[Vector2i(10, -MARGIN), Vector2i(11, 18)], [Vector2i(4, 11), Vector2i(15, 12)],
	[Vector2i(5, 10), Vector2i(5, 10)], [Vector2i(14, 10), Vector2i(14, 10)], [Vector2i(7, 17), Vector2i(11, 18)]]
const TOWN_POND: Array = [[Vector2i(12, 15), Vector2i(16, 17)], [Vector2i(13, 14), Vector2i(15, 18)]]
const TOWN_GARDEN: Array = [Vector2i(0, 13), Vector2i(1, 15)]
const TOWN_OBJECTS: Array = [["bench", Vector2i(12, 13)], ["bench", Vector2i(8, 13)], ["lamp", Vector2i(9, 10)],
	["lamp", Vector2i(13, 13)], ["lamp", Vector2i(9, 16)], ["lamp", Vector2i(12, 3)], ["crag", Vector2i(18, 13)],
	["stone", Vector2i(12, 19)], ["stone", Vector2i(2, 18)]]
const TOWN_BEDS: Array = [[Vector2i(11, 14), Vector2i(11, 14)], [Vector2i(7, 13), Vector2i(7, 13)],
	[Vector2i(9, 13), Vector2i(9, 13)], [Vector2i(2, 3), Vector2i(3, 3)], [Vector2i(16, 3), Vector2i(17, 3)]]
const TOWN_PEOPLE: Array = [["Nina", "lass", Vector2i(16, 10), TDir.DOWN, 0], ["Neighbor", "hiker", Vector2i(9, 15), TDir.DOWN, 2],
	["Boy", "youngster", Vector2i(17, 15), TDir.RIGHT, 0]]

const ROUTE_NORTH_EXIT: Array[int] = [8, 9, 10, 11]
const ROUTE_SOUTH_EXIT: Array[int] = [10, 11]
const ROUTE_SLOPE_ROW: int = 6
const ROUTE_SLOPE: Array = [13, 19]
const ROUTE_HILL_ROW: int = 13
const ROUTE_HILL: Array = [8, 11]
const ROUTE_SIGN: Vector2i = Vector2i(5, 9)
const ROUTE_FLOWERS: Array[Vector2i] = [Vector2i(4, 8), Vector2i(10, 9), Vector2i(4, 12), Vector2i(15, 12),
	Vector2i(8, 15), Vector2i(6, 3), Vector2i(11, 4), Vector2i(17, 14)]
const ROUTE_OBJECTS: Array = [["crag", Vector2i(10, 12)], ["stone", Vector2i(15, 9)], ["stone", Vector2i(5, 14)],
	["stone", Vector2i(9, 3)]]
const ROUTE_PEOPLE: Array = [["Youngster", "youngster", Vector2i(15, 8), TDir.UP, 0], ["Lass", "lass", Vector2i(2, 13), TDir.DOWN, 2]]

var _lib: MeshLibrary
var _assets_root: String = "res://"
var _out_root: String = "res://"
var _land: TTerrain3D


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() >= 2 and args[0] == "characters":
		_convert_characters(args[1])
	elif args.size() >= 2 and args[0] == "maps":
		if args.size() >= 4:
			_assets_root = args[2]
			_out_root = args[3]
		_lib = load(_out_root.path_join(LIB))
		DirAccess.make_dir_recursive_absolute(_out_root.path_join(TOWN_MAP).get_base_dir())
		_save(_town(_layout(args[1], "LittlerootTown")), _out_root.path_join(TOWN_MAP))
		_save(_route(_layout(args[1], "Route101")), _out_root.path_join(ROUTE_MAP))
	else:
		push_error("usage: -- characters <dir with BW2 sheets> | -- maps <pokeemerald dir> [<assets root> <output root>]")
	quit()


func _convert_characters(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_assets_root.path_join(CHARACTERS)))
	for pair: Array in [["nate", "nate/andar_correr.png"], ["lass", "lass/andar.png"], ["hiker", "hiker/andar.png"],
			["youngster", "youngster/andar.png"]]:
		var src: Image = Image.load_from_file(dir.path_join(pair[1]))
		src.convert(Image.FORMAT_RGBA8)
		var frame: int = src.get_width() / 3
		var out: Image = Image.create_empty(frame * 3, frame * 4, false, Image.FORMAT_RGBA8)
		for row: int in 4:
			out.blit_rect(src, Rect2i(0, SHEET_ROWS[row] * frame, frame * 3, frame), Vector2i(0, row * frame))
		out.save_png(ProjectSettings.globalize_path(_assets_root.path_join(CHARACTERS) + pair[0] + ".png"))
		print("sheet ", pair[0])


func _layout(pokeemerald: String, layout: String) -> PackedByteArray:
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(pokeemerald.path_join("data/layouts/%s/map.bin" % layout))
	if bytes.size() != SIDE * SIDE * 2:
		push_error("missing pokeemerald layout " + layout)
	return bytes


func _metatile(bytes: PackedByteArray, x: int, y: int) -> int:
	return bytes.decode_u16((y * SIDE + x) * 2) & 0x3ff


func _reset() -> void:
	_land = TTerrain3D.new(_lib)
	var side: int = SIDE + 2 * MARGIN
	_land.fill(Rect2i(0, 0, side, side), "grass", 0)


func _rect(a: Vector2i, b: Vector2i, key: String) -> void:
	var area: Rect2i = Rect2i(a.min(b) + Vector2i(MARGIN, MARGIN), (a - b).abs() + Vector2i.ONE)
	_land.fill(area, key, -1, true)


func _inside(c: Vector2i) -> bool:
	var e: Vector2i = c - Vector2i(MARGIN, MARGIN)
	return e.x >= 0 and e.x < SIDE and e.y >= 0 and e.y < SIDE


func _town(bytes: PackedByteArray) -> TesseraMap3D:
	_reset()
	var m: Vector2i = Vector2i(MARGIN, MARGIN)
	var side: int = SIDE + 2 * MARGIN
	var trees: Array[Vector2i] = []
	for y: int in SIDE:
		for x: int in SIDE:
			var tile: int = _metatile(bytes, x, y)
			var c: Vector2i = Vector2i(x, y) + m
			if tile == M_FLOWERS:
				_land.paint(c, "flowers")
			elif tile == M_SAND:
				_land.paint(c, "path")
			elif tile in M_TREES:
				trees.append(c)
	for y: int in range(0, side, 2):
		for x: int in range(0, side, 2):
			var c: Vector2i = Vector2i(x, y)
			if not _inside(c) and not (y < MARGIN and (x - MARGIN) in TOWN_EXIT):
				trees.append(c)
	for c: Vector2i in trees:
		_land.set_object(c, "hiun_tree")
	for pair: Array in TOWN_ROADS:
		_rect(pair[0], pair[1], "path")
	for pair: Array in TOWN_POND:
		_rect(pair[0], pair[1], "pond")
	_rect(TOWN_GARDEN[0], TOWN_GARDEN[1], "flowers")
	for pair: Array in TOWN_BEDS:
		_rect(pair[0], pair[1], "flowers")
	for o: Array in TOWN_OBJECTS:
		_land.set_object((o[1] as Vector2i) + m, o[0])
	for c: Vector2i in _land.ground.keys():
		if not _inside(c) and not (c.y < MARGIN and (c.x - MARGIN) in TOWN_EXIT):
			_land.set_level(c, 1)
	for b: Dictionary in BUILDINGS:
		var door: Vector2i = (b.door as Vector2i) + m
		var anchor: Vector2i = door + Vector2i(int(b.dx) - 1, -2)
		var origin: Vector2 = Vector2((anchor.x + 1) * 16.0, (anchor.y + 1) * 16.0)
		var box: Array = b.box
		for c: Vector2i in _land.ground.keys():
			var cx: float = (c.x + 0.5) * 16.0 - origin.x
			var cz: float = (c.y + 0.5) * 16.0 - origin.y
			if cx > box[0] and cx < box[2] and cz > box[1] and cz < box[3] and c.x == door.x and c.y > door.y:
				_land.allow(c)
		_land.set_object(anchor, b.item)
		_land.set_object(door, b.leaf)
	for s: Array in TOWN_SIGNS:
		_land.set_object((s[0] as Vector2i) + m, s[1])
	var map: TesseraMap3D = _build_map("VillaRaiz")
	_add_people(map, TOWN_PEOPLE, TOWN_ARRIVAL + m, TDir.DOWN)
	_warp(map, "North", Vector2i(TOWN_EXIT[0] + MARGIN, 0), TOWN_EXIT.size(), _out_root.path_join(ROUTE_MAP), "South", TDir.DOWN)
	return map


func _upper(x: int, y: int) -> bool:
	return y <= 5 or (y == 6 and x <= 5)


func _route(bytes: PackedByteArray) -> TesseraMap3D:
	_reset()
	var m: Vector2i = Vector2i(MARGIN, MARGIN)
	var side: int = SIDE + 2 * MARGIN
	var trees: Array[Vector2i] = []
	for c: Vector2i in _land.ground.keys():
		var e: Vector2i = c - m
		var north: bool = e.y < 0 and e.x in ROUTE_NORTH_EXIT
		var south: bool = e.y >= SIDE and e.x in ROUTE_SOUTH_EXIT
		var level: int = 1 if _upper(clampi(e.x, 0, SIDE - 1), clampi(e.y, 0, SIDE - 1)) else 0
		if not _inside(c) and not north and not south:
			level += 1
			if c.x % 2 == 0 and c.y % 2 == 0:
				trees.append(c)
		_land.set_level(c, level)
	for y: int in SIDE:
		for x: int in SIDE:
			var tile: int = _metatile(bytes, x, y)
			var c: Vector2i = Vector2i(x, y) + m
			if tile == M_TALL_GRASS:
				_land.paint(c, "tall_grass")
			elif tile in M_TREES:
				trees.append(c)
			elif tile in M_CLEARING:
				_land.paint(c, "path" if y <= 1 else "pond")
	for x: int in range(ROUTE_SLOPE[0], ROUTE_SLOPE[1] + 1):
		var c: Vector2i = Vector2i(x, ROUTE_SLOPE_ROW) + m
		_land.paint(c, "grass")
		_land.set_level(c, 0)
		_land.set_ramp(c, "grass_slope")
	for x: int in range(ROUTE_HILL[0], ROUTE_HILL[1] + 1):
		var c: Vector2i = Vector2i(x, ROUTE_HILL_ROW) + m
		_land.paint(c, "mountain")
		_land.set_level(c, 1)
		_land.block(c)
	for y: int in MARGIN:
		for x: int in [8, 9, 10]:
			_land.paint(Vector2i(x + MARGIN, y), "path")
	for y: int in range(MARGIN + 17, side):
		for x: int in ROUTE_SOUTH_EXIT:
			_land.paint(Vector2i(x + MARGIN, y), "path")
	for c: Vector2i in ROUTE_FLOWERS:
		_land.paint(c + m, "flowers")
	for o: Array in ROUTE_OBJECTS:
		_land.set_object((o[1] as Vector2i) + m, o[0])
	_land.set_object(ROUTE_SIGN + m, "wood_sign")
	for c: Vector2i in trees:
		_land.set_object(c, "hiun_tree")
	var map: TesseraMap3D = _build_map("Ruta101")
	_add_people(map, ROUTE_PEOPLE, Vector2i(ROUTE_SOUTH_EXIT[0] + MARGIN, side - 3), TDir.UP)
	_warp(map, "South", Vector2i(ROUTE_SOUTH_EXIT[0] + MARGIN, side - 1), ROUTE_SOUTH_EXIT.size(), _out_root.path_join(TOWN_MAP), "North", TDir.UP, true)
	return map


func _build_map(map_name: String) -> TesseraMap3D:
	var map: TesseraMap3D = TesseraMap3D.new()
	map.name = map_name
	var gm: GridMap = GridMap.new()
	gm.name = "Terrain"
	gm.mesh_library = _lib
	gm.cell_size = Vector3.ONE
	gm.cell_center_y = false
	map.add_child(gm)
	gm.owner = map
	var col: GridMap = GridMap.new()
	col.name = TesseraMap3D.COLLISION_MAP_NAME
	col.mesh_library = load(_out_root.path_join(COLLISION_LIB))
	col.cell_size = Vector3.ONE
	col.cell_center_y = false
	map.add_child(col)
	col.owner = map
	_land.apply(gm, col)
	var env: WorldEnvironment = WorldEnvironment.new()
	env.name = "Environment"
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = SKY
	map.add_child(env)
	env.owner = map
	var actors: Node3D = Node3D.new()
	actors.name = "Actors"
	map.add_child(actors)
	actors.owner = map
	var ui: CanvasLayer = CanvasLayer.new()
	ui.name = "UI"
	map.add_child(ui)
	ui.owner = map
	var pad: TesseraTouchPad = TesseraTouchPad.new()
	pad.name = "TouchPad"
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(pad)
	pad.owner = map
	return map


func _add_people(map: TesseraMap3D, people: Array, arrival: Vector2i, facing: int) -> void:
	var actors: Node = map.get_node("Actors")
	_actor(map, actors, "Player", "nate", arrival, facing, true, 0)
	for p: Array in people:
		_actor(map, actors, p[0], p[1], (p[2] as Vector2i) + Vector2i(MARGIN, MARGIN), p[3], false, p[4])


func _actor(map: Node, parent: Node, actor_name: String, sheet: String, cell: Vector2i, facing: int,
		player: bool, code: int) -> void:
	var a: TesseraActor3D = TesseraActor3D.new()
	a.name = actor_name
	a.sheet = load(_assets_root.path_join(CHARACTERS) + sheet + ".png")
	a.facing = facing
	a.is_player = player
	a.movement = TesseraActor.Movement.LOOK_AROUND if code == 2 else TesseraActor.Movement.FACE
	a.position = Vector3(cell.x + 0.5, _land.level_of(cell) + 1.0, cell.y + 0.5)
	parent.add_child(a)
	a.owner = map


func _warp(map: TesseraMap3D, warp_name: String, cell: Vector2i, width: int, to_map: String, to_warp: String, facing: int,
		back: bool = false) -> void:
	var warp: TesseraWarp3D = TesseraWarp3D.new()
	warp.name = warp_name
	warp.target_map = to_map
	warp.target_warp = to_warp
	warp.size = Vector2i(width, 1)
	warp.arrival_facing = facing
	warp.back = back
	warp.position = Vector3(cell.x + 0.5, _land.level_of(cell) + 1.0, cell.y + 0.5)
	map.add_child(warp)
	warp.owner = map


func _save(map: TesseraMap3D, path: String) -> void:
	var packed: PackedScene = PackedScene.new()
	packed.pack(map)
	map.free()
	ResourceSaver.save(packed, path)
	print("saved ", path)
