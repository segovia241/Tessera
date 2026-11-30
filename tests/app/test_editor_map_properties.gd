extends TTest

const CHECK_MAP: String = "res://tests/fixtures/pokebw2_maps/maps/zz_properties_check.tscn"


func run() -> void:
	var project: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/map_properties")
	TProjectService.delete_dir(project)
	for folder: String in ["maps", "assets/music"]:
		DirAccess.make_dir_recursive_absolute(project.path_join(folder))
	var source: String = ProjectSettings.globalize_path("res://templates/pokebw2/maps")
	for file: String in DirAccess.get_files_at(source):
		DirAccess.copy_absolute(source.path_join(file), project.path_join("maps").path_join(file))
	FileAccess.open(project.path_join("assets/music/route.ogg"), FileAccess.WRITE).close()
	check(TMapPropertiesPanel.music_files(project) == PackedStringArray(["res://assets/music/route.ogg"]), "music: the project's music files")
	var pokemon: Array[Dictionary] = []
	pokemon.assign((load("res://app/modules/pokebw2/module.gd").new() as TAppModule).map_property_fields())
	var maps: PackedStringArray = TEditorMap.list(project)
	var map: TEditorMap = TEditorMap.load_from(project, "res://maps/petalburg_city.tscn")
	var panel: TMapPropertiesPanel = TMapPropertiesPanel.new(map, pokemon, maps)
	root.add_child(panel)
	var weather: Dictionary = _field(panel, "weather")
	var running: Dictionary = _field(panel, "allow_running")
	var cycling: Dictionary = _field(panel, "allow_cycling")
	var music: Dictionary = _field(panel, "music")
	var dive: Dictionary = _field(panel, "dive_map")
	var wild_mode: Dictionary = _field(panel, "wild_overworld")
	check(panel.value(wild_mode) == "-1", "wild mode: the game's setting by default")
	panel.set_value(wild_mode, "1")
	check(FileAccess.get_file_as_string(project.path_join("maps/petalburg_city.tscn")).contains("wild_overworld = 1"), "wild mode: Visible written to the map")
	panel.set_value(wild_mode, "-1")
	check(not FileAccess.get_file_as_string(project.path_join("maps/petalburg_city.tscn")).contains("wild_overworld"), "wild mode: back to the game's setting removes it")
	check(panel.value(running) == "true" and panel.value(weather) == "0", "read: defaults when unset")
	var light: Dictionary = _field(panel, "light")
	var effects: Dictionary = _field(panel, "screen_effects")
	check(panel.value(light) == "0" and panel.value(effects) == "true", "light: by the kind of place, with screen effects, by default")
	check_eq(panel.set_value(light, "3"), OK, "light: a map chosen to be lit as a cave")
	check_eq(panel.set_value(effects, "false"), OK, "light: screen effects turned off for the map")
	var lit_text: String = FileAccess.get_file_as_string(project.path_join("maps/petalburg_city.tscn"))
	check(lit_text.contains("light = 3") and lit_text.contains("screen_effects = false"), "light: written to the map file")
	panel.set_value(light, "0")
	panel.set_value(effects, "true")
	check(not FileAccess.get_file_as_string(project.path_join("maps/petalburg_city.tscn")).contains("light = "), "light: back to the default removes it")
	check_eq(panel.set_value(weather, "4"), OK, "write: weather")
	panel.set_value(running, "false")
	panel.set_value(music, "res://assets/music/route.ogg")
	panel.set_value(cycling, "true")
	panel.set_value(dive, "res://maps/route_104.tscn")
	var text: String = FileAccess.get_file_as_string(project.path_join("maps/petalburg_city.tscn"))
	check(text.contains("weather = 4") and text.contains("allow_running = false") and text.contains("allow_cycling = true"), "write: in the map file")
	check(text.contains("t_bw2_map_properties.gd") and text.contains("res://assets/music/route.ogg"), "write: Pokémon fields make Pokémon properties; music is a resource")
	panel.set_value(running, "true")
	check(not FileAccess.get_file_as_string(project.path_join("maps/petalburg_city.tscn")).contains("allow_running"), "write: back to the default removes the line")
	var again: TMapPropertiesPanel = TMapPropertiesPanel.new(TEditorMap.load_from(project, "res://maps/petalburg_city.tscn"), pokemon, maps)
	check(again.value(weather) == "4" and again.value(music) == "res://assets/music/route.ogg" and again.value(dive) == "res://maps/route_104.tscn", "read: back from the file")
	var bare: TEditorMap = TEditorMap.load_from(project, "res://maps/littleroot_town.tscn")
	var bare_text: TMapPropertiesText = TMapPropertiesText.new(bare)
	var had: bool = bare_text.section() != null
	check_eq(bare_text.set_raw("dark", "true"), OK, "new: a field on a map without properties")
	check(TMapPropertiesText.new(TEditorMap.load_from(project, "res://maps/littleroot_town.tscn")).raw("dark") == "true", "new: properties made (had some: %s)" % had)
	_check_godot(project, "res://maps/petalburg_city.tscn")
	_check_godot(project, "res://maps/littleroot_town.tscn")
	panel.queue_free()
	again.free()
	TProjectService.delete_dir(project)


func _field(panel: TMapPropertiesPanel, key: String) -> Dictionary:
	for field: Dictionary in panel.fields:
		if field["key"] == key:
			return field
	return {}


func _check_godot(project: String, map_path: String) -> void:
	var text: String = FileAccess.get_file_as_string(TGodotText.project_file(project, map_path))
	text = text.replace("\"res://tilesets/", "\"res://tests/fixtures/pokebw2_maps/tilesets/").replace("\"res://maps/", "\"res://tests/fixtures/pokebw2_maps/maps/").replace("\"res://assets/", "\"res://templates/pokebw2/assets/")
	text = text.replace("res://templates/pokebw2/assets/music/route.ogg", "res://addons/tessera_pokebw2/art/bw2/ui/gender_select/open.ogg")
	var copy: String = ProjectSettings.globalize_path(CHECK_MAP)
	var out: FileAccess = FileAccess.open(copy, FileAccess.WRITE)
	out.store_string(text)
	out.close()
	var scene: PackedScene = ResourceLoader.load(CHECK_MAP, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var map: TesseraMap = scene.instantiate() as TesseraMap if scene != null else null
	check(map != null and map.properties != null, "godot: %s loads with its properties" % map_path.get_file())
	if map != null:
		if map_path.contains("petalburg"):
			var props: TBw2MapProperties = map.properties as TBw2MapProperties
			check(props != null and props.weather == TMapProperties.Weather.RAIN and props.allow_cycling and props.dive_map == "res://tests/fixtures/pokebw2_maps/maps/route_104.tscn", "godot: the values")
		else:
			check(map.properties.dark, "godot: the new properties' value")
		map.free()
	DirAccess.remove_absolute(copy)
