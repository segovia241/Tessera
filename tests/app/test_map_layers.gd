extends TTest
## The map editor's tile layers (`TEditorMap`): adding, renaming, moving, changing the tile set and
## the place over the characters, removing; each written to the file at once, and the saved scene
## loads in Godot with its layers in that order.

const CHECK_MAP: String = "res://tests/fixtures/pokebw2_maps/maps/zz_layers_check.tscn"
const MAP: String = "res://maps/littleroot_town.tscn"


func run() -> void:
	var project: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/map_layers")
	TProjectService.delete_dir(project)
	for folder: String in ["maps", "tilesets", "assets/emerald/tilesets/general_petalburg", "assets/emerald/tilesets/general_rustboro"]:
		var source: String = ProjectSettings.globalize_path("res://templates/pokebw2").path_join(folder)
		DirAccess.make_dir_recursive_absolute(project.path_join(folder))
		for file: String in DirAccess.get_files_at(source):
			if not file.ends_with(".import"):
				DirAccess.copy_absolute(source.path_join(file), project.path_join(folder).path_join(file))
	TTestMapFixture.install(project)
	TEditorTileSet.forget()
	var sets: PackedStringArray = TEditorMap.tile_sets(project)
	check(sets.has("res://tilesets/emerald_general_petalburg.tres") and sets.has("res://tilesets/emerald_general_rustboro.tres"), "the project's tile sets are listed")
	var map: TEditorMap = TEditorMap.load_from(project, MAP)
	var names: PackedStringArray = _names(map)
	check_eq(names, PackedStringArray(["Ground", "Cover", "Over"]), "the tile layers in drawing order, data layers apart")
	check(not map.can_name_layer("Ground") and not map.can_name_layer("Player") and not map.can_name_layer("a/b") and map.can_name_layer("Roofs"), "a layer's name is a free node name")
	var rustboro: String = "res://tilesets/emerald_general_rustboro.tres"
	check_eq(map.add_layer("Roofs", rustboro, true, map.layer("Cover")), OK, "add: written")
	map = TEditorMap.load_from(project, MAP)
	var roofs: TEditorMap.Layer = map.layer("Roofs")
	check_eq(_names(map), PackedStringArray(["Ground", "Cover", "Roofs", "Over"]), "add: just over the chosen layer")
	check(roofs != null and roofs.z_index == 1 and roofs.tile_set_path == rustboro and roofs.tile_set != null and roofs.cells.cells.is_empty(), "add: empty, over the characters, its tile set")
	check_eq(map.add_layer("Roofs", rustboro, false, null), ERR_ALREADY_EXISTS, "add: never a name in use")
	check_eq(map.add_layer("Shadows", rustboro, false, null), OK, "add: under every layer")
	map = TEditorMap.load_from(project, MAP)
	check_eq(_names(map), PackedStringArray(["Shadows", "Ground", "Cover", "Roofs", "Over"]), "add: first in the drawing order")
	check_eq(map.move_layer(map.layer("Shadows"), 2), OK, "move: written")
	map = TEditorMap.load_from(project, MAP)
	check_eq(_names(map), PackedStringArray(["Ground", "Cover", "Shadows", "Roofs", "Over"]), "move: two places up")
	check_eq(map.move_layer(map.layer("Over"), -4), OK, "move: down to the bottom")
	map = TEditorMap.load_from(project, MAP)
	check_eq(_names(map), PackedStringArray(["Over", "Ground", "Cover", "Shadows", "Roofs"]), "move: the last layer first")
	var over_cells: int = map.layer("Over").cells.cells.size()
	check(over_cells > 0, "move: the cells go with the layer")
	check_eq(map.rename_layer(map.layer("Shadows"), "Decals"), OK, "rename: written")
	map = TEditorMap.load_from(project, MAP)
	check(map.layer("Decals") != null and map.layer("Shadows") == null, "rename: the new name")
	check_eq(map.rename_layer(map.layer("Decals"), "Ground"), ERR_ALREADY_EXISTS, "rename: never to a name in use")
	check_eq(map.set_layer_above(map.layer("Roofs"), false), OK, "under the characters: written")
	map = TEditorMap.load_from(project, MAP)
	check_eq(map.layer("Roofs").z_index, 0, "under the characters: no z index")
	check_eq(map.set_layer_above(map.layer("Decals"), true), OK, "over the characters: written")
	check_eq(map.set_layer_tile_set(map.layer("Decals"), "res://tilesets/emerald_general_petalburg.tres"), OK, "tile set: written")
	map = TEditorMap.load_from(project, MAP)
	check(map.layer("Decals").z_index == 1 and map.layer("Decals").tile_set_path == "res://tilesets/emerald_general_petalburg.tres", "tile set and over the characters: read back")
	check_eq(map.remove_layer(map.layer("Roofs")), OK, "remove: written")
	check_eq(map.remove_layer(map.layer("Collision")), ERR_INVALID_PARAMETER, "remove: never a data layer")
	map = TEditorMap.load_from(project, MAP)
	check_eq(_names(map), PackedStringArray(["Over", "Ground", "Cover", "Decals"]), "remove: gone")
	check(map.layer("Collision") != null and map.layer("Over").cells.cells.size() == over_cells, "remove: the others as they were")
	var godot_text: String = FileAccess.get_file_as_string(project.path_join("maps/littleroot_town.tscn"))
	godot_text = godot_text.replace("\"res://tilesets/", "\"res://tests/fixtures/pokebw2_maps/tilesets/").replace("\"res://maps/", "\"res://tests/fixtures/pokebw2_maps/maps/").replace("\"res://assets/", "\"res://templates/pokebw2/assets/")
	var out: FileAccess = FileAccess.open(ProjectSettings.globalize_path(CHECK_MAP), FileAccess.WRITE)
	out.store_string(godot_text)
	out.close()
	var scene: PackedScene = ResourceLoader.load(CHECK_MAP, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var node: Node = scene.instantiate() if scene != null else null
	var order: PackedStringArray = PackedStringArray()
	if node != null:
		for child: Node in node.get_children():
			if child is TileMapLayer and not (String(child.name) in TEditorMap.DATA_LAYER_NAMES):
				order.append(String(child.name))
	check_eq(order, PackedStringArray(["Over", "Ground", "Cover", "Decals"]), "godot: the scene loads with its layers in that order")
	var decals: TileMapLayer = node.get_node_or_null("Decals") as TileMapLayer if node != null else null
	check(decals != null and decals.z_index == 1 and decals.tile_set != null, "godot: the new layer has its tile set and z index")
	if node != null:
		node.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CHECK_MAP))
	map = TEditorMap.load_from(project, MAP)
	var ground_cells: int = map.layer("Ground").cells.cells.size()
	check_eq(map.duplicate_layer(map.layer("Ground"), "GroundCopy"), OK, "duplicate: written")
	map = TEditorMap.load_from(project, MAP)
	var names_now: PackedStringArray = _names(map)
	check(names_now.find("GroundCopy") == names_now.find("Ground") + 1 and map.layer("GroundCopy").cells.cells.size() == ground_cells, "duplicate: just over it, with its cells")
	check_eq(map.set_layer_opacity(map.layer("Cover"), 0.5), OK, "opacity: written")
	map = TEditorMap.load_from(project, MAP)
	check(is_equal_approx(map.layer("Cover").opacity, 0.5) and is_equal_approx(map.layer("Ground").opacity, 1.0), "opacity: read back")
	check_eq(map.set_layer_opacity(map.layer("Cover"), 1.0), OK, "opacity: back to whole")
	check(not FileAccess.get_file_as_string(project.path_join("maps/littleroot_town.tscn")).contains("modulate = "), "opacity: whole writes no line")
	TProjectService.delete_dir(project)


func _names(map: TEditorMap) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for layer: TEditorMap.Layer in map.tile_layers():
		out.append(layer.name)
	return out
