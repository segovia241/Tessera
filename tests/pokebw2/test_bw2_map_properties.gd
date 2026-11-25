extends TTest


func run() -> void:
	_test_defaults()
	_test_seasons()
	_test_template_overlay()
	_test_companion_file()


func _test_defaults() -> void:
	var p := TBw2MapProperties.new()
	check(not p.allow_cycling and not p.allow_escape_rope and not p.allow_fly_from, "rules start closed, like most BW2 zones")
	check(p.bike_surf_music, "bike and surf music on by default")
	check_eq(p.encounter_table, &"", "no encounters by default")
	check(p.music_for(TBw2MapProperties.Season.SPRING) == null, "no seasonal music unless turned on")


func _test_seasons() -> void:
	var p := TBw2MapProperties.new()
	var tracks: Array[AudioStream] = [AudioStreamWAV.new(), AudioStreamWAV.new(), AudioStreamWAV.new(), AudioStreamWAV.new()]
	p.music_spring = tracks[0]
	p.music_summer = tracks[1]
	p.music_autumn = tracks[2]
	p.music_winter = tracks[3]
	p.seasonal_music = true
	for season: int in 4:
		check(p.music_for(season as TBw2MapProperties.Season) == tracks[season], "season %d picks its track" % season)


func _test_template_overlay() -> void:
	var p := load("res://templates/pokebw2/maps/demo_map.pokebw2.tres") as TBw2MapProperties
	check(p != null, "the pokebw2 template overlay loads")
	if p != null:
		check(p.allow_cycling and p.allow_fly_from, "overlay rules load")
		check_eq(p.fly_landing, Vector2i(5, 6), "fly landing loads")
		check_eq(p.encounter_table, &"demo_meadow_grass", "encounter table id loads")


func _test_companion_file() -> void:
	var dir: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/bw2_props")
	DirAccess.make_dir_recursive_absolute(dir)
	var scene: String = dir.path_join("route.tscn")
	var map := TesseraMap.new()
	map.scene_file_path = scene
	var companion: String = map.module_properties_path(TBw2MapProperties.MODULE_ID)
	check_eq(companion, dir.path_join("route.pokebw2.tres"), "companion file name")
	var p := TBw2MapProperties.new()
	p.allow_escape_rope = true
	p.dive_map = "res://maps/sea_floor.tscn"
	check_eq(ResourceSaver.save(p, companion), OK, "companion saves")
	var back: TBw2MapProperties = TBw2MapProperties.of(map)
	check(back != null and back.allow_escape_rope and back.dive_map == "res://maps/sea_floor.tscn", "the module finds its properties next to the map")
	check(map.get_properties().allow_running, "the generic properties are untouched")
	map.free()
	DirAccess.remove_absolute(companion)
