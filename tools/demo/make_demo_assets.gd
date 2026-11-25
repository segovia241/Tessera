extends SceneTree

const T: int = 16
const ROOT: String = "res://"
const TILES_PNG: String = "res://assets/tiles/tiles.png"
const COLLISION_PNG: String = "res://assets/tiles/collision.png"
const HERO_PNG: String = "res://assets/characters/hero.png"
const NPC_PNGS: PackedStringArray = ["res://assets/characters/npc_blue.png", "res://assets/characters/npc_green.png", "res://assets/characters/npc_purple.png"]
const TILESET_PATH: String = "res://tilesets/demo_tiles.tres"
const COLLISION_TILESET_PATH: String = "res://tilesets/collision_tiles.tres"
const MAP_PATH: String = "res://maps/demo_map.tscn"

const MAP_ROWS: PackedStringArray = [
	"########################",
	"#TT..,,,,,,.....PPPPPPP#",
	"#T...,,,,,,.....PPPPPPP#",
	"#....,,,,,,.....PPPPPPP#",
	"#...............CCCSCCC#",
	"#==========.....=======#",
	"#.........=............#",
	"#.*.......=.....~~~~~..#",
	"#vvvvvv...=.....~~~~~..#",
	"#.........=.....~~~~~..#",
	"#..T......=............#",
	"#.........=....FFFF....#",
	"#.....*...=............#",
	"#..IIIII..=......*.....#",
	"#..IIIII..=............#",
	"#..IIIII..=....T.......#",
	"#......................#",
	"########################",
]

const LEGEND: Dictionary = {
	".": [Vector2i(0, 0), false, 3, ""],
	"=": [Vector2i(1, 0), false, 3, ""],
	",": [Vector2i(2, 0), false, 3, "tall_grass"],
	"#": [Vector2i(3, 0), true, 3, ""],
	"~": [Vector2i(4, 0), false, 3, "water"],
	"v": [Vector2i(5, 0), false, 3, "ledge_down"],
	"T": [Vector2i(6, 0), true, 3, ""],
	"*": [Vector2i(7, 0), false, 3, ""],
	"P": [Vector2i(0, 1), false, 4, ""],
	"C": [Vector2i(1, 1), true, 3, ""],
	"S": [Vector2i(2, 1), false, 0, ""],
	"I": [Vector2i(3, 1), false, 3, "ice"],
	"F": [Vector2i(4, 1), false, 3, "wall_up"],
	"<": [Vector2i(5, 1), false, 3, "ledge_left"],
	">": [Vector2i(6, 1), false, 3, "ledge_right"],
	"B": [Vector2i(7, 1), true, 3, ""],
}

const DIGITS: PackedStringArray = [
	"111101101101111", "010110010010111", "111001111100111", "111001111001111", "101101111001001",
	"111100111001111", "111100111101111", "111001001001001", "111101111101111", "111101111001111",
]


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("images"):
		_make_images()
	elif args.has("scene"):
		_make_tilesets_and_scene()
	else:
		push_error("usage: -- images | scene")
	quit()


