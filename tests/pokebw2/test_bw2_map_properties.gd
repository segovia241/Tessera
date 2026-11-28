extends TTest


func run() -> void:
	_test_defaults()
	_test_seasons()
	_test_template_overlay()
	_test_single_resource()
	_test_seasonal_resolve()


func _test_defaults() -> void:
	var p: TBw2MapProperties = TBw2MapProperties.new()
	check(not p.allow_cycling and not p.allow_escape_rope and not p.allow_fly_from, "rules start closed, like most BW2 zones")
	check(p.bike_surf_music, "bike and surf music on by default")
	check_eq(p.encounter_table, &"", "no encounters by default")
	check(p.music_for(TBw2MapProperties.Season.SPRING) == null, "no seasonal music unless turned on")


func _test_seasons() -> void:
	var p: TBw2MapProperties = TBw2MapProperties.new()
	var tracks: Array[AudioStream] = [AudioStreamWAV.new(), AudioStreamWAV.new(), AudioStreamWAV.new(), AudioStreamWAV.new()]
	p.music_spring = tracks[0]
	p.music_summer = tracks[1]
	p.music_autumn = tracks[2]
	p.music_winter = tracks[3]
	p.seasonal_music = true
	for season: int in 4:
		check(p.music_for(season as TBw2MapProperties.Season) == tracks[season], "season %d picks its track" % season)


func _test_template_overlay() -> void:
	var p: TBw2MapProperties = load("res://tests/fixtures/pokebw2_maps/maps/bw2_demo_map_properties.tres") as TBw2MapProperties
	check(p != null, "the pokebw2 template overlay loads")
	if p != null:
		check(p.allow_cycling and p.allow_fly_from, "overlay rules load")
		check_eq(p.fly_landing, Vector2i(5, 6), "fly landing loads")
		check_eq(p.encounter_table, &"demo_meadow_grass", "encounter table id loads")
		check_eq(p.place_name_key, &"GAME_PLACE_DEMO_MEADOW", "the overlay keeps the generic fields of the demo map")


func _test_single_resource() -> void:
	var p: TBw2MapProperties = TBw2MapProperties.new()
	check(p is TMapProperties, "pokebw2 properties extend the rpg ones")
	var map: TesseraMap = TesseraMap.new()
	map.properties = p
	check(TBw2MapProperties.of(map) == p, "the module reads its fields from the map's properties")
	check(map.get_properties().allow_running, "generic fields live in the same resource")
	var plain: TesseraMap = TesseraMap.new()
	plain.properties = TMapProperties.new()
	check(TBw2MapProperties.of(plain) == null, "a plain rpg map has no Pokémon fields")
	map.free()
	plain.free()
	var dir: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/bw2_props")
	DirAccess.make_dir_recursive_absolute(dir)
	var path: String = dir.path_join("route.tres")
	p.place_name_key = &"GAME_PLACE_ROUTE"
	p.allow_running = false
	p.allow_escape_rope = true
	p.dive_map = "res://maps/sea_floor.tscn"
	check_eq(ResourceSaver.save(p, path), OK, "one .tres saves both parts")
	var back: TBw2MapProperties = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as TBw2MapProperties
	check(back != null and back.place_name_key == &"GAME_PLACE_ROUTE" and not back.allow_running
		and back.allow_escape_rope and back.dive_map == "res://maps/sea_floor.tscn", "both parts load back")
	DirAccess.remove_absolute(path)


func _test_seasonal_resolve() -> void:
	var base: AudioStreamWAV = AudioStreamWAV.new()
	var winter: AudioStreamWAV = AudioStreamWAV.new()
	var p: TBw2MapProperties = TBw2MapProperties.new()
	p.music = base
	check(p.resolve_music() == base, "without seasonal music the map's music plays")
	p.seasonal_music = true
	p.music_winter = winter
	TBw2MapProperties.season = TBw2MapProperties.Season.WINTER
	check(p.resolve_music() == winter, "the season's track plays")
	TBw2MapProperties.season = TBw2MapProperties.Season.SPRING
	check(p.resolve_music() == base, "a season with no track falls back to the map's music")
