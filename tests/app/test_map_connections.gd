extends TTest

const CHECK_MAP: String = "res://tests/fixtures/pokebw2_maps/maps/zz_connections_check.tscn"


func run() -> void:
	var project: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/map_connections")
	TProjectService.delete_dir(project)
	DirAccess.make_dir_recursive_absolute(project.path_join("maps"))
	var source: String = ProjectSettings.globalize_path("res://templates/pokebw2/maps")
	for file: String in DirAccess.get_files_at(source):
		DirAccess.copy_absolute(source.path_join(file), project.path_join("maps").path_join(file))
	var route: TEditorMap = TEditorMap.load_from(project, "res://maps/route_102.tscn")
	var links: Array[TMapConnections.Link] = TMapConnections.read(route)
	check(links.size() == 1 and links[0].side == TDir.LEFT and links[0].offset == -10 and links[0].map == "res://maps/petalburg_city.tscn", "read: Route 102 connects to Petalburg on the left")
	var town: TEditorMap = TEditorMap.load_from(project, "res://maps/petalburg_city.tscn")
	var back: Array[TMapConnections.Link] = TMapConnections.read(town)
	check(back.size() >= 1, "read: Petalburg has its connections (%d)" % back.size())
	var at: Vector2i = TMapConnections.origin(route.bounds(), links[0], town.bounds().size)
	check_eq(at, Vector2i(route.bounds().position.x - town.bounds().size.x, route.bounds().position.y - 10), "origin: left of the route, 10 tiles up")
	links.append(TMapConnections.Link.make(TDir.DOWN, 3, "res://maps/route_104.tscn"))
	check_eq(TMapConnections.set_mirrored(route, links), OK, "write: a second connection")
	var reread: Array[TMapConnections.Link] = TMapConnections.read(TEditorMap.load_from(project, "res://maps/route_102.tscn"))
	check(reread.size() == 2 and reread[1].side == TDir.DOWN and reread[1].offset == 3 and reread[0].offset == -10, "write: both read back")
	var mirrored: Array[TMapConnections.Link] = TMapConnections.read(TEditorMap.load_from(project, "res://maps/route_104.tscn"))
	var found: bool = false
	for link: TMapConnections.Link in mirrored:
		if link.map == "res://maps/route_102.tscn" and link.side == TDir.UP and link.offset == -3:
			found = true
	check(found, "mirror: Route 104 connects back up, shifted the other way")
	_check_godot(project, "res://maps/route_102.tscn", 2)
	_check_godot(project, "res://maps/route_104.tscn", -1)
	reread.remove_at(1)
	TMapConnections.set_mirrored(TEditorMap.load_from(project, "res://maps/route_102.tscn"), reread)
	var after: Array[TMapConnections.Link] = TMapConnections.read(TEditorMap.load_from(project, "res://maps/route_104.tscn"))
	var still: bool = false
	for link: TMapConnections.Link in after:
		if link.map == "res://maps/route_102.tscn":
			still = true
	check(not still, "mirror: removing it removes the one back")
	check_eq(TMapConnections.read(TEditorMap.load_from(project, "res://maps/route_102.tscn")).size(), 1, "remove: one left")
	var text: String = FileAccess.get_file_as_string(project.path_join("maps/route_102.tscn"))
	check_eq(text.count("t_map_connection.gd"), 1, "write: one connection script resource")
	TProjectService.delete_dir(project)


func _check_godot(project: String, map_path: String, count: int) -> void:
	var text: String = FileAccess.get_file_as_string(TGodotText.project_file(project, map_path))
	text = text.replace("\"res://tilesets/", "\"res://tests/fixtures/pokebw2_maps/tilesets/").replace("\"res://maps/", "\"res://tests/fixtures/pokebw2_maps/maps/").replace("\"res://assets/", "\"res://templates/pokebw2/assets/")
	var copy: String = ProjectSettings.globalize_path(CHECK_MAP)
	var out: FileAccess = FileAccess.open(copy, FileAccess.WRITE)
	out.store_string(text)
	out.close()
	var scene: PackedScene = ResourceLoader.load(CHECK_MAP, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var map: TesseraMap = scene.instantiate() as TesseraMap if scene != null else null
	var ok: bool = map != null and map.properties != null and (count < 0 or map.properties.connections.size() == count)
	if ok and count < 0:
		ok = false
		for c: TMapConnection in map.properties.connections:
			if c.map.ends_with("route_102.tscn") and c.side == TDir.UP:
				ok = true
	check(ok, "godot: %s loads with its connections" % map_path.get_file())
	if map != null:
		map.free()
	DirAccess.remove_absolute(copy)
