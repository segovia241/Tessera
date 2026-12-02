extends TTest
## The editor's Regions module (`TRegionsPanel`), the map list's Regions view and the map properties'
## Region field, all on `data/regions.json` (`TRegions`): the regional evolutions' regions always
## there and fixed, a region of the project's own, the map tree (by kind, groups, folders; checking a
## town checks its houses), and a map never moved from one region to another.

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
	var module: TAppModule = load("res://app/modules/pokebw2/module.gd").new() as TAppModule
	var fields: Array[Dictionary] = []
	fields.assign(module.region_fields())
	var defaults: Array[Dictionary] = []
	defaults.assign(module.default_regions())
	var panel: TRegionsPanel = TRegionsPanel.new(project, fields, defaults)
	root.add_child(panel)
	var saved: Dictionary = TRegions.read(project)
	var names: PackedStringArray = PackedStringArray()
	for region: Dictionary in TRegions.regions(saved):
		names.append(str(region["name"]))
	check_eq(names, PackedStringArray(["Alola", "Galar", "Hisui", "Paldea"]), "the regional evolutions' regions are there from the start")
	check(TRegionsPanel.is_fixed(TRegions.region("alola", saved)) and str(TRegions.region("alola", saved).get("evolution_forms", "")) == "Alola", "fixed, each evolving its own forms")
	panel.show_region("alola")
	panel.set_region_field("evolution_forms", "")
	panel.set_region_name("Kanto")
	panel.delete_region()
	saved = TRegions.read(project)
	check(TRegions.region("alola", saved).get("evolution_forms") == "Alola" and TRegions.region("alola", saved).get("name") == "Alola", "a fixed region's name and forms do not change")
	check_eq(TRegions.regions(saved).size(), 4, "and it cannot be deleted")
	var hoenn: String = panel.new_region("Hoenn")
	check(not TRegionsPanel.is_fixed(TRegions.region(hoenn, TRegions.read(project))), "a region of the project's own is not fixed")
	panel.set_region_name("Hoenn Sur")
	check_eq(str(TRegions.region(hoenn, TRegions.read(project)).get("name", "")), "Hoenn Sur", "and can be renamed")
	panel.set_grouping(TRegionsPanel.Group.KIND)
	var town: TreeItem = panel.map_item("res://maps/littleroot_town.tscn")
	var house: TreeItem = panel.map_item("res://maps/littleroot_town_brendans_house_1f.tscn")
	check(town != null and house != null and house.get_parent() == town, "by kind: a house hangs under its town")
	panel.set_maps(panel._paths_under(town), true)
	saved = TRegions.read(project)
	var hoenn_maps: Array = TRegions.region(hoenn, saved).get("maps", []) as Array
	check(hoenn_maps.has("res://maps/littleroot_town.tscn") and hoenn_maps.has("res://maps/littleroot_town_brendans_house_1f.tscn"), "checking a town puts its houses in the region too")
	panel.show_region("alola")
	panel.set_grouping(TRegionsPanel.Group.KIND)
	town = panel.map_item("res://maps/littleroot_town.tscn")
	check(town != null and not town.is_editable(0) and town.get_text(1) == "Hoenn Sur", "in another region: locked, with that region's name")
	panel.set_maps(PackedStringArray(["res://maps/littleroot_town.tscn"]), true)
	check(TRegions.of_map("res://maps/littleroot_town.tscn", TRegions.read(project)).get("id") == hoenn, "a map in another region is not moved")
	panel.search.text = "route"
	panel.fill_maps()
	var routes: PackedStringArray = panel.shown_maps()
	panel.set_maps(routes, true)
	check_eq((TRegions.region("alola", TRegions.read(project)).get("maps", []) as Array).size(), routes.size(), "Check shown puts every free route in Alola")
	panel.search.text = ""
	panel.set_grouping(TRegionsPanel.Group.GROUPS)
	check(panel.map_item("res://maps/littleroot_town.tscn").get_parent().get_text(0) == "Littleroot", "by map group")
	panel.set_grouping(TRegionsPanel.Group.FOLDERS)
	check(panel.map_item(routes[0]).get_parent().get_text(0) == "maps/", "by folder")
	panel.set_grouping(TRegionsPanel.Group.KIND)
	panel.queue_free()
	var map: TEditorMap = TEditorMap.load_from(project, "res://maps/petalburg_city.tscn")
	var properties: TMapPropertiesPanel = TMapPropertiesPanel.new(map, [], TEditorMap.list(project))
	root.add_child(properties)
	var region_field: Dictionary = {}
	for field: Dictionary in properties.fields:
		if field["key"] == "region":
			region_field = field
	check(not region_field.is_empty() and properties.value(region_field).is_empty(), "properties: Region, none at first")
	check_eq(properties.set_value(region_field, "galar"), OK, "properties: a region chosen")
	properties.queue_free()
	properties = TMapPropertiesPanel.new(map, [], TEditorMap.list(project))
	root.add_child(properties)
	var picker: OptionButton = null
	for node: Node in properties.find_children("*", "OptionButton", true, false):
		if (node as OptionButton).get_item_text((node as OptionButton).selected) == "Galar":
			picker = node as OptionButton
	check(picker != null and picker.item_count == 2, "properties: a map in a region offers only it and none")
	check(not FileAccess.get_file_as_string(project.path_join("maps/petalburg_city.tscn")).contains("\nregion = "), "properties: kept in data/regions.json, not in the map file")
	properties.queue_free()
	var tree: TMapTree = TMapTree.new()
	root.add_child(tree)
	tree.show_maps(project, TEditorMap.list(project))
	tree.set_view(TMapTree.View.REGIONS)
	var headings: PackedStringArray = PackedStringArray()
	for item: TreeItem in tree.tree.get_root().get_children():
		headings.append(item.get_text(0))
	check(headings.has("Galar") and headings.has("Hoenn Sur") and headings[-1] == tr("APP_MAPS_NO_REGION"), "tree: the Regions view")
	tree.move_to_region(PackedStringArray(["res://maps/petalburg_city.tscn"]), "alola")
	check_eq(str(TRegions.of_map("res://maps/petalburg_city.tscn", TRegions.read(project)).get("id", "")), "galar", "tree: a map in Galar is not moved to Alola")
	tree.move_to_region(PackedStringArray(["res://maps/petalburg_city.tscn"]), "")
	check(TRegions.of_map("res://maps/petalburg_city.tscn", TRegions.read(project)).is_empty(), "tree: taken out of its region")
	tree.set_view(TMapTree.View.KIND)
	tree.queue_free()
	await process_frame
	TProjectService.delete_dir(project)