func _make_images() -> void:
	for dir: String in ["res://assets/characters", "res://assets/tiles"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	_save(_tiles_image(), TILES_PNG)
	_save(_collision_image(), COLLISION_PNG)
	_save(_character_image(Color("c8402f"), Color("3a2a1e")), HERO_PNG)
	var colors: Array[Color] = [Color("3f6fc8"), Color("3f9a52"), Color("8a4fb0")]
	var hair: Array[Color] = [Color("1e1e1e"), Color("c89a3a"), Color("6b3a1e")]
	for i: int in NPC_PNGS.size():
		_save(_character_image(colors[i], hair[i]), NPC_PNGS[i])


func _save(img: Image, path: String) -> void:
	var err: int = img.save_png(ProjectSettings.globalize_path(path))
	if err != OK:
		push_error("cannot save " + path)


func _noise(x: int, y: int, salt: int) -> int:
	var h: int = (x * 374761393 + y * 668265263 + salt * 1274126177) & 0x7FFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF
	return h % 100


func _tile_fill(img: Image, tile: Vector2i, base: Color, speck: Color, density: int, salt: int) -> void:
	for y: int in T:
		for x: int in T:
			var c: Color = speck if _noise(x, y, salt) < density else base
			img.set_pixel(tile.x * T + x, tile.y * T + y, c)


func _rect(img: Image, tile: Vector2i, r: Rect2i, color: Color) -> void:
	for y: int in range(r.position.y, r.end.y):
		for x: int in range(r.position.x, r.end.x):
			if x >= 0 and y >= 0 and x < T and y < T:
				img.set_pixel(tile.x * T + x, tile.y * T + y, color)


func _tiles_image() -> Image:
	var img: Image = Image.create(T * 8, T * 2, false, Image.FORMAT_RGBA8)
	var grass: Color = Color("6cc04a")
	var grass_dark: Color = Color("58a83c")
	_tile_fill(img, Vector2i(0, 0), grass, grass_dark, 12, 1)
	_tile_fill(img, Vector2i(1, 0), Color("d8c08a"), Color("c4aa72"), 15, 2)
	_tile_fill(img, Vector2i(2, 0), grass, grass_dark, 12, 3)
	for i: int in 4:
		var bx: int = (i % 2) * 8
		var by: int = (i / 2) * 8
		_rect(img, Vector2i(2, 0), Rect2i(bx + 1, by + 2, 6, 5), Color("3f8a2e"))
		_rect(img, Vector2i(2, 0), Rect2i(bx + 2, by + 1, 1, 2), Color("2f6e22"))
		_rect(img, Vector2i(2, 0), Rect2i(bx + 5, by + 1, 1, 2), Color("2f6e22"))
	_tile_fill(img, Vector2i(3, 0), Color("8a8a96"), Color("74747f"), 20, 4)
	_rect(img, Vector2i(3, 0), Rect2i(0, 7, 16, 1), Color("5c5c66"))
	_rect(img, Vector2i(3, 0), Rect2i(7, 0, 1, 7), Color("5c5c66"))
	_rect(img, Vector2i(3, 0), Rect2i(3, 8, 1, 8), Color("5c5c66"))
	_tile_fill(img, Vector2i(4, 0), Color("3c7ad8"), Color("6a9ae6"), 8, 5)
	_rect(img, Vector2i(4, 0), Rect2i(3, 4, 4, 1), Color("a8c8f4"))
	_rect(img, Vector2i(4, 0), Rect2i(9, 11, 4, 1), Color("a8c8f4"))
	_tile_fill(img, Vector2i(5, 0), grass, grass_dark, 12, 6)
	_rect(img, Vector2i(5, 0), Rect2i(0, 9, 16, 3), Color("8a6a3a"))
	_rect(img, Vector2i(5, 0), Rect2i(0, 12, 16, 1), Color("5a4224"))
	_tile_fill(img, Vector2i(6, 0), grass, grass_dark, 12, 7)
	_rect(img, Vector2i(6, 0), Rect2i(6, 11, 4, 5), Color("6a4a2a"))
	_rect(img, Vector2i(6, 0), Rect2i(2, 1, 12, 11), Color("2f7a2e"))
	_rect(img, Vector2i(6, 0), Rect2i(4, 3, 4, 3), Color("4a9a3e"))
	_tile_fill(img, Vector2i(7, 0), grass, grass_dark, 12, 8)
	for p: Vector2i in [Vector2i(3, 3), Vector2i(10, 5), Vector2i(5, 11), Vector2i(12, 12)]:
		_rect(img, Vector2i(7, 0), Rect2i(p.x - 1, p.y, 3, 1), Color("f4e04a"))
		_rect(img, Vector2i(7, 0), Rect2i(p.x, p.y - 1, 1, 3), Color("f4e04a"))
		_rect(img, Vector2i(7, 0), Rect2i(p.x, p.y, 1, 1), Color("e05a3a"))
	_tile_fill(img, Vector2i(0, 1), Color("b89a6a"), Color("a48656"), 15, 9)
	_tile_fill(img, Vector2i(1, 1), Color("8a6a4a"), Color("74563a"), 25, 10)
	_rect(img, Vector2i(1, 1), Rect2i(0, 0, 16, 2), Color("c8aa7a"))
	_rect(img, Vector2i(1, 1), Rect2i(0, 8, 16, 1), Color("5c4430"))
	_tile_fill(img, Vector2i(2, 1), Color("a8a8b0"), Color("a8a8b0"), 0, 11)
	for s: int in 4:
		_rect(img, Vector2i(2, 1), Rect2i(1, s * 4 + 3, 14, 1), Color("6c6c76"))
	_tile_fill(img, Vector2i(3, 1), Color("bfe6f4"), Color("e8f6fc"), 10, 12)
	_rect(img, Vector2i(3, 1), Rect2i(3, 3, 5, 1), Color.WHITE)
	_tile_fill(img, Vector2i(4, 1), grass, grass_dark, 12, 13)
	_rect(img, Vector2i(4, 1), Rect2i(0, 1, 16, 2), Color("a87a4a"))
	_rect(img, Vector2i(4, 1), Rect2i(2, 0, 2, 6), Color("7a5430"))
	_rect(img, Vector2i(4, 1), Rect2i(12, 0, 2, 6), Color("7a5430"))
	_tile_fill(img, Vector2i(5, 1), grass, grass_dark, 12, 14)
	_rect(img, Vector2i(5, 1), Rect2i(4, 0, 3, 16), Color("8a6a3a"))
	_rect(img, Vector2i(5, 1), Rect2i(3, 0, 1, 16), Color("5a4224"))
	_tile_fill(img, Vector2i(6, 1), grass, grass_dark, 12, 15)
	_rect(img, Vector2i(6, 1), Rect2i(9, 0, 3, 16), Color("8a6a3a"))
	_rect(img, Vector2i(6, 1), Rect2i(12, 0, 1, 16), Color("5a4224"))
	_tile_fill(img, Vector2i(7, 1), grass, grass_dark, 12, 16)
	_rect(img, Vector2i(7, 1), Rect2i(7, 8, 2, 8), Color("6a4a2a"))
	_rect(img, Vector2i(7, 1), Rect2i(2, 2, 12, 7), Color("c8a46a"))
	_rect(img, Vector2i(7, 1), Rect2i(4, 4, 8, 1), Color("6a4a2a"))
	_rect(img, Vector2i(7, 1), Rect2i(4, 6, 6, 1), Color("6a4a2a"))
	return img


func _digit(img: Image, origin: Vector2i, value: int, color: Color) -> void:
	var text: String = str(value)
	for i: int in text.length():
		var pattern: String = DIGITS[text.unicode_at(i) - 48]
		for k: int in 15:
			if pattern[k] == "1":
				img.set_pixel(origin.x + i * 4 + k % 3, origin.y + k / 3, color)


func _collision_image() -> Image:
	var img: Image = Image.create(T * 16, T * 2, false, Image.FORMAT_RGBA8)
	for e: int in 16:
		var hue: float = float(e) / 16.0
		var pass_color: Color = Color.from_hsv(hue, 0.6, 0.9, 0.45)
		_tile_fill(img, Vector2i(e, 0), pass_color, pass_color, 0, 0)
		_digit(img, Vector2i(e * T + 2, 2), e, Color.BLACK)
		_tile_fill(img, Vector2i(e, 1), Color(0.85, 0.1, 0.1, 0.55), Color(0.85, 0.1, 0.1, 0.55), 0, 0)
		for d: int in T:
			img.set_pixel(e * T + d, T + d, Color(0.4, 0, 0, 0.8))
			img.set_pixel(e * T + T - 1 - d, T + d, Color(0.4, 0, 0, 0.8))
		_digit(img, Vector2i(e * T + 2, T + 2), e, Color.WHITE)
	return img


func _character_image(body: Color, hair: Color) -> Image:
	var img: Image = Image.create(T * 3, T * 4, false, Image.FORMAT_RGBA8)
	var skin: Color = Color("f0c8a0")
	var outline: Color = Color("1e1a24")
	var legs: Color = Color("3a3a5a")
	for row: int in 4:
		var dir: int = row + 1
		for col: int in 3:
			var ox: int = col * T
			var oy: int = row * T
			var lift: int = 1 if col != 0 else 0
			var step_left: bool = col == 1
			_char_rect(img, ox, oy, Rect2i(4, 13, 3, 3 - (1 if step_left else 0)), legs)
			_char_rect(img, ox, oy, Rect2i(9, 13, 3, 3 - (1 if col == 2 else 0)), legs)
			_char_rect(img, ox, oy, Rect2i(3, 7 - lift, 10, 7), body)
			_char_rect(img, ox, oy, Rect2i(3, 13 - lift, 10, 1), body.darkened(0.3))
			_char_rect(img, ox, oy, Rect2i(4, 1 - lift, 8, 7), skin)
			_char_rect(img, ox, oy, Rect2i(4, 1 - lift, 8, 2), hair)
			match dir:
				TDir.DOWN:
					_char_rect(img, ox, oy, Rect2i(5, 4 - lift, 1, 2), outline)
					_char_rect(img, ox, oy, Rect2i(10, 4 - lift, 1, 2), outline)
				TDir.UP:
					_char_rect(img, ox, oy, Rect2i(4, 1 - lift, 8, 6), hair)
				TDir.LEFT:
					_char_rect(img, ox, oy, Rect2i(8, 1 - lift, 4, 5), hair)
					_char_rect(img, ox, oy, Rect2i(5, 4 - lift, 1, 2), outline)
				TDir.RIGHT:
					_char_rect(img, ox, oy, Rect2i(4, 1 - lift, 4, 5), hair)
					_char_rect(img, ox, oy, Rect2i(10, 4 - lift, 1, 2), outline)
	return img


func _char_rect(img: Image, ox: int, oy: int, r: Rect2i, color: Color) -> void:
	for y: int in range(r.position.y, r.end.y):
		for x: int in range(r.position.x, r.end.x):
			if x >= 0 and y >= 0 and x < T and y < T:
				img.set_pixel(ox + x, oy + y, color)


func _add_layers(ts: TileSet, with_behavior: bool) -> void:
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(0, "blocked")
	ts.set_custom_data_layer_type(0, TYPE_BOOL)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(1, "elevation")
	ts.set_custom_data_layer_type(1, TYPE_INT)
	if with_behavior:
		ts.add_custom_data_layer()
		ts.set_custom_data_layer_name(2, "behavior")
		ts.set_custom_data_layer_type(2, TYPE_STRING)


func _make_tilesets_and_scene() -> void:
	for dir: String in ["res://tilesets", "res://maps"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var tiles: TileSet = TileSet.new()
	tiles.tile_size = Vector2i(T, T)
	_add_layers(tiles, true)
	var src: TileSetAtlasSource = TileSetAtlasSource.new()
	src.texture = load(TILES_PNG)
	src.texture_region_size = Vector2i(T, T)
	tiles.add_source(src, 0)
	for key: String in LEGEND:
		var spec: Array = LEGEND[key]
		var coords: Vector2i = spec[0]
		src.create_tile(coords)
		var data: TileData = src.get_tile_data(coords, 0)
		data.set_custom_data("blocked", spec[1])
		data.set_custom_data("elevation", spec[2])
		data.set_custom_data("behavior", spec[3])
	ResourceSaver.save(tiles, TILESET_PATH)
	var collision: TileSet = TileSet.new()
	collision.tile_size = Vector2i(T, T)
	_add_layers(collision, false)
	var csrc: TileSetAtlasSource = TileSetAtlasSource.new()
	csrc.texture = load(COLLISION_PNG)
	csrc.texture_region_size = Vector2i(T, T)
	collision.add_source(csrc, 0)
	for row: int in 2:
		for e: int in 16:
			var coords: Vector2i = Vector2i(e, row)
			csrc.create_tile(coords)
			csrc.get_tile_data(coords, 0).set_custom_data("blocked", row == 1)
			csrc.get_tile_data(coords, 0).set_custom_data("elevation", e)
	ResourceSaver.save(collision, COLLISION_TILESET_PATH)
	tiles = load(TILESET_PATH)
	collision = load(COLLISION_TILESET_PATH)
	var map_script: Script = load("res://addons/tessera_runtime/nodes/tessera_map.gd")
	var actor_script: Script = load("res://addons/tessera_runtime/nodes/tessera_actor.gd")
	var player_script: Script = load("res://addons/tessera_runtime/nodes/tessera_player.gd")
	var pad_script: Script = load("res://addons/tessera_runtime/input/tessera_touch_pad.gd")
	var network_script: Script = load("res://addons/tessera_runtime/nodes/tessera_network.gd")
	var menu_script: Script = load("res://addons/tessera_runtime/ui/tessera_multiplayer_menu.gd")
	var tags_script: Script = load("res://addons/tessera_runtime/ui/tessera_name_tags.gd")
	var controls_script: Script = load("res://addons/tessera_runtime/ui/tessera_controls_menu.gd")
	var map: Node2D = map_script.new()
	map.name = "DemoMap"
	var ground: TileMapLayer = TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = tiles
	map.add_child(ground)
	for y: int in MAP_ROWS.size():
		var row: String = MAP_ROWS[y]
		if row.length() != MAP_ROWS[0].length():
			push_error("row %d has length %d" % [y, row.length()])
		for x: int in row.length():
			ground.set_cell(Vector2i(x, y), 0, (LEGEND[row[x]] as Array)[0])
	var col: TileMapLayer = TileMapLayer.new()
	col.name = "Collision"
	col.tile_set = collision
	col.modulate = Color(1, 1, 1, 0.8)
	map.add_child(col)
	var actors: Node2D = Node2D.new()
	actors.name = "Actors"
	actors.y_sort_enabled = true
	map.add_child(actors)
	var player: Node2D = player_script.new()
	player.name = "Player"
	player.set("sheet", load(HERO_PNG))
	player.set("facing", TDir.DOWN)
	player.position = _cell_pos(Vector2i(5, 6))
	actors.add_child(player)
	var npcs: Array = [
		["Wanderer", Vector2i(8, 2), 2, Vector2i(2, 1), "", NPC_PNGS[0]],
		["Watcher", Vector2i(20, 2), 1, Vector2i(-1, -1), "", NPC_PNGS[1]],
		["Walker", Vector2i(12, 9), 3, Vector2i(2, 0), "R", NPC_PNGS[2]],
	]
	var nodes: Array[Node] = [ground, col, actors, player]
	for spec: Array in npcs:
		var npc: Node2D = actor_script.new()
		npc.name = spec[0]
		npc.position = _cell_pos(spec[1])
		npc.set("movement", spec[2])
		npc.set("walk_area", spec[3])
		npc.set("route", spec[4])
		npc.set("sheet", load(spec[5]))
		actors.add_child(npc)
		nodes.append(npc)
	var ui: CanvasLayer = CanvasLayer.new()
	ui.name = "UI"
	map.add_child(ui)
	var pad: Control = pad_script.new()
	pad.name = "TouchPad"
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(pad)
	nodes.append(ui)
	nodes.append(pad)
	var network: Node = network_script.new()
	network.name = "Network"
	map.add_child(network)
	nodes.append(network)
	var tags: Node = tags_script.new()
	tags.name = "NameTags"
	map.add_child(tags)
	nodes.append(tags)
	var menu: CanvasLayer = menu_script.new()
	menu.name = "MultiplayerMenu"
	map.add_child(menu)
	nodes.append(menu)
	var controls: CanvasLayer = controls_script.new()
	controls.name = "ControlsMenu"
	map.add_child(controls)
	nodes.append(controls)
	for node: Node in nodes:
		node.owner = map
	var packed: PackedScene = PackedScene.new()
	packed.pack(map)
	ResourceSaver.save(packed, MAP_PATH)
	map.free()


func _cell_pos(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * T + T / 2.0, cell.y * T + T)
