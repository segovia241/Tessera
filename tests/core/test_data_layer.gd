extends TTest

const MODULE_ID: int = 230
const TEMPLATE_TILES: String = "res://templates/game_base/tilesets/collision_tiles.tres"
const EMERALD_DEMO: String = "res://tests/fixtures/pokebw2_maps/maps"


func run() -> void:
	TBehavior.register(MODULE_ID, "deep_sand", TBehavior.F_CUSTOM_START)
	_test_tile_set()
	_test_grid()
	_test_legacy_collision()
	await _test_hidden_in_game()
	_test_template_tile_set()
	_test_existing_maps_unchanged()


func _test_tile_set() -> void:
	var ts: TileSet = TDataTiles.build(16)
	check(ts.has_source(TDataTiles.SOURCE_COLLISION) and ts.has_source(TDataTiles.SOURCE_BEHAVIOR), "the data tile set has a collision source and a behavior source")
	for name: String in [TDataTiles.DATA_BLOCKED, TDataTiles.DATA_ELEVATION, TDataTiles.DATA_BEHAVIOR, TDataTiles.DATA_FIELDS]:
		check(ts.get_custom_data_layer_by_name(name) >= 0, "with the custom data %s" % name)
	var collision: TileSetAtlasSource = ts.get_source(TDataTiles.SOURCE_COLLISION) as TileSetAtlasSource
	check_eq(collision.get_tiles_count(), 32, "32 collision tiles: 16 elevations, walkable and blocked")
	var block: TileData = collision.get_tile_data(TDataTiles.collision_coords(true, 4), 0)
	check(bool(block.get_custom_data("blocked")) and int(block.get_custom_data("elevation")) == 4, "column = elevation, row 1 = blocked")
	check_eq(int(block.get_custom_data("data_fields")), TDataTiles.FIELDS_COLLISION, "a collision tile sets blocked and elevation only")
	var behaviors: TileSetAtlasSource = ts.get_source(TDataTiles.SOURCE_BEHAVIOR) as TileSetAtlasSource
	var all: bool = true
	for id: int in TBehavior.ids():
		var coords: Vector2i = TDataTiles.behavior_coords(id)
		all = all and behaviors.has_tile(coords) and String(behaviors.get_tile_data(coords, 0).get_custom_data("behavior")) == TBehavior.name_of(id)
	check(all, "one behavior tile per registered behavior, by name, at column id %% 8, row id / 8")
	check(behaviors.has_tile(Vector2i(MODULE_ID % 8, MODULE_ID / 8)), "a module's behavior gets its tile too")
	check_eq(TDataTiles.behavior_at_coords(TDataTiles.behavior_coords(MODULE_ID)), MODULE_ID, "and its coords give its id back")
	check_eq(TDataTiles.label_of(TBehavior.LEDGE_DOWN), "LDG\nv", "a ledge tile reads LDG and its arrow")
	check_eq(TDataTiles.label_of(TBehavior.WALL_UP_LEFT), "WL\n^<", "a corner wall shows its two sides")
	check_eq(TDataTiles.label_of(MODULE_ID), "DEEP\nSAND", "a module behavior is labelled from its name")
	TDataTiles.set_style("deep_sand", "SAND", Color.SANDY_BROWN)
	check(TDataTiles.label_of(MODULE_ID) == "SAND" and TDataTiles.color_of(MODULE_ID) == Color.SANDY_BROWN, "or as the module styles it")
	check(TDataTiles.color_of(TBehavior.WATER) != TDataTiles.color_of(TBehavior.TALL_GRASS), "behaviors have their own colours")
	var img: Image = TDataTiles.behavior_image(16, TBehavior.ids())
	check_eq(img.get_size(), Vector2i(128, (MODULE_ID / 8 + 1) * 16), "the behavior atlas is 8 tiles wide and as tall as the highest id")
	check(img.get_pixel(1, 1).a > 0.3 and img.get_pixel(1, 1).a < 0.8, "tiles are see-through so the map shows under them")


