extends TTest

const DEMO: String = "res://app/modules/pokebw2/demo"
const RULES: String = "res://templates/pokebw2/tilesets/emerald_to_bw2.json"


func run() -> void:
	var source: TesseraMap = (load(DEMO.path_join("maps/villa_raiz_2d.tscn")) as PackedScene).instantiate() as TesseraMap
	check(source != null, "Littleroot Town in 2D loads")
	var tileset: TileSet = (source.get_node("Ground") as TileMapLayer).tile_set
	check_eq(tileset.tile_size, Vector2i(16, 16), "its tiles are 16 by 16")
	var grid: TMapGrid = source.build_grid()
	check_eq(grid.rect.size, Vector2i(32, 32), "the Emerald layout with its forest border")
	check(grid.is_blocked(Vector2i(0, 0)) and not grid.is_blocked(Vector2i(16, 0)), "the border blocks, the north road does not")
	var converter: TMapConverter3D = TMapConverter3D.new(load(DEMO.path_join("tilesets/bw2_tiles3d.res")) as MeshLibrary, TTileRules3D.load_json(RULES))
	var map: TesseraMap3D = converter.convert(source)
	check(converter.mismatches.is_empty(), "converted to 3D, every cell keeps its collision, elevation and behavior")
	var shipped: TesseraMap3D = (load(DEMO.path_join("maps/villa_raiz_from_2d.tscn")) as PackedScene).instantiate() as TesseraMap3D
	var seen: TMapGrid = shipped.build_grid()
	var same: bool = true
	for y: int in range(grid.rect.position.y, grid.rect.end.y):
		for x: int in range(grid.rect.position.x, grid.rect.end.x):
			var c: Vector2i = Vector2i(x, y)
			same = same and seen.is_blocked(c) == grid.is_blocked(c) and seen.elevation_at(c) == grid.elevation_at(c) \
				and seen.behavior_at(c) == grid.behavior_at(c)
	check(same, "the shipped 3D Littleroot matches its 2D map")
	var actors_2d: int = source.find_children("*", "TesseraActor", true, false).size()
	check_eq(shipped.find_children("*", "TesseraActor3D", true, false).size(), actors_2d, "with every character and sign")
	var warps_2d: int = source.find_children("*", "TesseraWarp", true, false).size()
	check_eq(shipped.find_children("*", "TesseraWarp3D", true, false).size(), warps_2d, "and every door and exit")
	var items: Dictionary = (shipped.find_grid_map().mesh_library).get_meta(TTileLibrary3D.ITEMS)
	var used: Dictionary = {}
	for cell: Vector3i in shipped.find_grid_map().get_used_cells():
		used[shipped.find_grid_map().get_cell_item(cell)] = true
	for key: String in ["blue_house", "brick_house", "blue_door", "wood_door", "hiun_tree", "flowers", "wood_sign"]:
		check(used.has(int(items[key])), "the 2D tiles became BW2 3D pieces: %s" % key)
	var north: TesseraWarp3D = shipped.find_child("North", true, false) as TesseraWarp3D
	check(north != null and ResourceLoader.exists(north.target_map) and north.target_warp == &"South", "the north exit still leads to Ruta 101")
	var route: TesseraMap3D = (load(DEMO.path_join("maps/ruta_101.tscn")) as PackedScene).instantiate() as TesseraMap3D
	var south: TesseraWarp3D = route.find_child("South", true, false) as TesseraWarp3D
	check(south != null and south.back, "and Ruta 101 leads back to whichever Littleroot the player came from")
	route.free()
	shipped.free()
	map.free()
	source.free()
