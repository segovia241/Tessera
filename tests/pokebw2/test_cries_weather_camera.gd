extends TTest

const MAP: String = "res://tests/fixtures/pokebw2_maps/maps/test_map.tscn"
const SCRIPT_PATH: String = "test://cutscene"


func run() -> void:
	time_limit = 120.0
	TGameBoot.ensure()
	TSave.new_game()
	_test_cries()
	change_scene_to_file(MAP)
	await _frames(20)
	var map: TesseraMap = current_scene as TesseraMap
	if map == null:
		check(false, "map: the test map loads")
		return
	TGameScreens.close_all()
	await _test_weather(map)
	await _test_camera(map)
	await _test_emote(map)


func _test_cries() -> void:
	check(TBw2Cries.path("Pikachu").ends_with("pikachu.ogg"), "cries: Pikachu has one")
	check_eq(TBw2Cries.path("Pikachu-Alola"), TBw2Cries.path("Pikachu"), "cries: a form uses its base species'")
	check_eq(TBw2Cries.path("Notamon"), "", "cries: none for an unknown species")
	check_eq(TBw2Cries.species_of("SPECIES_MR_MIME"), "MR MIME", "cries: SPECIES_X names")
	check(TBw2Cries.path(TBw2Cries.species_of("SPECIES_TEPIG")) != "", "cries: and finds its cry")
	check_eq(TBw2Cries.species_of("25"), "Pikachu", "cries: a dex number")
	check(TBw2Cries.play("Pikachu", TBw2Cries.MODE_FAINT) and TBw2Cries.is_playing(), "cries: it plays")
	var player: AudioStreamPlayer = root.get_node(TBw2Cries.PLAYER_NAME) as AudioStreamPlayer
	check(is_equal_approx(player.pitch_scale, TBw2Cries.FAINT_PITCH) and player.bus == TAudio.VOICE, "cries: the faint mode is lower, on the Voice bus")
	TBw2Cries.play("Pikachu", TBw2Cries.MODE_FAINT, 0.84375)
	check(is_equal_approx(player.pitch_scale, 0.84375), "cries: a speed given (pokebw2's faint, -5120 of 32768) wins over the mode")
	var presenter: TBattlePresenter = TBattlePresenter.new()
	check(is_equal_approx(presenter.faint_cry_speed, 0.84375) and presenter.faint_after_cry, "cries: in battle a fainting Pokémon cries at pokebw2's speed before it falls")
	presenter.free()
	check(not TScript.is_stub("playmoncry") and not TScript.is_stub("waitmoncry"), "cries: playmoncry and waitmoncry are real")


func _test_weather(map: TesseraMap) -> void:
	map.properties.weather = TMapProperties.Weather.RAIN
	TWeather.on_map_entered(map, 0)
	await _frames(2)
	check_eq(TWeather.current(map), TMapProperties.Weather.RAIN, "weather: the map's own when it starts")
	var view: TWeatherView = TWeather.view_of(map)
	check(view != null and view.particles.size() > 0 and view.strength >= 1.0, "weather: rain falls at once")
	await _run(map, "script Main {\n\tsetweather(WEATHER_SNOW)\n\tdoweather\n}\n")
	for i: int in 200:
		await process_frame
	check(TWeather.current(map) == TMapProperties.Weather.SNOW and view.strength >= 1.0, "weather: setweather and doweather fade to snow")
	await _run(map, "script Main {\n\tsetweather(WEATHER_RAIN_THUNDERSTORM)\n\tdoweather\n}\n")
	for i: int in 200:
		await process_frame
	check_eq(TWeather.current(map), TMapProperties.Weather.THUNDERSTORM, "weather: pokeemerald's names too")
	await _run(map, "script Main {\n\tresetweather\n\tdoweather\n}\n")
	for i: int in 200:
		await process_frame
	check_eq(TWeather.current(map), TMapProperties.Weather.RAIN, "weather: resetweather brings the map's back")
	await _test_debug_weather(map)
	map.properties.weather = TMapProperties.Weather.NONE
	TWeather.on_map_entered(map, 0)


## The debug menu's Weather entry: from the map's own through `DEBUG_CYCLE` and back.
func _test_debug_weather(map: TesseraMap) -> void:
	check(TDebugMenu.entry(&"weather") != null, "weather: the debug entry is registered")
	check_eq(TWeather.debug_status(), "rain", "weather: the debug entry names the weather now")
	TWeather.debug_cycle()
	await _frames(200)
	check_eq(TWeather.current(map), TMapProperties.Weather.DOWNPOUR, "weather: the debug entry goes to the next weather")
	for i: int in TWeather.DEBUG_CYCLE.size() - 2:
		TWeather.debug_cycle()
	check_eq(TWeather.heading(map), TWeather.DEBUG_CYCLE[TWeather.DEBUG_CYCLE.size() - 1], "weather: the debug entry goes through every weather, also while one fades")
	TWeather.debug_cycle()
	await _frames(200)
	check_eq(TWeather.current(map), TMapProperties.Weather.RAIN, "weather: after the last, the map's own again")


func _test_camera(map: TesseraMap) -> void:
	var player: TesseraPlayer = map.get_players()[0]
	var start: Vector2 = player.camera.get_screen_center_position()
	await _run(map, "script Main {\n\tcamerafree\n\tcameramoveby(4, 0, 8)\n\tcamerawait\n}\n")
	var camera: TCutsceneCamera = TCutsceneCamera.of(map)
	check(camera != null and camera.is_current() and not player.camera.is_current(), "camera: camerafree takes the view off the player")
	if camera != null:
		check(absf(camera.global_position.x - start.x - 4 * map.get_tile_size()) < 1.0 and not camera.moving, "camera: cameramoveby glides 4 cells and camerawait waits for it")
	await _run(map, "script Main {\n\tcamerashake(3, 20)\n\tcamerareturn(8)\n\tcamerawait\n}\n")
	await _frames(3)
	check(TCutsceneCamera.of(map) == null and player.camera.is_current(), "camera: camerareturn gives the view back to the player")
	await _run(map, "script Main {\n\tspecial(SpawnCameraObject)\n}\n")
	check(TCutsceneCamera.of(map) != null, "camera: SpawnCameraObject frees it")
	await _run(map, "script Main {\n\tspecial(RemoveCameraObject)\n}\n")
	await _frames(1)
	check(TCutsceneCamera.of(map) == null, "camera: RemoveCameraObject gives it back")


func _test_emote(map: TesseraMap) -> void:
	await _run(map, "script Main {\n\temote(Breeder, EMOTE_HEART)\n}\n", 4)
	var npc: Node = map.get_node("Breeder")
	var shown: Array[Node] = npc.find_children("*", "TBw2WildEmote", false, false)
	check(shown.size() == 1 and (shown[0] as TBw2WildEmote).balloon == TBw2WildEmote.HEART, "emote: a heart over the character")


## Runs a script on the map and waits (up to `limit` seconds, `frames` when given) for it to end.
func _run(map: TesseraMap, source: String, frames: int = -1) -> void:
	TScript.register_program(SCRIPT_PATH, source)
	var ctx: TScriptContext = TScript.run(map, SCRIPT_PATH, "Main")
	var waited: int = 0
	while ctx != null and not ctx.done and waited < 600 and (frames < 0 or waited < frames):
		await process_frame
		waited += 1
	if ctx != null and not ctx.error.is_empty():
		check(false, "script error: " + ctx.error)


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame
