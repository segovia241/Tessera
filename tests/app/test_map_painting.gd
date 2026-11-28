extends TTest

var project: String = ""


func run() -> void:
	project = OS.get_environment("HOME").path_join(".cache/tessera_tests/map_painting")
	TProjectService.delete_dir(project)
	for folder: String in ["maps", "tilesets"]:
		DirAccess.make_dir_recursive_absolute(project.path_join(folder))
		var source: String = ProjectSettings.globalize_path("res://templates/pokebw2").path_join(folder)
		for file: String in DirAccess.get_files_at(source):
			if not file.ends_with(".import"):
				DirAccess.copy_absolute(source.path_join(file), project.path_join(folder).path_join(file))
	_test_stamps()
	_test_paint_and_history()
	_test_fill()
	_test_save()
	_test_data_layers()
	_test_godot_loads()
	TProjectService.delete_dir(project)


func _map() -> TEditorMap:
	TEditorTileSet.forget()
	return TEditorMap.load_from(project, "res://maps/petalburg_city.tscn")


func _test_stamps() -> void:
	var block: TTileStamp = TTileStamp.from_atlas(1, Vector2i(3, 5), Vector2i(1, 4))
	check(block.size == Vector2i(3, 2) and block.tiles[Vector2i(0, 0)].atlas == Vector2i(1, 4) and block.tiles[Vector2i(2, 1)].atlas == Vector2i(3, 5), "stamp: an atlas block from any corners")
	check_eq(block.tile_for(Vector2i(13, 10), Vector2i(10, 10)).atlas, Vector2i(1, 4), "stamp: laid in a pattern")
	check(TTileStamp.single(null).is_erase(), "stamp: an empty one erases")


func _test_paint_and_history() -> void:
	var map: TEditorMap = _map()
	var ground: TEditorMap.Layer = map.layer("Ground")
	var before: TTileCells.Tile = ground.cells.get_tile(Vector2i(5, 5))
	var stamp: TTileStamp = TTileStamp.from_atlas(0, Vector2i(0, 0), Vector2i(1, 1))
	map.history.begin(ground)
	map.paint(ground, Vector2i(5, 5), stamp)
	map.paint(ground, Vector2i(6, 5), stamp)
	check(map.history.finish(), "paint: a stroke is one action")
	check(ground.cells.get_tile(Vector2i(5, 5)).atlas == Vector2i(0, 0) and ground.cells.get_tile(Vector2i(7, 6)).atlas == Vector2i(1, 1), "paint: the block lands")
	check(map.history.is_dirty(), "paint: the map has unsaved changes")
	map.history.begin(ground)
	map.paint(ground, Vector2i(5, 5), TTileStamp.single(null))
	map.history.finish()
	check(ground.cells.get_tile(Vector2i(5, 5)) == null, "paint: an empty stamp erases")
	map.history.undo()
	check(ground.cells.get_tile(Vector2i(5, 5)).atlas == Vector2i(0, 0), "undo: the erase")
	map.history.undo()
	check(ground.cells.get_tile(Vector2i(5, 5)).equals(before) and not map.history.is_dirty(), "undo: back to the start, nothing to save")
	map.history.redo()
	check(ground.cells.get_tile(Vector2i(7, 6)).atlas == Vector2i(1, 1), "redo")
	map.history.begin(ground)
	map.paint(ground, Vector2i(7, 6), TTileStamp.single(stamp.tiles[Vector2i(1, 1)]))
	check(not map.history.finish(), "paint: painting what is already there is no action")


func _test_fill() -> void:
	var map: TEditorMap = _map()
	var ground: TEditorMap.Layer = map.layer("Ground")
	var target: TTileCells.Tile = ground.cells.get_tile(Vector2i(10, 10))
	var same: int = 0
	var area: Rect2i = map.bounds()
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			if TEditorMap._same(ground.cells.get_tile(Vector2i(x, y)), target):
				same += 1
	var paint: TTileStamp = TTileStamp.single(TTileCells.Tile.make(3, Vector2i(7, 7)))
	map.history.begin(ground)
	var filled: int = map.fill(ground, Vector2i(10, 10), paint)
	map.history.finish()
	check(filled > 0 and filled <= same, "fill: the connected area (%d of %d alike)" % [filled, same])
	map.history.undo()
	map.history.begin(ground)
	var all: int = map.fill(ground, Vector2i(10, 10), paint, true)
	map.history.finish()
	check_eq(all, same, "fill with Ctrl: every matching cell")
	map.history.begin(ground)
	check_eq(map.fill(ground, Vector2i(-5, -5), paint), 0, "fill: outside the map does nothing")
	map.history.finish()


