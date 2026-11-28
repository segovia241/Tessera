extends TTest

var project: String = ""


func run() -> void:
	project = ProjectSettings.globalize_path("res://templates/pokebw2")
	_test_text()
	_test_cells()
	_test_map()


func _test_text() -> void:
	var text: TGodotText = TGodotText.open(project.path_join("maps/petalburg_city.tscn"))
	check(text != null and not text.sections.is_empty(), "text: the scene splits into sections")
	var root: TGodotText.Section = text.of_kind("node")[0]
	check_eq(root.attribute("name"), "PetalburgCity", "text: header attributes")
	check(root.property("script").begins_with("ExtResource("), "text: properties keep their raw value")
	check_eq(TGodotText.reference_id("ExtResource(\"4_yp5fb\")"), "4_yp5fb", "text: resource ids")
	check_eq(TGodotText.vector2i("Vector2i(16, 32)"), Vector2i(16, 32), "text: vectors")
	var image: TGodotText.Section = null
	for section: TGodotText.Section in text.of_kind("sub_resource"):
		if section.attribute("type") == "Image":
			image = section
	check(image != null and image.property("data").contains("\"width\": 32"), "text: a value over several lines is kept whole")


func _test_cells() -> void:
	var text: TGodotText = TGodotText.open(project.path_join("maps/petalburg_city.tscn"))
	for node: TGodotText.Section in text.of_kind("node"):
		if node.attribute("type") != "TileMapLayer":
			continue
		var value: String = node.property("tile_map_data")
		var cells: TTileCells = TTileCells.from_value(value)
		check(cells.cells.size() > 0, "cells: %s has tiles" % node.attribute("name"))
		check_eq(cells.to_value(), value, "cells: %s writes back byte for byte" % node.attribute("name"))
	var first: TTileCells = TTileCells.from_value(text.of_kind("node")[2].property("tile_map_data"))
	var tile: TTileCells.Tile = first.get_tile(Vector2i(0, 0))
	check(tile != null and tile.source == 0 and tile.atlas == Vector2i(4, 58), "cells: the first Ground tile")


func _test_map() -> void:
	var maps: PackedStringArray = TEditorMap.list(project)
	check(maps.has("res://maps/petalburg_city.tscn") and maps.has("res://maps/route_104.tscn") and not maps.has("res://maps/test_map.tscn"), "list: the project's maps, no test map in the template (%s)" % ", ".join(maps))
	check(TEditorMap.load_from(project, "res://maps/start_map.tres") == null, "list: a resource that is not a map is not one")
	var map: TEditorMap = TEditorMap.load_from(project, "res://maps/petalburg_city.tscn")
	check(map != null, "map: loads")
	if map == null:
		return
	var names: Array[String] = []
	for layer: TEditorMap.Layer in map.layers:
		names.append(layer.name)
	check_eq(names, ["Ground", "Cover", "Over", "Collision", "Behavior"] as Array[String], "map: its tile layers in order, plus the Behavior layer it lacks")
	check(map.layer("Behavior").section == null and map.layer("Behavior").cells.cells.is_empty(), "map: the missing data layer is empty and not in the file yet")
	var data_set: TEditorTileSet = map.layer("Collision").tile_set
	check(data_set != null and data_set.sources.has(0) and data_set.sources.has(1), "data: the data tile set (collision, behaviors)")
	check(data_set.sources[0].tiles.size() == 32 and data_set.sources[0].texture != null, "data: 16 elevations walkable and blocked")
	check(data_set.sources[1].tiles.has(TDataTiles.behavior_coords(TBehavior.id_of("tall_grass"))), "data: a tile per behavior, module ones included")
	check(map.layer("Collision").data and not map.layer("Ground").data, "map: the data layer is marked")
	check_eq(map.layer("Over").z_index, 1, "map: z index")
	var tile_set: TEditorTileSet = map.layer("Ground").tile_set
	check(tile_set != null and tile_set.sources.size() == 4, "tileset: four atlas sources")
	var source: TEditorTileSet.Source = tile_set.sources[0]
	check(source.texture != null and source.texture.get_width() > 0, "tileset: its image loaded from the project")
	check_eq(source.region(Vector2i(4, 58)), Rect2(64, 928, 16, 16), "tileset: where a tile is in its image")
	check(source.tiles.size() > 100, "tileset: its tiles")
	var rect: Rect2i = map.bounds()
	check(rect.size.x >= 30 and rect.size.y >= 20, "map: its size in cells (%s)" % str(rect))
	check_eq(map.tile_size(), Vector2i(16, 16), "map: tile size")
