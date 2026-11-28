extends SceneTree
## godot --path . --resolution 1280x720 -s res://tests/ui/scene_lib/capture_weather.gd -- <output folder>

const MAP: String = "res://tests/fixtures/pokebw2_maps/maps/test_map.tscn"
const SHOWN: Array[int] = [TMapProperties.Weather.RAIN, TMapProperties.Weather.THUNDERSTORM, TMapProperties.Weather.SNOW,
	TMapProperties.Weather.FOG, TMapProperties.Weather.SANDSTORM, TMapProperties.Weather.HARSH_SUN]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else OS.get_environment("HOME").path_join(".cache/tessera_tests/weather_shots")
	DirAccess.make_dir_recursive_absolute(out_dir)
	TGameBoot.ensure()
	TSave.new_game()
	change_scene_to_file(MAP)
	for i: int in 30:
		await process_frame
	TGameScreens.close_all()
	var map: TesseraMap = current_scene as TesseraMap
	for i: int in 60:
		await process_frame
	for weather: int in SHOWN:
		TWeather.show_on(map, weather, true)
		var view: TWeatherView = TWeather.view_of(map)
		for i: int in 40:
			await process_frame
		if weather == TMapProperties.Weather.THUNDERSTORM:
			view._flash = TWeatherView.FLASH_TIME * 0.5
		RenderingServer.force_draw()
		root.get_texture().get_image().save_png(out_dir.path_join("weather_%02d.png" % weather))
	TWeather.show_on(map, TMapProperties.Weather.NONE, true)
	TScript.register_program("capture://cutscene", "script Main {\n\tcamerafree\n\tcameramoveby(5, -2, 6)\n\tcamerawait\n\temote(Breeder, EMOTE_HEART)\n}\n")
	TScript.run(map, "capture://cutscene", "Main")
	var nurse: Node = map.get_node("Breeder")
	for i: int in 400:
		await process_frame
		if not nurse.find_children("*", "TBw2WildEmote", false, false).is_empty():
			break
	for i: int in 8:
		await process_frame
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png(out_dir.path_join("camera.png"))
	quit()
