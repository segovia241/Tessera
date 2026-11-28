extends TTest

const CHECK_MAP: String = "res://tests/fixtures/pokebw2_maps/maps/zz_events_check.tscn"


func run() -> void:
	var project: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/map_events")
	TProjectService.delete_dir(project)
	for folder: String in ["maps", "assets/bw2/characters"]:
		var source: String = ProjectSettings.globalize_path("res://templates/pokebw2").path_join(folder)
		DirAccess.make_dir_recursive_absolute(project.path_join(folder))
		for file: String in DirAccess.get_files_at(source):
			if not file.ends_with(".import"):
				DirAccess.copy_absolute(source.path_join(file), project.path_join(folder).path_join(file))
	TTestMapFixture.install(project)
	_test_read(project)
	_test_edit_and_save(project)
	TProjectService.delete_dir(project)


func _test_read(project: String) -> void:
	var map: TEditorMap = TEditorMap.load_from(project, "res://maps/test_map.tscn")
	var player: TMapEvent = map.event_named("Player")
	check(player != null and player.kind == TMapEvent.Kind.PLAYER and player.cell == Vector2i(5, 6), "read: the player's start and its cell")
	var sign: TMapEvent = map.event_named("SignWelcome")
	check(sign != null and sign.sheet.is_empty() and sign.text("solid") == "false" and sign.event_text("script_label") == "TestMap_SignWelcome", "read: a sign with its script")
	var nurse: TMapEvent = map.event_named("Breeder")
	check(nurse != null and nurse.sheet.ends_with("nurse.png") and nurse.event_text("local_id") == "1", "read: a character's sheet and local id")
	var door: TMapEvent = map.event_named("door")
	check(door != null and door.kind == TMapEvent.Kind.WARP and door.cell == Vector2i(5, 5) and door.text("target_warp") == "warp_0", "read: a warp, its cell and target")
	check(map.event_at(Vector2i(5, 5)) == door, "read: the event at a cell")
	check(TEditorMap.warp_names(project, "res://maps/petalburg_city.tscn").has("warp_0"), "warps: listed from another map")
	check(TEditorMap.character_sheets(project).has("res://assets/bw2/characters/nurse.png"), "sheets: the project's character sheets")


func _test_edit_and_save(project: String) -> void:
	var map: TEditorMap = TEditorMap.load_from(project, "res://maps/test_map.tscn")
	var count: int = map.events.size()
	var before: String = FileAccess.get_file_as_string(project.path_join("maps/test_map.tscn"))
	var nurse: TMapEvent = map.event_named("Breeder")
	map.edit_events(func() -> void: nurse.cell = Vector2i(20, 12))
	var added: TMapEvent = TMapEvent.make_character(map.free_name("NPC"), Vector2i(8, 8), "res://assets/bw2/characters/hiker.png")
	added.set_event_string("message", "Hello!")
	map.edit_events(func() -> void: map.events.append(added))
	var sign: TMapEvent = map.event_named("SignDebug")
	map.edit_events(func() -> void: map.events.erase(sign))
	var warp: TMapEvent = TMapEvent.make_warp(map.free_name("warp"), Vector2i(3, 3))
	warp.set_string("target_map", "res://maps/route_102.tscn")
	map.edit_events(func() -> void: map.events.append(warp))
	map.edit_events(func() -> void: map.event_named("Reset").rename("Professor"))
	check_eq(map.events.size(), count + 1, "edit: added two, deleted one")
	map.history.undo()
	check(map.event_named("Reset") != null and map.event_named("Professor") == null, "undo: the rename")
	map.history.redo()
	check(map.event_named("Professor") != null, "redo: the rename")
	check_eq(map.save(), OK, "save: written")
	var after: String = FileAccess.get_file_as_string(project.path_join("maps/test_map.tscn"))
	check(after.contains("[node name=\"Professor\"") and after.contains("[node name=\"Event\" type=\"Node\" parent=\"Professor\""), "save: a renamed character keeps its event child")
	check(not after.contains("name=\"SignDebug\""), "save: the deleted sign is gone with its child")
	check(after.contains("res://assets/bw2/characters/hiker.png") and after.contains("message = \"Hello!\""), "save: the new character, its sheet added as a resource")
	check(after.contains("position = Vector2(328, 208)"), "save: the moved character's position")
	var tiles_before: String = before.get_slice("[node name=\"Ground\"", 1).get_slice("[node name=\"Player\"", 0)
	var tiles_after: String = after.get_slice("[node name=\"Ground\"", 1).get_slice("[node name=\"Player\"", 0)
	check(tiles_before == tiles_after, "save: the layers are untouched")
	check(after.contains("[node name=\"Scripts\"") and after.contains("tessera_map_scripts.gd"), "save: other nodes stay")
	var reread: TEditorMap = TEditorMap.load_from(project, "res://maps/test_map.tscn")
	check(reread.events.size() == count + 1 and reread.event_named("Breeder").cell == Vector2i(20, 12) and reread.event_named(added.name).event_text("message") == "Hello!", "save: read back the same")
	var resave: String = after
	reread.edit_events(func() -> void: pass)
	reread.save()
	check_eq(FileAccess.get_file_as_string(project.path_join("maps/test_map.tscn")), resave, "save: saving again changes nothing")
	_check_godot(project, added.name)


func _check_godot(project: String, added: String) -> void:
	var text: String = FileAccess.get_file_as_string(project.path_join("maps/test_map.tscn"))
	text = text.replace("\"res://tilesets/", "\"res://tests/fixtures/pokebw2_maps/tilesets/").replace("\"res://maps/", "\"res://tests/fixtures/pokebw2_maps/maps/").replace("\"res://assets/", "\"res://templates/pokebw2/assets/")
	var copy: String = ProjectSettings.globalize_path(CHECK_MAP)
	var out: FileAccess = FileAccess.open(copy, FileAccess.WRITE)
	out.store_string(text)
	out.close()
	var scene: PackedScene = ResourceLoader.load(CHECK_MAP, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var map: Node = scene.instantiate() if scene != null else null
	var npc: TesseraActor = map.get_node_or_null(added) as TesseraActor if map != null else null
	check(npc != null and npc.sheet != null and npc.get_node_or_null("Event") != null, "godot: the saved map loads with the new character and its event")
	var professor: Node = map.get_node_or_null("Professor") if map != null else null
	check(professor != null and professor.get_node_or_null("Event") != null, "godot: the renamed one keeps its event")
	if map != null:
		map.free()
	DirAccess.remove_absolute(copy)
