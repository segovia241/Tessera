extends TTest

var folder: String = ""


func run() -> void:
	folder = OS.get_environment("HOME").path_join(".cache/tessera_tests/map_converter_3d")
	DirAccess.make_dir_recursive_absolute(folder)
	for png: String in ["grass.png", "wall.png", "lip.png", "tree.png"]:
		var img: Image = Image.create(16, 8 if png == "lip.png" else 16, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.3, 0.6, 0.3))
		img.save_png(folder.path_join(png))
	var library: MeshLibrary = TTileLibrary3D.build(TTileset3D.from_dictionary({"folder": folder, "wall": "wall.png", "lip": "lip.png",
		"ground": [{"key": "grass", "name": "Grass", "top": "grass.png", "steps": true},
			{"key": "tall_grass", "name": "Tall grass [tall_grass]", "top": "grass.png", "steps": true}],
		"objects": [{"key": "tree", "name": "Tree", "form": "cross", "sprite": "tree.png"}]}))
	var source: TesseraMap = _make_2d_map()
	var grid: TMapGrid = source.build_grid()
	var rules: TTileRules3D = TTileRules3D.from_dictionary({"data": "name", "default": "grass",
		"tiles": {"tree": {"ground": "grass", "object": "tree"}}, "behaviors": {"tall_grass": {"ground": "tall_grass"}},
		"cells": {"5,0": {"ground": "tall_grass"}}})
	check_eq(rules.rule_for(Vector2i(5, 0), "plain", "normal"), {"ground": "tall_grass"}, "a cell rule wins over everything")
	check_eq(rules.rule_for(Vector2i(0, 0), "tree", "normal").get("object", ""), "tree", "then the tile's own rule")
	check_eq(rules.rule_for(Vector2i(0, 0), "plain", "tall_grass").get("ground", ""), "tall_grass", "then its behavior")
	check_eq(rules.rule_for(Vector2i(0, 0), "plain", "normal").get("ground", ""), "grass", "then the default")
	var converter: TMapConverter3D = TMapConverter3D.new(library, rules)
	var map: TesseraMap3D = converter.convert(source)
	check(converter.mismatches.is_empty(), "every cell keeps its 2D collision, elevation and behavior: %s" % str(converter.mismatches))
	var seen: TMapGrid = map.build_grid()
	var same: bool = true
	for y: int in range(grid.rect.position.y, grid.rect.end.y):
		for x: int in range(grid.rect.position.x, grid.rect.end.x):
			var c: Vector2i = Vector2i(x, y)
			same = same and seen.is_blocked(c) == grid.is_blocked(c) and seen.elevation_at(c) == grid.elevation_at(c) \
				and seen.behavior_at(c) == grid.behavior_at(c)
	check(same, "the 3D grid equals the 2D grid cell by cell")
	check(grid.is_blocked(Vector2i(2, 0)) and seen.is_blocked(Vector2i(2, 0)), "a blocked 2D tile blocks in 3D")
	check_eq(seen.elevation_at(Vector2i(3, 2)), 4, "a raised 2D cell keeps its elevation")
	check_eq(seen.elevation_at(Vector2i(4, 2)), TMapGrid.ELEVATION_MULTI_LEVEL, "and so does an elevation 3D levels cannot show")
	check_eq(seen.behavior_at(Vector2i(1, 1)), TBehavior.TALL_GRASS, "tall grass stays tall grass")
	check_eq(seen.behavior_at(Vector2i(5, 1)), TBehavior.LEDGE_DOWN, "and a behavior no 3D tile has is set by the collision map")
	var terrain: GridMap = map.find_grid_map()
	var items: Dictionary = library.get_meta(TTileLibrary3D.ITEMS)
	check_eq(terrain.get_cell_item(Vector3i(0, 1, 3)), int(items["tree"]), "a tile rule with an object places it")
	check(terrain.get_cell_item(Vector3i(3, 1, 2)) != GridMap.INVALID_CELL_ITEM, "a raised cell is painted one level up")
	var actors: Array[Node] = map.find_children("*", "TesseraActor3D", true, false)
	check_eq(actors.size(), 2, "both characters come over")
	var npc: TesseraActor3D = map.find_child("Neighbor", true, false) as TesseraActor3D
	var original: TesseraActor = source.find_child("Neighbor", true, false) as TesseraActor
	var settings_kept: bool = npc != null
	for property: StringName in TesseraActor3D.SETTINGS:
		settings_kept = settings_kept and npc.get(property) == original.get(property)
	check(settings_kept, "with every setting")
	check(npc != null and map.local_to_cell(npc.position) == Vector2i(4, 1) and not npc.is_player, "on its cell")
	var player: TesseraActor3D = map.find_child("Player", true, false) as TesseraActor3D
	check(player != null and player.is_player, "the player stays the player")
	var warp: TesseraWarp3D = map.find_child("Exit", true, false) as TesseraWarp3D
	check(warp != null and warp.target_map == "res://next.tscn" and warp.target_warp == &"In" and warp.size == Vector2i(2, 1)
		and warp.arrival_facing == TDir.UP, "the warp comes over with its target")
	check(warp != null and map.local_to_cell(warp.position) == Vector2i(1, 3), "on its cell")
	check(map.find_child("UI", false, false) is CanvasLayer and map.find_child("Pad", true, false) != null, "the UI layer is copied")
	check(map.properties == source.properties and map.world_seed == 7, "the map keeps its properties and seed")
	var saved: PackedScene = PackedScene.new()
	check_eq(saved.pack(map), OK, "the result can be saved as a scene")
	var reloaded: TesseraMap3D = saved.instantiate() as TesseraMap3D
	check(reloaded.find_child("Neighbor", true, false) is TesseraActor3D and reloaded.find_collision_map() != null, "with its events and collision")
	reloaded.free()
	map.free()
	source.free()
	for file: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)


