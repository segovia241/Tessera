extends TTest
## A map's border (`TMapBorder`) in the map file: read (Route 101's 2 by 2 block, 12 tiles of reach),
## one cell painted with a tile, the reach changed, a whole block from the palette, removed, made
## again on a map with none; and the Tiles tab's border card (`TEditorScreen`).

var project: String = ""


func run() -> void:
	project = OS.get_environment("HOME").path_join(".cache/tessera_tests/map_border")
	TProjectService.delete_dir(project)
	for folder: String in ["maps", "tilesets", "assets/emerald/tilesets/general_petalburg", "assets/emerald/tilesets/general_rustboro"]:
		var source: String = ProjectSettings.globalize_path("res://templates/pokebw2").path_join(folder)
		DirAccess.make_dir_recursive_absolute(project.path_join(folder))
		for file: String in DirAccess.get_files_at(source):
			if not file.ends_with(".import"):
				DirAccess.copy_absolute(source.path_join(file), project.path_join(folder).path_join(file))
	TEditorTileSet.forget()
	var path: String = "res://maps/route_101.tscn"
	var map: TEditorMap = TEditorMap.load_from(project, path)
	var before: Image = TMapBorder.image_of(map)
	check(before != null and before.get_size() == Vector2i(32, 32), "Route 101's border: a 2 by 2 block of 16 px tiles")
	check_eq(TMapBorder.margin_of(map), 12, "reaching 12 tiles past the map")
	var layer: TEditorMap.Layer = null
	for found: TEditorMap.Layer in map.layers:
		if not found.data and found.tile_set != null and layer == null:
			layer = found
	var source: int = layer.tile_set.sources.keys()[0]
	var tile: TTileCells.Tile = TTileCells.Tile.make(source, Vector2i(2, 0))
	var piece: Image = TMapBorder.tile_image(layer.tile_set, tile)
	check(piece != null and piece.get_size() == Vector2i(16, 16), "a tile's picture from the map's tile set")
	check_eq(TMapBorder.paint_cell(map, layer.tile_set, tile, Vector2i(1, 0)), OK, "a cell painted")
	var text: String = FileAccess.get_file_as_string(TGodotText.project_file(project, path))
	check_eq(text.count("[sub_resource type=\"Image\""), 1, "the old picture went, one picture in the file")
	var again: TEditorMap = TEditorMap.load_from(project, path)
	var after: Image = TMapBorder.image_of(again)
	check(after.get_region(Rect2i(16, 0, 16, 16)).get_data() == piece.get_data(), "the painted cell has the tile, read back from the file")
	check(after.get_region(Rect2i(0, 0, 16, 16)).get_data() == before.get_region(Rect2i(0, 0, 16, 16)).get_data(), "the other cells stay")
	check_eq(TMapBorder.set_margin(again, 4), OK, "the reach changed")
	var node: TGodotText.Section = TMapBorder.node_of(again)
	var width: int = again.bounds().end.x * 16 + 4 * 16 * 2
	check(node.property("position") == "Vector2(-64, -64)" and node.property("region_rect").begins_with("Rect2(0, 0, %d," % width), "the sprite placed and sized for it")
	var block: Dictionary[Vector2i, TTileCells.Tile] = {}
	for y: int in 3:
		for x: int in 3:
			block[Vector2i(x, y)] = TTileCells.Tile.make(source, Vector2i(x, 0))
	check_eq(TMapBorder.set_image(again, TMapBorder.compose(layer.tile_set, block, Vector2i(3, 3), Vector2i(16, 16)), 4), OK, "a 3 by 3 block as border")
	check_eq(TMapBorder.image_of(TEditorMap.load_from(project, path)).get_size(), Vector2i(48, 48), "read back 48 by 48")
	check_eq(TMapBorder.remove(again), OK, "the border removed")
	var bare: TEditorMap = TEditorMap.load_from(project, path)
	check(not TMapBorder.has_border(bare) and not FileAccess.get_file_as_string(TGodotText.project_file(project, path)).contains("[node name=\"Border\""), "no node, no picture")
	check_eq(TMapBorder.paint_cell(bare, layer.tile_set, tile, Vector2i(0, 0)), OK, "a map with none gets one from a cell")
	var made: TEditorMap = TEditorMap.load_from(project, path)
	check(TMapBorder.has_border(made) and TMapBorder.image_of(made).get_size() == Vector2i(32, 32) and TMapBorder.margin_of(made) == 12, "a new 2 by 2 border of that tile, 12 tiles of reach")
	var border_text: String = FileAccess.get_file_as_string(TGodotText.project_file(project, path))
	check(border_text.contains("texture_repeat = 2") and border_text.contains("z_index = -1"), "drawn repeated, behind the map")
	await _editor_card()
	TProjectService.delete_dir(project)


func _editor_card() -> void:
	var base: String = project.path_join("app")
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	root.add_child(viewport)
	var app: TesseraApp = (load("res://app/main.tscn") as PackedScene).instantiate() as TesseraApp
	app.registry_path = base.path_join("projects.json")
	app.settings_path = base.path_join("settings.cfg")
	app.locale_path = base.path_join("locale.cfg")
	app.projects_dir = base.path_join("projects")
	app.exports_dir = base.path_join("exports")
	app.manage_window = false
	viewport.add_child(app)
	await process_frame
	DirAccess.make_dir_recursive_absolute(project.path_join("addons/tessera_pokebw2"))
	var editor: TEditorScreen = TEditorScreen.new(app, {"name": "Border", "path": project})
	app.push_screen(editor)
	await _frames(4)
	editor.open_map("res://maps/route_102.tscn")
	editor.show_tab_id(&"tiles")
	await _frames(3)
	check(editor.find_child("BorderCard", true, false) != null and editor.find_child("BorderCell_1_1", true, false) != null, "the Tiles tab shows the border's four cells")
	var layer: TEditorMap.Layer = editor.map_view.active_layer
	var source: int = layer.tile_set.sources.keys()[0]
	editor.map_view.stamp = TTileStamp.from_atlas(source, Vector2i(0, 0), Vector2i(1, 1))
	check_eq(editor.use_selection_as_border(), OK, "Use the selection as border")
	check_eq(TMapBorder.image_of(TEditorMap.load_from(project, "res://maps/route_102.tscn")).get_size(), Vector2i(32, 32), "the 2 by 2 selection written")
	editor.map_view.stamp = TTileStamp.from_atlas(source, Vector2i(3, 0), Vector2i(3, 0))
	check_eq(editor.paint_border_cell(Vector2i(0, 1)), OK, "a cell takes the pencil's tile")
	var written: Image = TMapBorder.image_of(TEditorMap.load_from(project, "res://maps/route_102.tscn"))
	check(written.get_region(Rect2i(0, 16, 16, 16)).get_data() == TMapBorder.tile_image(layer.tile_set, TTileCells.Tile.make(source, Vector2i(3, 0))).get_data(), "written to the map file")
	viewport.queue_free()
	await _frames(2)


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame
