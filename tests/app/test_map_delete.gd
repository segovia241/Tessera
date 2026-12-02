extends TTest
## Deleting a map without breaking the project (`TMapDelete`), on a copy of the template's maps: Route
## 101 deleted (its neighbours' connections, the shared map lists, its group and region cleaned; its
## scene, script and encounter table in the trash; every other map still read), Littleroot Town and
## the truck kept (warps, a script and the intro need them, each place listed), an encounter table
## another map uses kept, the only map of a project kept; and the editor's dialog.

const TEMPLATE: String = "res://templates/pokebw2"
const ROUTE: String = "res://maps/route_101.tscn"

var project: String = ""


func run() -> void:
	project = OS.get_environment("HOME").path_join(".cache/tessera_tests/map_delete")
	TProjectService.delete_dir(project)
	_copy_template()
	_make_region()
	var groups: FileAccess = FileAccess.open(project.path_join("data/map_groups.json"), FileAccess.WRITE)
	groups.store_string(JSON.stringify({"groups": [{"name": "Start", "maps": [ROUTE, "res://maps/littleroot_town.tscn"]}]}))
	groups.close()
	check_eq(TMapDelete.script_name(ROUTE), "MAP_ROUTE_101", "the name scripts give the map")
	check_eq(TMapDelete.own_files(project, ROUTE), PackedStringArray([ROUTE, "res://maps/route_101.pks", "res://assets/encounters/route_101.tres"]), "its own files: scene, script, encounter table")
	var found: Array[TMapDelete.Reference] = TMapDelete.references(project, ROUTE)
	var kinds: Dictionary[StringName, int] = {}
	for reference: TMapDelete.Reference in found:
		kinds[reference.kind] = kinds.get(reference.kind, 0) + 1
	check(kinds.get(TMapDelete.KIND_CONNECTION, 0) == 2 and kinds.get(TMapDelete.KIND_SHARED, 0) >= 10 and kinds.get(TMapDelete.KIND_GROUP, 0) == 1
		and kinds.get(TMapDelete.KIND_REGION, 0) == 1 and not kinds.has(TMapDelete.KIND_BLOCKING), "Route 101: two connections, shared lists, its group and region, nothing in the way (%s)" % kinds)
	var maps_before: PackedStringArray = TEditorMap.list(project)
	var result: TMapDelete.Result = TMapDelete.delete(project, ROUTE)
	check(result.ok and result.moved.size() == 3, "deleted, its three files moved")
	check(not FileAccess.file_exists(project.path_join("maps/route_101.tscn")) and FileAccess.file_exists(result.trash.path_join("maps/route_101.tscn"))
		and FileAccess.file_exists(result.trash.path_join("assets/encounters/route_101.tres")), "in the project's trash")
	check(FileAccess.file_exists(project.path_join(TMapDelete.TRASH_DIR).path_join(".gdignore")), "which the game never imports")
	var maps_after: PackedStringArray = TEditorMap.list(project)
	check(maps_after.size() == maps_before.size() - 1 and not maps_after.has(ROUTE), "no longer a map of the project")
	var all_read: bool = true
	var still_named: PackedStringArray = PackedStringArray()
	for other: String in maps_after:
		var loaded: TEditorMap = TEditorMap.load_from(project, other)
		all_read = all_read and loaded != null
		if loaded != null:
			for link: TMapConnections.Link in TMapConnections.read(loaded):
				if link.map == ROUTE:
					still_named.append(other)
		if FileAccess.get_file_as_string(TGodotText.project_file(project, other)).contains(ROUTE):
			still_named.append(other)
	check(all_read, "every other map still reads")
	check(still_named.is_empty(), "no map names it any more %s" % still_named)
	var littleroot: TEditorMap = TEditorMap.load_from(project, "res://maps/littleroot_town.tscn")
	check(littleroot != null and TMapConnections.read(littleroot).is_empty(), "Littleroot Town lost its only connection")
	var oldale: TEditorMap = TEditorMap.load_from(project, "res://maps/oldale_town.tscn")
	check(oldale != null and TMapConnections.read(oldale).size() == 1, "Oldale Town kept its other connection")
	check(not FileAccess.get_file_as_string(project.path_join("data/map_groups.json")).contains(ROUTE)
		and TRegions.of_map(ROUTE, TRegions.read(project)).is_empty(), "out of its group and its region")
	_blocked()
	_shared_table()
	_last_map()
	await _editor()
	TProjectService.delete_dir(project)


