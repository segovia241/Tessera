extends TTest

const DIR: String = ".cache/tessera_tests/maps/properties"


func run() -> void:
	var dir: String = OS.get_environment("HOME").path_join(DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	_test_defaults()
	_test_place_display()
	_test_roundtrip(dir.path_join("town.tres"))


func _test_defaults() -> void:
	var p: TMapProperties = TMapProperties.new()
	check(p.place_icon == null and p.place_name_scene == null, "no icon and no banner scene of its own by default")
	check_eq(p.place_display, TMapProperties.PlaceDisplay.ALWAYS, "the banner shows whenever the name changes by default")
	check_eq(p.weather_fade_time, 1.5, "weather fades in 1.5 s, as NoomEngine")
	check(p.screen_effects and p.allow_followers, "screen effects and followers on by default")
	check(p.sound_effects.is_empty() and p.sound(&"ledge") == null, "no sound effects by default")
	check_eq(p.place_name(), "", "no place name without a key")


func _test_place_display() -> void:
	var p: TMapProperties = TMapProperties.new()
	check(not p.place_name_allowed(false), "a map without a name shows no banner")
	p.place_name_key = &"GAME_PLACE_TEST"
	check(p.place_name_allowed(false) and p.place_name_allowed(true), "always: on arrival and on continue")
	p.place_display = TMapProperties.PlaceDisplay.NEVER
	check(not p.place_name_allowed(false) and not p.place_name_allowed(true), "never")
	p.place_display = TMapProperties.PlaceDisplay.ONLY_ON_CONTINUE
	check(not p.place_name_allowed(false) and p.place_name_allowed(true), "only when a saved game continues here")
	p.place_display = TMapProperties.PlaceDisplay.NOT_ON_CONTINUE
	check(p.place_name_allowed(false) and not p.place_name_allowed(true), "every time except when continuing")
	p.place_display = TMapProperties.PlaceDisplay.ALWAYS
	p.show_place_name = false
	check(not p.place_name_allowed(false) and not p.place_name_allowed(true), "show place name off wins over the display mode")


func _test_roundtrip(path: String) -> void:
	var p: TBw2MapProperties = TBw2MapProperties.new()
	p.place_name_key = &"GAME_PLACE_TOWN"
	p.place_icon = ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	p.place_display = TMapProperties.PlaceDisplay.NOT_ON_CONTINUE
	p.weather_fade_time = 0.5
	p.screen_effects = false
	p.allow_followers = false
	p.sound_effects = {&"ledge": AudioStreamWAV.new()}
	p.party_followers = false
	p.evolution_flags = PackedStringArray(["Magnetic"])
	p.dynamax_zone = true
	p.wild_encounters = false
	p.battle_environment = TBw2MapProperties.BattleEnvironment.CAVE
	p.seasonal = false
	p.season_encounter_tables = [&"spring_grass", &"", &"autumn_grass", &""] as Array[StringName]
	p.season_textures = {"res://tiles/outside.png": ["", "", "res://tiles/outside_autumn.png", ""]}
	p.encounter_table = &"grass"
	check_eq(ResourceSaver.save(p, path), OK, "Pokémon map properties with every new field save")
	var back: TBw2MapProperties = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as TBw2MapProperties
	check(back != null, "and load")
	if back == null:
		return
	check(back.place_icon != null and back.place_icon.get_size() == Vector2(4, 4), "place icon kept")
	check_eq(back.place_display, TMapProperties.PlaceDisplay.NOT_ON_CONTINUE, "place display kept")
	check_eq(back.weather_fade_time, 0.5, "weather fade kept")
	check(not back.screen_effects and not back.allow_followers, "screen effects and followers kept")
	check(back.sound(&"ledge") is AudioStreamWAV, "sound effects kept")
	check(not back.party_followers and back.dynamax_zone and not back.wild_encounters, "party followers, Dynamax zone and wild encounters kept")
	check_eq(back.evolution_flags, PackedStringArray(["Magnetic"]), "evolution marks kept")
	check_eq(back.battle_environment, TBw2MapProperties.BattleEnvironment.CAVE, "battle environment kept")
	check(not back.seasonal and not back.is_seasonal(), "seasonal kept")
	check_eq(back.encounter_table_for(TBw2MapProperties.Season.SPRING), &"spring_grass", "a season's own encounter table")
	check_eq(back.encounter_table_for(TBw2MapProperties.Season.SUMMER), &"grass", "an empty one falls back to the map's")
	check_eq(back.encounter_table_for(TBw2MapProperties.Season.WINTER), &"grass", "and so does a missing one")
	check_eq((back.season_textures["res://tiles/outside.png"] as Array)[2], "res://tiles/outside_autumn.png", "season textures kept")
	var indoor: TBw2MapProperties = TBw2MapProperties.new()
	indoor.kind = TMapProperties.Kind.INDOOR
	check(not indoor.is_seasonal(), "indoor maps never change with the seasons")
	check_eq(indoor.environment(), TBw2MapProperties.BattleEnvironment.INDOOR, "auto environment: indoor")
	indoor.kind = TMapProperties.Kind.UNDERGROUND
	check_eq(indoor.environment(), TBw2MapProperties.BattleEnvironment.CAVE, "underground is a cave")
	indoor.kind = TMapProperties.Kind.ROUTE
	check_eq(indoor.environment(), TBw2MapProperties.BattleEnvironment.GROUND, "a route is ground")