func _make_2d_map() -> TesseraMap:
	var ts: TileSet = TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	for layer: Array in [["blocked", TYPE_BOOL], ["elevation", TYPE_INT], ["behavior", TYPE_STRING], ["name", TYPE_STRING]]:
		ts.add_custom_data_layer()
		ts.set_custom_data_layer_name(ts.get_custom_data_layers_count() - 1, layer[0])
		ts.set_custom_data_layer_type(ts.get_custom_data_layers_count() - 1, layer[1])
	var img: Image = Image.create(16 * 6, 16, false, Image.FORMAT_RGBA8)
	var atlas: TileSetAtlasSource = TileSetAtlasSource.new()
	atlas.texture = ImageTexture.create_from_image(img)
	atlas.texture_region_size = Vector2i(16, 16)
	ts.add_source(atlas, 0)
	var defs: Array = [["plain", false, 3, ""], ["tall", false, 3, "tall_grass"], ["wall", true, 3, ""], ["high", false, 4, ""],
		["tree", true, 3, ""], ["ledge", false, 3, "ledge_down"]]
	for i: int in defs.size():
		atlas.create_tile(Vector2i(i, 0))
		var td: TileData = atlas.get_tile_data(Vector2i(i, 0), 0)
		td.set_custom_data("name", defs[i][0])
		td.set_custom_data("blocked", defs[i][1])
		td.set_custom_data("elevation", defs[i][2])
		td.set_custom_data("behavior", defs[i][3])
	var map: TesseraMap = TesseraMap.new()
	map.name = "Field"
	map.world_seed = 7
	map.properties = TMapProperties.new()
	var ground: TileMapLayer = TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = ts
	map.add_child(ground)
	for y: int in 4:
		for x: int in 6:
			ground.set_cell(Vector2i(x, y), 0, Vector2i(0, 0))
	ground.set_cell(Vector2i(1, 1), 0, Vector2i(1, 0))
	ground.set_cell(Vector2i(2, 0), 0, Vector2i(2, 0))
	ground.set_cell(Vector2i(3, 2), 0, Vector2i(3, 0))
	ground.set_cell(Vector2i(0, 3), 0, Vector2i(4, 0))
	ground.set_cell(Vector2i(5, 1), 0, Vector2i(5, 0))
	var col_ts: TileSet = TileSet.new()
	for layer: Array in [["blocked", TYPE_BOOL], ["elevation", TYPE_INT]]:
		col_ts.add_custom_data_layer()
		col_ts.set_custom_data_layer_name(col_ts.get_custom_data_layers_count() - 1, layer[0])
		col_ts.set_custom_data_layer_type(col_ts.get_custom_data_layers_count() - 1, layer[1])
	var col_atlas: TileSetAtlasSource = TileSetAtlasSource.new()
	col_atlas.texture = ImageTexture.create_from_image(Image.create(16, 16, false, Image.FORMAT_RGBA8))
	col_atlas.texture_region_size = Vector2i(16, 16)
	col_ts.add_source(col_atlas, 0)
	col_atlas.create_tile(Vector2i.ZERO)
	col_atlas.get_tile_data(Vector2i.ZERO, 0).set_custom_data("blocked", false)
	col_atlas.get_tile_data(Vector2i.ZERO, 0).set_custom_data("elevation", 15)
	var col: TileMapLayer = TileMapLayer.new()
	col.name = TesseraMap.COLLISION_LAYER_NAME
	col.tile_set = col_ts
	map.add_child(col)
	col.set_cell(Vector2i(4, 2), 0, Vector2i.ZERO)
	var player: TesseraPlayer = TesseraPlayer.new()
	player.name = "Player"
	player.position = Vector2(8, 16)
	map.add_child(player)
	var npc: TesseraActor = TesseraActor.new()
	npc.name = "Neighbor"
	npc.position = Vector2(4 * 16 + 8, 2 * 16)
	npc.movement = TesseraActor.Movement.WANDER
	npc.walk_area = Vector2i(2, 1)
	npc.directions = 5
	npc.facing = TDir.LEFT
	npc.actor_id = 12
	npc.turns_to_talker = false
	npc.route = "UD"
	npc.speed = TMotion.RUN
	map.add_child(npc)
	var warp: TesseraWarp = TesseraWarp.new()
	warp.name = "Exit"
	warp.target_map = "res://next.tscn"
	warp.target_warp = &"In"
	warp.size = Vector2i(2, 1)
	warp.arrival_facing = TDir.UP
	warp.position = Vector2(1 * 16 + 8, 3 * 16 + 8)
	map.add_child(warp)
	var ui: CanvasLayer = CanvasLayer.new()
	ui.name = "UI"
	var pad: Control = Control.new()
	pad.name = "Pad"
	ui.add_child(pad)
	map.add_child(ui)
	return map