func _ground_tiles() -> TileSet:
	var ts: TileSet = TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	for spec: Array in [["blocked", TYPE_BOOL], ["elevation", TYPE_INT], ["behavior", TYPE_STRING]]:
		ts.add_custom_data_layer()
		ts.set_custom_data_layer_name(ts.get_custom_data_layers_count() - 1, spec[0])
		ts.set_custom_data_layer_type(ts.get_custom_data_layers_count() - 1, spec[1])
	var source: TileSetAtlasSource = TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(Image.create(64, 16, false, Image.FORMAT_RGBA8))
	source.texture_region_size = Vector2i(16, 16)
	ts.add_source(source, 0)
	var specs: Array = [[false, 3, ""], [true, 3, ""], [false, 3, "tall_grass"], [false, 1, "water"]]
	for i: int in specs.size():
		source.create_tile(Vector2i(i, 0))
		var data: TileData = source.get_tile_data(Vector2i(i, 0), 0)
		data.set_custom_data("blocked", specs[i][0])
		data.set_custom_data("elevation", specs[i][1])
		data.set_custom_data("behavior", specs[i][2])
	return ts


func _make_map(data_tiles: TileSet) -> TesseraMap:
	var map: TesseraMap = TesseraMap.new()
	map.auto_tick = false
	var ground: TileMapLayer = TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = _ground_tiles()
	map.add_child(ground)
	for y: int in 4:
		for x: int in 6:
			ground.set_cell(Vector2i(x, y), 0, Vector2i(2, 0) if x == 5 else Vector2i(0, 0))
	ground.set_cell(Vector2i(0, 3), 0, Vector2i(3, 0))
	ground.set_cell(Vector2i(1, 3), 0, Vector2i(1, 0))
	var collision: TileMapLayer = TileMapLayer.new()
	collision.name = "Collision"
	collision.tile_set = data_tiles
	map.add_child(collision)
	var behavior: TileMapLayer = TileMapLayer.new()
	behavior.name = "Behavior"
	behavior.tile_set = data_tiles
	map.add_child(behavior)
	return map


