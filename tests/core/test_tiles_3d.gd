extends TTest

var folder: String = ""


func run() -> void:
	folder = OS.get_environment("HOME").path_join(".cache/tessera_tests/tiles_3d")
	DirAccess.make_dir_recursive_absolute(folder)
	for png: String in ["grass.png", "path.png", "wall.png", "lip.png", "bank.png", "water.png", "tree.png"]:
		_png(png, 16, 8 if png == "lip.png" else 16)
	_png("path_border.png", 128, 96)
	var tileset: TTileset3D = _tileset()
	_test_tileset(tileset)
	var lib: MeshLibrary = TTileLibrary3D.build(tileset)
	_test_library(lib)
	_test_terrain(lib)
	_test_resolution()
	for file: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)


func _png(file: String, w: int, h: int) -> void:
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.3, 0.6, 0.3))
	img.save_png(folder.path_join(file))


func _tileset() -> TTileset3D:
	return TTileset3D.from_dictionary({"folder": folder, "wall": "wall.png", "lip": "lip.png", "low_wall": "bank.png",
		"ground": [
			{"key": "grass", "name": "Grass", "top": "grass.png", "group": "green", "steps": true},
			{"key": "path", "name": "Path", "top": "path.png", "border": "path_border.png"},
			{"key": "rock", "name": "Rock", "top": "wall.png", "solid": true},
			{"key": "pond", "name": "Pond [water pond]", "top": "water.png", "sunk": 8,
				"pond": {"shore": "grass.png", "radius": 8, "reflection": 0.5}},
		],
		"ramps": [{"key": "slope", "name": "Slope [ramp]", "top": "grass.png", "world": true}],
		"objects": [
			{"key": "tree", "name": "Tree", "form": "cross", "sprite": "tree.png"},
			{"key": "flower", "name": "Flower", "form": "plane", "sprite": "tree.png", "height": 8, "walkable": true},
		]})


func _test_tileset(tileset: TTileset3D) -> void:
	var path: String = folder.path_join("tileset.json")
	check_eq(tileset.save_json(path), OK, "a tileset is saved as JSON")
	var loaded: TTileset3D = TTileset3D.load_json(path)
	check(loaded != null and loaded.ground.size() == 4 and loaded.objects.size() == 2, "and loaded back with its tiles")
	check_eq(String(loaded.find("slope").get("name", "")), "Slope [ramp]", "tiles are found by key")
	check(loaded.find("nothing").is_empty(), "an unknown key finds nothing")
	check(tileset.texture("grass.png") != null, "textures load from a folder outside the project")
	check_eq(tileset.lip_of(tileset.find("grass")), "lip.png", "a tile without its own lip uses the tileset's")
	var relative: TTileset3D = TTileset3D.from_dictionary({"folder": "assets/tiles", "models": "res://models"})
	relative.root = "res://some/template"
	check_eq(relative.resolve(relative.folder), "res://some/template/assets/tiles", "a relative folder is read from the tileset's root")
	check_eq(relative.model_path("tree.glb"), "res://models/tree.glb", "an absolute one is kept")


func _test_library(lib: MeshLibrary) -> void:
	var items: Dictionary = lib.get_meta(TTileLibrary3D.ITEMS)
	var steps: Dictionary = lib.get_meta(TTileLibrary3D.STEPS)
	var autotile: Dictionary = lib.get_meta(TTileLibrary3D.AUTOTILE)
	check_eq(lib.get_item_list().size(), 4 + 46 + 46 + 1 + 1 + 2, "one item per tile piece")
	check_eq((steps["grass"] as PackedInt32Array).size(), 47, "a tile with steps has one piece per neighbor mask")
	check_eq((steps["grass"] as PackedInt32Array)[TAutotile47.PLAIN], int(items["grass"]), "and its plain piece is the tile itself")
	check_eq((autotile["path"] as PackedInt32Array).size(), 47, "a tile with a border has its 47 edge pieces")
	check(not steps.has("path") and not autotile.has("grass"), "each tile only has the pieces it asks for")
	check(lib.get_item_shapes(items["rock"]).size() == 2, "a solid tile blocks")
	check(lib.get_item_shapes(items["tree"]).size() == 2, "an object blocks")
	check(lib.get_item_shapes(items["flower"]).is_empty(), "a walkable object does not")
	check(lib.get_item_name((steps["grass"] as PackedInt32Array)[0]).begins_with("Grass step "), "a step piece is named after its tile and its low sides")
	check(TesseraMap3D.item_tags(lib.get_item_name(items["pond"])).has("pond"), "tags stay in the item name")
	var pond: Dictionary = lib.get_meta(TTileLibrary3D.POND)
	check(is_equal_approx(pond.radius, 8.0) and is_equal_approx(pond.reflection, 0.5) and pond.ground != null, "the pond settings go in the library")
	check(lib.get_item_mesh(items["pond"]).get_aabb().end.y < 0.6, "a sunk tile has its top below the cell")
	check(lib.get_item_mesh(items["grass"]).get_surface_count() == 3, "a ground piece is its top, its wall and its lip")
	check_eq(TTileLibrary3D.collision_library().get_item_list().size(), 2, "the collision library has its two items")


func _test_terrain(lib: MeshLibrary) -> void:
	var items: Dictionary = lib.get_meta(TTileLibrary3D.ITEMS)
	var steps: PackedInt32Array = lib.get_meta(TTileLibrary3D.STEPS)["grass"]
	var land: TTerrain3D = TTerrain3D.new(lib)
	land.fill(Rect2i(0, 0, 5, 5), "grass", 0)
	check_eq(land.item_for(Vector2i(2, 2)), int(items["grass"]), "flat ground is the plain piece")
	check(land.item_for(Vector2i(0, 0)) != int(items["grass"]), "the edge of the terrain counts as lower")
	land.fill(Rect2i(1, 1, 3, 2), "grass", 1)
	var south_low: int = steps[TAutotile47.piece(TAutotile47.FULL & ~(TAutotile47.S | TAutotile47.SE | TAutotile47.SW))]
	check_eq(land.item_for(Vector2i(2, 2)), south_low, "a raised cell steps down toward its lower neighbor")
	land.set_ramp(Vector2i(2, 3), "slope")
	check(land.item_for(Vector2i(2, 2)) != south_low, "a ramp counts as high for the cell it climbs to")
	check_eq(land.item_for(Vector2i(1, 3)), land.item_for(Vector2i(3, 3)), "and changes nothing for the cells beside it")
	land.paint(Vector2i(2, 4), "path")
	check_eq(land.level_of(Vector2i(2, 4)), 0, "painting keeps the level of the cell")
	check(land.item_for(Vector2i(2, 4)) != int(items["path"]), "a tile with a border gets an edge piece next to other ground")
	land.set_object(Vector2i(0, 4), "tree")
	land.block(Vector2i(4, 4))
	land.allow(Vector2i(0, 4))
	var gm: GridMap = GridMap.new()
	gm.mesh_library = lib
	var col: GridMap = GridMap.new()
	land.apply(gm, col)
	check_eq(gm.get_cell_item(Vector3i(2, 0, 2)), int(items[TTileLibrary3D.WALL_KEY]), "under a raised cell goes a cliff wall")
	check_eq(gm.get_cell_item(Vector3i(2, 1, 2)), land.item_for(Vector2i(2, 2)), "its ground goes on its level")
	check_eq(gm.get_cell_item(Vector3i(2, 1, 3)), int(items["slope"]), "a ramp goes above its ground")
	check_eq(gm.get_cell_item(Vector3i(0, 1, 4)), int(items["tree"]), "and so does an object")
	check_eq(col.get_cell_item(Vector3i(4, 1, 4)), TTerrain3D.BLOCKED, "a blocked cell goes in the collision map")
	check_eq(col.get_cell_item(Vector3i(0, 1, 4)), TTerrain3D.FREE, "and so does a cleared one")
	land.erase(Vector2i(2, 4))
	check(not land.has(Vector2i(2, 4)), "a cell can be erased")
	gm.free()
	col.free()


func _test_resolution() -> void:
	var map: TesseraMap3D = TesseraMap3D.new()
	var exact: float = map.sprite_texel / 16.0 * 720.0 / (2.0 * (map.camera_distance + 0.25 * sin(deg_to_rad(map.camera_pitch))) * tan(deg_to_rad(20.0)))
	check(exact > 3.0 and exact < 4.0, "at 720 lines a BW2 character is between 3 and 4 screen pixels per pixel")
	check(map._snapped_fov(720.0) < map.camera_fov, "so the field of view narrows to make it 4")
	map.sprite_scale = 3
	check(map._snapped_fov(720.0) > map.camera_fov, "a fixed scale of 3 widens it instead")
	map.sprite_pixel_perfect = false
	check_eq(map._snapped_fov(720.0), map.camera_fov, "without pixel perfect the field of view is the camera's")
	map.free()