func _test_save() -> void:
	var file: String = project.path_join("maps/petalburg_city.tscn")
	var original: PackedStringArray = FileAccess.get_file_as_string(file).split("\n")
	var map: TEditorMap = _map()
	var cover: TEditorMap.Layer = map.layer("Cover")
	map.history.begin(cover)
	map.paint(cover, Vector2i(2, 2), TTileStamp.single(TTileCells.Tile.make(2, Vector2i(1, 1))))
	map.history.finish()
	check_eq(map.save(), OK, "save")
	check(not map.history.is_dirty(), "save: nothing left to save")
	var saved: PackedStringArray = FileAccess.get_file_as_string(file).split("\n")
	var changed: Array[int] = []
	for i: int in mini(original.size(), saved.size()):
		if original[i] != saved[i]:
			changed.append(i)
	check(saved.size() == original.size() and changed.size() == 1 and saved[changed[0]].begins_with("tile_map_data = "), "save: only the Cover layer's line changed")
	var reloaded: TEditorMap = _map()
	var tile: TTileCells.Tile = reloaded.layer("Cover").cells.get_tile(Vector2i(2, 2))
	check(tile != null and tile.source == 2 and tile.atlas == Vector2i(1, 1), "save: the map reloads with the change")
	check_eq(reloaded.layer("Ground").cells.cells.size(), map.layer("Ground").cells.cells.size(), "save: the other layers are as they were")


func _test_data_layers() -> void:
	var file: String = project.path_join("maps/petalburg_city.tscn")
	var map: TEditorMap = _map()
	var collision: TEditorMap.Layer = map.layer("Collision")
	var behavior: TEditorMap.Layer = map.layer("Behavior")
	map.history.begin(collision)
	map.paint(collision, Vector2i(3, 3), TTileStamp.single(TTileCells.Tile.make(TDataTiles.SOURCE_COLLISION, TDataTiles.collision_coords(true, 3))))
	map.history.finish()
	var grass: Vector2i = TDataTiles.behavior_coords(TBehavior.id_of("tall_grass"))
	map.history.begin(behavior)
	map.paint(behavior, Vector2i(4, 4), TTileStamp.from_atlas(TDataTiles.SOURCE_BEHAVIOR, grass, grass))
	map.history.finish()
	check_eq(map.save(), OK, "data: save")
	var text: String = FileAccess.get_file_as_string(file)
	check(text.count("[node name=\"Behavior\" type=\"TileMapLayer\"") == 1, "data: the Behavior layer node is added to the file")
	var reloaded: TEditorMap = _map()
	var blocked: TTileCells.Tile = reloaded.layer("Collision").cells.get_tile(Vector2i(3, 3))
	check(blocked != null and blocked.atlas == TDataTiles.collision_coords(true, 3), "data: a blocked cell at height 3")
	var behaviour: TTileCells.Tile = reloaded.layer("Behavior").cells.get_tile(Vector2i(4, 4))
	check(behaviour != null and behaviour.source == TDataTiles.SOURCE_BEHAVIOR and behaviour.atlas == grass, "data: tall grass on the new Behavior layer")
	check(reloaded.layer("Behavior").section != null and reloaded.layer("Behavior").tile_set_value == reloaded.layer("Collision").tile_set_value, "data: it uses the map's data tile set")
	check(TGodotText.open(file).of_kind("node").size() > 5, "data: the scene still reads whole")
	reloaded.history.begin(reloaded.layer("Behavior"))
	reloaded.paint(reloaded.layer("Behavior"), Vector2i(5, 4), TTileStamp.from_atlas(TDataTiles.SOURCE_BEHAVIOR, grass, grass))
	reloaded.history.finish()
	reloaded.save()
	check(FileAccess.get_file_as_string(file).count("[node name=\"Behavior\"") == 1, "data: a second save does not add it again")


## A map saved by the editor loads in Godot with the painted tiles, a new Behavior layer included.
func _test_godot_loads() -> void:
	var root: String = ProjectSettings.globalize_path("res://")
	var copy: String = "res://tests/fixtures/pokebw2_maps/maps/zz_editor_check.tscn"
	DirAccess.copy_absolute(root.path_join("tests/fixtures/pokebw2_maps/maps/petalburg_city.tscn"), ProjectSettings.globalize_path(copy))
	TEditorTileSet.forget()
	var map: TEditorMap = TEditorMap.load_from(root, copy)
	check(map != null and map.layer("Behavior") != null and map.layer("Behavior").section == null, "godot: the demo map lacks a Behavior layer")
	var grass: Vector2i = TDataTiles.behavior_coords(TBehavior.id_of("tall_grass"))
	map.history.begin(map.layer("Behavior"))
	map.paint(map.layer("Behavior"), Vector2i(6, 7), TTileStamp.from_atlas(TDataTiles.SOURCE_BEHAVIOR, grass, grass))
	map.history.finish()
	map.history.begin(map.layer("Ground"))
	map.paint(map.layer("Ground"), Vector2i(2, 3), TTileStamp.single(TTileCells.Tile.make(0, Vector2i(1, 0))))
	map.history.finish()
	map.save()
	var scene: PackedScene = ResourceLoader.load(copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	check(scene != null, "godot: the saved scene loads")
	if scene != null:
		var node: Node = scene.instantiate()
		var behavior_layer: TileMapLayer = node.get_node_or_null("Behavior") as TileMapLayer
		var ground_layer: TileMapLayer = node.get_node_or_null("Ground") as TileMapLayer
		check(behavior_layer != null and behavior_layer.get_cell_atlas_coords(Vector2i(6, 7)) == grass and behavior_layer.get_cell_source_id(Vector2i(6, 7)) == TDataTiles.SOURCE_BEHAVIOR, "godot: the new Behavior layer has the grass")
		check(ground_layer != null and ground_layer.get_cell_atlas_coords(Vector2i(2, 3)) == Vector2i(1, 0), "godot: the painted Ground tile")
		node.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(copy))