func _test_grid() -> void:
	var tiles: TileSet = TDataTiles.build(16)
	var map: TesseraMap = _make_map(tiles)
	var collision: TileMapLayer = map.find_collision_layer()
	var behavior: TileMapLayer = map.find_behavior_layer()
	check(collision != null and behavior != null, "the map finds its Collision and Behavior layers")
	check_eq(map.find_data_layers(), [collision, behavior] as Array[TileMapLayer], "both are data layers, collision first")
	collision.set_cell(Vector2i(1, 0), TDataTiles.SOURCE_COLLISION, TDataTiles.collision_coords(true, 3))
	collision.set_cell(Vector2i(2, 0), TDataTiles.SOURCE_COLLISION, TDataTiles.collision_coords(false, 0))
	collision.set_cell(Vector2i(1, 3), TDataTiles.SOURCE_COLLISION, TDataTiles.collision_coords(false, 4))
	collision.set_cell(Vector2i(5, 1), TDataTiles.SOURCE_COLLISION, TDataTiles.collision_coords(false, 6))
	behavior.set_cell(Vector2i(3, 0), TDataTiles.SOURCE_BEHAVIOR, TDataTiles.behavior_coords(TBehavior.LEDGE_DOWN))
	behavior.set_cell(Vector2i(5, 2), TDataTiles.SOURCE_BEHAVIOR, TDataTiles.behavior_coords(TBehavior.NORMAL))
	behavior.set_cell(Vector2i(4, 2), TDataTiles.SOURCE_BEHAVIOR, TDataTiles.behavior_coords(MODULE_ID))
	behavior.set_cell(Vector2i(2, 0), TDataTiles.SOURCE_BEHAVIOR, TDataTiles.behavior_coords(TBehavior.WATER))
	var g: TMapGrid = map.build_grid()
	check_eq(g.rect, Rect2i(0, 0, 6, 4), "the grid covers the painted cells")
	check(g.is_blocked(Vector2i(1, 0)) and not g.is_blocked(Vector2i(0, 0)), "a blocked data tile blocks its cell")
	check_eq(g.elevation_at(Vector2i(2, 0)), 0, "an elevation 0 data tile makes a transition cell (0 is not unset here)")
	check(not g.is_blocked(Vector2i(1, 3)) and g.elevation_at(Vector2i(1, 3)) == 4, "a walkable data tile opens a blocked ground cell at its elevation")
	check_eq(g.behavior_at(Vector2i(3, 0)), TBehavior.LEDGE_DOWN, "a behavior tile sets the behavior")
	check(not g.is_blocked(Vector2i(3, 0)) and g.elevation_at(Vector2i(3, 0)) == 3, "without touching blocked or elevation")
	check_eq(g.behavior_at(Vector2i(5, 1)), TBehavior.TALL_GRASS, "a collision tile keeps the behavior of the ground")
	check_eq(g.elevation_at(Vector2i(5, 1)), 6, "while it sets the elevation")
	check_eq(g.behavior_at(Vector2i(5, 2)), TBehavior.NORMAL, "the normal tile clears a behavior painted on the ground")
	check_eq(g.behavior_at(Vector2i(4, 2)), MODULE_ID, "a module behavior is read by name")
	check(g.behavior_at(Vector2i(2, 0)) == TBehavior.WATER and g.elevation_at(Vector2i(2, 0)) == 0, "collision and behavior layers combine on one cell")
	check_eq(g.behavior_at(Vector2i(0, 3)), TBehavior.WATER, "cells without data tiles keep the tiles' own data")
	var extra: TileMapLayer = TileMapLayer.new()
	extra.name = "Extra"
	extra.tile_set = tiles
	extra.add_to_group(TesseraMap.DATA_GROUP)
	map.add_child(extra)
	extra.set_cell(Vector2i(3, 0), TDataTiles.SOURCE_BEHAVIOR, TDataTiles.behavior_coords(TBehavior.ICE))
	check(map.is_data_layer(extra), "a layer in the data group is a data layer too")
	check_eq(map.build_grid().behavior_at(Vector2i(3, 0)), TBehavior.ICE, "and applies after the named ones")
	map.free()


func _test_legacy_collision() -> void:
	var ts: TileSet = TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	for spec: Array in [["blocked", TYPE_BOOL], ["elevation", TYPE_INT]]:
		ts.add_custom_data_layer()
		ts.set_custom_data_layer_name(ts.get_custom_data_layers_count() - 1, spec[0])
		ts.set_custom_data_layer_type(ts.get_custom_data_layers_count() - 1, spec[1])
	var source: TileSetAtlasSource = TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(Image.create(32, 16, false, Image.FORMAT_RGBA8))
	source.texture_region_size = Vector2i(16, 16)
	ts.add_source(source, 0)
	source.create_tile(Vector2i(0, 0))
	source.get_tile_data(Vector2i(0, 0), 0).set_custom_data("elevation", 0)
	source.create_tile(Vector2i(1, 0))
	source.get_tile_data(Vector2i(1, 0), 0).set_custom_data("blocked", true)
	source.get_tile_data(Vector2i(1, 0), 0).set_custom_data("elevation", 3)
	var map: TesseraMap = _make_map(ts)
	var collision: TileMapLayer = map.find_collision_layer()
	collision.set_cell(Vector2i(5, 0), 0, Vector2i(0, 0))
	collision.set_cell(Vector2i(0, 0), 0, Vector2i(1, 0))
	var g: TMapGrid = map.build_grid()
	check(g.elevation_at(Vector2i(5, 0)) == 0 and g.behavior_at(Vector2i(5, 0)) == TBehavior.TALL_GRASS, "an old collision tile set still overrides elevation and keeps behaviors")
	check(g.is_blocked(Vector2i(0, 0)), "and blocks")
	map.free()


