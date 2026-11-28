extends TTest

const CHECK_MAP: String = "res://tests/fixtures/pokebw2_maps/maps/zz_resize_check.tscn"


func run() -> void:
	var project: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/map_resize")
	TProjectService.delete_dir(project)
	for folder: String in ["maps", "tilesets", "assets/emerald/tilesets/general_petalburg", "assets/emerald/tilesets/general_rustboro"]:
		var source: String = ProjectSettings.globalize_path("res://templates/pokebw2").path_join(folder)
		DirAccess.make_dir_recursive_absolute(project.path_join(folder))
		for file: String in DirAccess.get_files_at(source):
			if not file.ends_with(".import"):
				DirAccess.copy_absolute(source.path_join(file), project.path_join(folder).path_join(file))
	TTestMapFixture.install(project)
	TEditorTileSet.forget()
	var map: TEditorMap = TEditorMap.load_from(project, "res://maps/littleroot_town.tscn")
	var size: Vector2i = map.bounds().size
	var fill: TTileCells.Tile = TTileCells.Tile.make(0, Vector2i(1, 0))
	map.resize(size + Vector2i(4, -3), fill)
	check_eq(map.bounds().size, size + Vector2i(4, -3), "resize: wider and shorter")
	var ground: TEditorMap.Layer = map.layer("Ground")
	check(ground.cells.get_tile(Vector2i(size.x + 2, 0)).equals(fill), "resize: new cells get the fill")
	map.history.undo()
	check_eq(map.bounds().size, size, "resize: one undo step restores every layer")
	map.history.redo()
	check_eq(map.save(), OK, "resize: saved")
	var text: String = FileAccess.get_file_as_string(project.path_join("maps/littleroot_town.tscn"))
	var expected: Vector2i = (size + Vector2i(4, -3)) * 16 + Vector2i(384, 384)
	check(text.contains("region_rect = Rect2(0, 0, %d, %d)" % [expected.x, expected.y]), "resize: the border follows the map")
	var template: TEditorMap = TEditorMap.load_from(project, "res://maps/test_map.tscn")
	var made: TEditorMap = TEditorMap.create(template, "res://maps/route_105.tscn", Vector2i(30, 20), fill)
	check(made != null and made.bounds().size == Vector2i(30, 20), "new: the size asked")
	if made == null:
		return
	check(made.name == "Route105" and made.events.size() == 1 and made.events[0].kind == TMapEvent.Kind.PLAYER and made.events[0].cell == Vector2i(15, 10), "new: named after the file, only the player's start, in the middle")
	check(made.layer("Cover").cells.cells.is_empty() and made.layer("Collision").cells.cells.is_empty(), "new: other layers empty")
	var made_text: String = FileAccess.get_file_as_string(project.path_join("maps/route_105.tscn"))
	check(not made_text.contains("encounter_table") and not made_text.contains("[node name=\"Scripts\""), "new: no map scripts, no wild table")
	check(not made_text.contains("[node name=\"SignWelcome\"") and not made_text.contains("TESTMAP_PLACE"), "new: no events or properties of the template")
	check(TEditorMap.create(template, "res://maps/route_105.tscn", Vector2i(5, 5), fill) == null, "new: never over an existing map")
	var godot_text: String = made_text.replace("\"res://tilesets/", "\"res://tests/fixtures/pokebw2_maps/tilesets/").replace("\"res://maps/", "\"res://tests/fixtures/pokebw2_maps/maps/").replace("\"res://assets/", "\"res://templates/pokebw2/assets/")
	var out: FileAccess = FileAccess.open(ProjectSettings.globalize_path(CHECK_MAP), FileAccess.WRITE)
	out.store_string(godot_text)
	out.close()
	var scene: PackedScene = ResourceLoader.load(CHECK_MAP, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var node: TesseraMap = scene.instantiate() as TesseraMap if scene != null else null
	check(node != null and node.name == "Route105" and node.get_node_or_null("Player") != null and (node.get_node("Ground") as TileMapLayer).get_used_rect().size == Vector2i(30, 20), "godot: the new map loads")
	if node != null:
		node.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CHECK_MAP))
	TProjectService.delete_dir(project)
