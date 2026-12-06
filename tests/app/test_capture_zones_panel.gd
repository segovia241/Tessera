extends TTest
## The map editor's Capture zones tab (`TCaptureZonesPanel`) and the areas the map view draws
## (`TMapView.set_areas`, `area_drawn`): a zone added to the project, an area dragged over the map,
## the map's zone, all written to the files, and Godot loading the map with them.

const CHECK_MAP: String = "res://tests/fixtures/pokebw2_maps/maps/zz_zones_check.tscn"


func run() -> void:
	var project: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/capture_zones_panel")
	TProjectService.delete_dir(project)
	for folder: String in ["maps", "data"]:
		var source: String = ProjectSettings.globalize_path("res://templates/pokebw2").path_join(folder)
		DirAccess.make_dir_recursive_absolute(project.path_join(folder))
		for file: String in DirAccess.get_files_at(source):
			if not file.ends_with(".import"):
				DirAccess.copy_absolute(source.path_join(file), project.path_join(folder).path_join(file))
	await _test_panel(project)
	_test_view()
	TProjectService.delete_dir(project)


func _test_panel(project: String) -> void:
	var map: TEditorMap = TEditorMap.load_from(project, "res://maps/route_101.tscn")
	var panel: TCaptureZonesPanel = TCaptureZonesPanel.new(project, map)
	root.add_child(panel)
	var view: TMapView = TMapView.new()
	root.add_child(view)
	view.show_map(map)
	panel.attach_map_view(view)
	await process_frame
	check(panel.zones.size() == 7 and panel.zone_ids()[0] == "PLACE_LITTLEROOT_TOWN", "panel: the template's seven zones")
	check(panel.areas.is_empty() and view.areas.is_empty() and view.area_mode, "panel: no areas yet, the view draws them")
	panel.new_id.text = "route 101 lake"
	panel.add_zone()
	check(panel.zone_ids().has("ROUTE_101_LAKE") and panel.new_zone == "ROUTE_101_LAKE", "panel: a zone added, chosen for new areas")
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(project.path_join(TCaptureZonesPanel.FILE)))
	check(((file["zones"] as Array).back() as Dictionary)["id"] == "ROUTE_101_LAKE", "panel: written to data/capture_zones.json")
	view.area_drawn.emit(Rect2i(2, 3, 4, 5))
	check(panel.areas.size() == 1 and view.areas.size() == 1 and view.area_selected == 0, "panel: a rectangle drawn on the map is an area")
	panel.set_map_zone("PLACE_ROUTE_101")
	var text: String = FileAccess.get_file_as_string(project.path_join("maps/route_101.tscn"))
	check(text.contains("capture_zone_areas = Array[Dictionary]([{\"cells\": Rect2i(2, 3, 4, 5), \"zone\": &\"ROUTE_101_LAKE\"}])"), "panel: the area is written to the map")
	check(text.contains("capture_zone = &\"PLACE_ROUTE_101\""), "panel: the map's zone is written")
	var again: TCaptureZonesPanel = TCaptureZonesPanel.new(project, TEditorMap.load_from(project, "res://maps/route_101.tscn"))
	check(again.areas.size() == 1 and again.areas[0]["cells"] == Rect2i(2, 3, 4, 5) and again.map_zone() == "PLACE_ROUTE_101", "panel: read back")
	again.free()
	_check_godot_loads(project)
	view.area_clicked.emit(0)
	check(panel.selected == 0, "panel: a click on an area selects it")
	panel.remove_area(0)
	text = FileAccess.get_file_as_string(project.path_join("maps/route_101.tscn"))
	check(panel.areas.is_empty() and view.areas.is_empty() and not text.contains("capture_zone_areas"), "panel: an area removed, the property too")
	panel.queue_free()
	view.queue_free()
	await process_frame


## Godot loads a copy of the saved map (inside Tessera, where its script paths resolve) and the
## challenge reads its zones.
func _check_godot_loads(project: String) -> void:
	var copy: String = ProjectSettings.globalize_path(CHECK_MAP)
	var text: String = FileAccess.get_file_as_string(project.path_join("maps/route_101.tscn"))
	text = text.replace("\"res://tilesets/", "\"res://tests/fixtures/pokebw2_maps/tilesets/").replace("\"res://maps/", "\"res://tests/fixtures/pokebw2_maps/maps/").replace("\"res://assets/", "\"res://templates/pokebw2/assets/")
	var out: FileAccess = FileAccess.open(copy, FileAccess.WRITE)
	out.store_string(text)
	out.close()
	var scene: PackedScene = ResourceLoader.load(CHECK_MAP, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var map: TesseraMap = scene.instantiate() as TesseraMap if scene != null else null
	check(map != null and TBw2CaptureZones.zone_at(map, Vector2i(3, 4)) == "ROUTE_101_LAKE", "godot: the area is a zone of its own")
	check(map != null and TBw2CaptureZones.zone_at(map, Vector2i(10, 10)) == "PLACE_ROUTE_101", "godot: the rest of the map is the map's zone")
	if map != null:
		map.free()
	DirAccess.remove_absolute(copy)


func _test_view() -> void:
	check_eq(TMapView.cells_between(Vector2i(5, 6), Vector2i(2, 3)), Rect2i(2, 3, 4, 4), "view: a drag from either corner")
	var view: TMapView = TMapView.new()
	view.set_areas([{"rect": Rect2i(0, 0, 4, 4)}, {"rect": Rect2i(2, 2, 4, 4)}] as Array[Dictionary], -1, true)
	check(view.area_at(Vector2i(3, 3)) == 1 and view.area_at(Vector2i(0, 0)) == 0 and view.area_at(Vector2i(9, 9)) == -1, "view: the area under a cell, the last drawn on top")
	view.clear_areas()
	check(view.areas.is_empty() and not view.area_mode, "view: cleared when another tab opens")
	view.free()