func _test_hidden_in_game() -> void:
	var map: TesseraMap = _make_map(TDataTiles.build(16))
	var player: TesseraPlayer = TesseraPlayer.new()
	player.position = Vector2(2 * 16 + 8, 2 * 16 + 16)
	map.add_child(player)
	check(map.find_collision_layer().visible and map.find_behavior_layer().visible, "data layers are visible while editing")
	root.add_child(map)
	await process_frame
	check(not map.find_collision_layer().visible and not map.find_behavior_layer().visible, "and hidden when the game runs")
	check(map.drawn_rect().size == Vector2i(6, 4), "they do not count as drawn for the camera")
	map.queue_free()
	await process_frame


func _test_template_tile_set() -> void:
	var path: String = ProjectSettings.globalize_path(TEMPLATE_TILES)
	var ts: TileSet = ResourceLoader.load(path, "TileSet", ResourceLoader.CACHE_MODE_IGNORE) as TileSet
	check(ts != null, "the template's collision_tiles.tres is a data tile set")
	if ts == null:
		return
	var collision: TileSetAtlasSource = ts.get_source(TDataTiles.SOURCE_COLLISION) as TileSetAtlasSource
	var same: bool = collision.get_tiles_count() == 32
	for row: int in 2:
		for e: int in 16:
			var data: TileData = collision.get_tile_data(Vector2i(e, row), 0)
			same = same and bool(data.get_custom_data("blocked")) == (row == 1) and int(data.get_custom_data("elevation")) == e
	check(same, "with the collision tiles where the old one had them (column = elevation, row 1 = blocked)")
	var behaviors: TileSetAtlasSource = ts.get_source(TDataTiles.SOURCE_BEHAVIOR) as TileSetAtlasSource
	var built_in: PackedInt32Array = PackedInt32Array()
	for id: int in TBehavior.ids():
		if id < TBehavior.CUSTOM_START:
			built_in.append(id)
	var all_there: bool = behaviors != null and behaviors.get_tiles_count() == built_in.size()
	for id: int in built_in:
		all_there = all_there and behaviors.has_tile(TDataTiles.behavior_coords(id))
	check(all_there and built_in.has(TBehavior.WATER_EDGE) and built_in.has(TBehavior.SHORE), "and a tile for every built-in behavior, water_edge and shore too (no module behaviors in the generic template)")
	check(collision.texture != null and collision.texture.get_size() == Vector2(256, 32), "its pictures are stored inside it")


func _test_existing_maps_unchanged() -> void:
	var data_tiles: TileSet = ResourceLoader.load(ProjectSettings.globalize_path(TEMPLATE_TILES), "TileSet", ResourceLoader.CACHE_MODE_IGNORE) as TileSet
	for file: String in ["littleroot_town.tscn", "petalburg_city.tscn", "route_102.tscn", "route_104.tscn"]:
		var map: TesseraMap = (load(EMERALD_DEMO.path_join(file)) as PackedScene).instantiate() as TesseraMap
		var before: TMapGrid = map.build_grid()
		map.find_collision_layer().tile_set = data_tiles
		var after: TMapGrid = map.build_grid()
		var same: bool = before.rect == after.rect
		for y: int in range(before.rect.position.y, before.rect.end.y):
			for x: int in range(before.rect.position.x, before.rect.end.x):
				var c: Vector2i = Vector2i(x, y)
				same = same and before.is_blocked(c) == after.is_blocked(c) and before.elevation_at(c) == after.elevation_at(c) and before.behavior_at(c) == after.behavior_at(c)
		check(same, "%s gives the same grid with the new data tile set on its Collision layer" % file.get_basename())
		map.free()
