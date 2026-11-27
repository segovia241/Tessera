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
