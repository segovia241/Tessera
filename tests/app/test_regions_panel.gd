extends TTest
## The editor's Regions module (`TRegionsPanel`), the map list's Regions view and the map properties'
## Region field, all on `data/regions.json` (`TRegions`).

var project: String = ""


func run() -> void:
	project = OS.get_environment("HOME").path_join(".cache/tessera_tests/regions_panel")
	TProjectService.delete_dir(project)
	DirAccess.make_dir_recursive_absolute(project.path_join("maps"))
	DirAccess.make_dir_recursive_absolute(project.path_join("data"))
	var source: String = ProjectSettings.globalize_path("res://templates/pokebw2/maps")
	for file: String in DirAccess.get_files_at(source):
		DirAccess.copy_absolute(source.path_join(file), project.path_join("maps").path_join(file))
	var groups: Dictionary = {"groups": [{"name": "Littleroot", "maps": ["res://maps/littleroot_town.tscn", "res://maps/littleroot_town_brendans_house_1f.tscn"]}]}
	var file: FileAccess = FileAccess.open(project.path_join("data/map_groups.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(groups))
	file.close()
	var fields: Array[Dictionary] = []
	fields.assign((load("res://app/modules/pokebw2/module.gd").new() as TAppModule).region_fields())
	var panel: TRegionsPanel = TRegionsPanel.new(project, fields)
	root.add_child(panel)
	check(panel.current.is_empty() and panel.list.item_count == 0, "no regions: the empty state")
	var hoenn: String = panel.new_region("Hoenn")
	var alola: String = panel.new_region("Alola")
	check_eq([hoenn, alola], ["hoenn", "alola"], "regions get ids from their names")
	check_eq(panel.new_region("Alola"), "alola_2", "a repeated name gets another id")
	panel.delete_region()
	check_eq(panel.list.item_count, 2, "deleting a region")
	panel.show_region(alola)
	panel.set_region_field("evolution_forms", "Alola")
	panel.search.text = "route"
	panel._fill_maps()
	var routes: PackedStringArray = panel.shown_maps()
	check(routes.size() >= 3 and routes.size() < panel.maps.size(), "the search keeps the routes (%d of %d)" % [routes.size(), panel.maps.size()])
	panel.set_maps(routes, true)
	var saved: Dictionary = TRegions.read(project)
	check_eq((TRegions.region(alola, saved).get("maps", []) as Array).size(), routes.size(), "Check shown puts every route in Alola at once")
	check_eq(str(TRegions.region(alola, saved).get("evolution_forms", "")), "Alola", "the module's field is kept on the region")
	panel.show_region(hoenn)
	panel.add_group("Littleroot")
	saved = TRegions.read(project)
	check_eq(str(TRegions.of_map("res://maps/littleroot_town_brendans_house_1f.tscn", saved).get("id", "")), hoenn, "Add group puts the group's maps in the region")
	panel.set_maps(PackedStringArray([routes[0]]), true)
	saved = TRegions.read(project)
	check(str(TRegions.of_map(routes[0], saved).get("id", "")) == hoenn and not (TRegions.region(alola, saved).get("maps", []) as Array).has(routes[0]), "a map is in one region: checking it moves it")
	panel.search.text = ""
	panel._fill_maps()
	check(panel.checks.has(routes[1]) and not panel.checks[routes[1]].button_pressed, "a map of another region is unchecked here")
	panel.set_region_name("Hoenn Sur")
	check_eq(str(TRegions.region(hoenn, TRegions.read(project)).get("name", "")), "Hoenn Sur", "renaming keeps the id")
	panel.queue_free()
	var map: TEditorMap = TEditorMap.load_from(project, "res://maps/petalburg_city.tscn")
	var properties: TMapPropertiesPanel = TMapPropertiesPanel.new(map, [], TEditorMap.list(project))
	root.add_child(properties)
	var region_field: Dictionary = {}
	for field: Dictionary in properties.fields:
		if field["key"] == "region":
			region_field = field
	check(not region_field.is_empty() and properties.value(region_field).is_empty(), "properties: Region, none at first")
	check_eq(properties.set_value(region_field, alola), OK, "properties: a region chosen")
	check(str(TRegions.of_map("res://maps/petalburg_city.tscn", TRegions.read(project)).get("id", "")) == alola
		and not FileAccess.get_file_as_string(project.path_join("maps/petalburg_city.tscn")).contains("\nregion = "), "properties: kept in data/regions.json, not in the map file")
	properties.queue_free()
	var tree: TMapTree = TMapTree.new()
	root.add_child(tree)
	tree.show_maps(project, TEditorMap.list(project))
	tree.set_view(TMapTree.View.REGIONS)
	var headings: PackedStringArray = PackedStringArray()
	for item: TreeItem in tree.tree.get_root().get_children():
		headings.append(item.get_text(0))
	check_eq(headings, PackedStringArray(["Hoenn Sur", "Alola", tr("APP_MAPS_NO_REGION")]), "tree: the Regions view, a heading per region and the maps in none")
	tree.move_to_region(PackedStringArray(["res://maps/petalburg_city.tscn"]), "")
	check(TRegions.of_map("res://maps/petalburg_city.tscn", TRegions.read(project)).is_empty(), "tree: a map moved out of its region")
	tree.set_view(TMapTree.View.KIND)
	tree.queue_free()
	await process_frame
	TProjectService.delete_dir(project)