func _blocked() -> void:
	var town: String = "res://maps/littleroot_town.tscn"
	var before: String = FileAccess.get_file_as_string(project.path_join("maps/inside_of_truck.tscn"))
	var result: TMapDelete.Result = TMapDelete.delete(project, town)
	var warps: int = result.blocking.filter(func(r: TMapDelete.Reference) -> bool: return r.what() == "APP_MAPS_REF_WARP").size()
	check(not result.ok and result.error == "used" and warps == 7, "Littleroot Town is kept: 7 warps lead to it")
	check(FileAccess.file_exists(project.path_join("maps/littleroot_town.tscn")) and FileAccess.get_file_as_string(project.path_join("maps/inside_of_truck.tscn")) == before,
		"and nothing was changed")
	var house: Array[TMapDelete.Reference] = TMapDelete.references(project, "res://maps/littleroot_town_brendans_house_1f.tscn")
	check(house.any(func(r: TMapDelete.Reference) -> bool: return r.blocks() and r.what() == "APP_MAPS_REF_SCRIPT" and r.file == "res://maps/littleroot_town.pks" and r.line == 28),
		"a script's warp(MAP_X) is found, with its file and line")
	var truck: TMapDelete.Result = TMapDelete.delete(project, "res://maps/inside_of_truck.tscn")
	check(truck.blocking.any(func(r: TMapDelete.Reference) -> bool: return r.what() == "APP_MAPS_REF_START"), "the truck is kept: a new game starts there")


func _shared_table() -> void:
	var city: String = project.path_join("maps/petalburg_city.tscn")
	var text: String = FileAccess.get_file_as_string(city)
	var file: FileAccess = FileAccess.open(city, FileAccess.WRITE)
	var at: int = text.find("place_name_key")
	file.store_string(text.substr(0, at) + "encounter_table = &\"route_102\"\n" + text.substr(at))
	file.close()
	check(not TMapDelete.own_files(project, "res://maps/route_102.tscn").has("res://assets/encounters/route_102.tres"), "an encounter table another map uses stays")


func _last_map() -> void:
	var single: String = project.path_join("single")
	DirAccess.make_dir_recursive_absolute(single.path_join("maps"))
	DirAccess.copy_absolute(project.path_join("maps/route_102.tscn"), single.path_join("maps/route_102.tscn"))
	var result: TMapDelete.Result = TMapDelete.delete(single, "res://maps/route_102.tscn")
	check(not result.ok and result.error == "last" and FileAccess.file_exists(single.path_join("maps/route_102.tscn")), "the only map of a project is kept")


func _editor() -> void:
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
	var editor: TEditorScreen = TEditorScreen.new(app, {"name": "Delete", "path": project})
	app.push_screen(editor)
	await _frames(4)
	editor.open_map("res://maps/route_102.tscn")
	await _frames(2)
	var used: TDialog = editor.ask_delete_map("res://maps/littleroot_town.tscn")
	await _frames(2)
	check(used != null and used.find_child("ConfirmDelete", true, false) == null, "a map in use: the places listed, no Delete button")
	used.close()
	await _frames(2)
	var asked: TDialog = editor.ask_delete_map("res://maps/route_102.tscn")
	await _frames(2)
	var confirm: Button = asked.find_child("ConfirmDelete", true, false) as Button if asked != null else null
	check(confirm != null, "a map nothing needs: asked with Delete")
	confirm.pressed.emit()
	await _frames(4)
	check(not editor.maps.has("res://maps/route_102.tscn") and editor.map != null and editor.map.res_path != "res://maps/route_102.tscn", "deleted from the editor; another map opened")
	check(not editor.maps_tree.listed_maps().has("res://maps/route_102.tscn"), "gone from the map list")
	viewport.queue_free()
	await _frames(2)


func _copy_template() -> void:
	for folder: String in ["maps", "data", "assets/encounters", "assets/emerald", "assets/bw2/characters", "tilesets"]:
		_copy_dir(ProjectSettings.globalize_path(TEMPLATE).path_join(folder), project.path_join(folder))
	DirAccess.remove_absolute(project.path_join("maps/.gdignore"))
	DirAccess.make_dir_recursive_absolute(project.path_join("addons/tessera_pokebw2/intro"))
	DirAccess.copy_absolute(ProjectSettings.globalize_path("res://addons/tessera_pokebw2/intro/t_bw2_intro_screen.gd"), project.path_join("addons/tessera_pokebw2/intro/t_bw2_intro_screen.gd"))


func _copy_dir(from: String, to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	for file: String in DirAccess.get_files_at(from):
		if not file.ends_with(".import"):
			DirAccess.copy_absolute(from.path_join(file), to.path_join(file))
	for sub: String in DirAccess.get_directories_at(from):
		_copy_dir(from.path_join(sub), to.path_join(sub))


func _make_region() -> void:
	var data: Dictionary = TRegions.read(project)
	var id: String = TRegions.add(data, "Hoenn")
	TRegions.set_map(data, ROUTE, id)
	TRegions.write(project, data)


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame
