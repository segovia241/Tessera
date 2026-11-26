extends SceneTree
## Shows the title, the title menu and the save screen through the shared `TesseraScreenHost` and
## saves a PNG of each state (needs a display):
## godot --path . --resolution 1280x720 -s res://tests/ui/scene_lib/capture_title.gd -- <output folder> [times]
## `title_<seconds>.png` are moments of the intro and the title the id `title` opens (the module's
## Emerald title when it is in the build), at the seconds given as extra arguments (a default list
## otherwise); `plain_*.png` the runtime's own scenes. Saves go to a scratch folder.

const PLAIN_TITLE: String = "res://addons/tessera_runtime/screens/title/title_screen.tscn"
const PLAIN_MENU: String = "res://addons/tessera_runtime/screens/title_menu/title_menu_screen.tscn"
const PLAIN_SAVE: String = "res://addons/tessera_runtime/screens/save/save_screen.tscn"
const HERO_SHEET: String = "res://templates/pokebw2/assets/bw2/characters/rosa.png"
const INTRO_TIMES: Array[float] = [0.5, 2.5, 5.0, 7.0, 9.0, 11.0, 13.0, 15.0, 17.0, 19.0, 21.0, 23.0, 25.0, 27.0, 29.0, 31.0, 33.0, 35.0, 37.0]
const TITLE_TIMES: Array[float] = [0.2, 0.8, 1.6, 2.4]
const ENTER_PARTS: Array[float] = [0.1, 0.15, 0.3, 0.32, 0.35, 0.6, 0.75, 0.9]

var out: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var scratch: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/title")
	out = args[0] if not args.is_empty() else scratch.path_join("shots")
	var times: Array[float] = []
	for i: int in range(1, args.size()):
		times.append(float(args[i]))
	if times.is_empty():
		times = INTRO_TIMES
	DirAccess.make_dir_recursive_absolute(out)
	TLocale.user_path = scratch.path_join("capture_locale.cfg")
	TSettings.user_path = scratch.path_join("capture_settings.cfg")
	TSave.directory = scratch.path_join("capture_saves")
	TLocale.set_locale("en")
	TGameBoot.ensure()
	TSave.delete_slot(0)
	TSave.new_game()
	await _title("title", TGameScreens.open(self, TTitleScreen.SCREEN_ID) as TTitleScreen, times)
	if TGameScreens.scene_path(TTitleScreen.SCREEN_ID) != PLAIN_TITLE:
		var plain_title: TTitleScreen = (load(PLAIN_TITLE) as PackedScene).instantiate() as TTitleScreen
		TGameScreens.push(self, plain_title, TTitleScreen.SCREEN_ID)
		await _title("plain_title", plain_title, [0.5, 2.0])
	await _menu("menu", "")
	if TGameScreens.scene_path(TTitleMenu.SCREEN_ID) != PLAIN_MENU:
		await _menu("plain_menu", PLAIN_MENU)
	await _save("save", "")
	if TGameScreens.scene_path(TSaveScreen.SCREEN_ID) != PLAIN_SAVE:
		await _save("plain_save", PLAIN_SAVE)
	TGameScreens.close_all()
	TSave.delete_slot(0)
	TSave.new_game()
	quit()


func _title(prefix: String, screen: TTitleScreen, times: Array[float]) -> void:
	if screen == null:
		return
	await _frames(2)
	var player: AnimationPlayer = screen.animations
	for at: float in times:
		screen.play_intro()
		player.seek(at, true)
		player.pause()
		await _shot("%s_intro_%05.1f" % [prefix, at])
	for part: float in ENTER_PARTS:
		screen.show_title()
		await _frames(1)
		var enter_length: float = player.current_animation_length if player.is_playing() else 0.0
		if enter_length <= 0.0:
			break
		player.seek(enter_length * part, true)
		player.pause()
		await _shot("%s_enter_%03d" % [prefix, int(part * 100)])
	for at: float in TITLE_TIMES:
		screen.loop_title()
		player.seek(at, true)
		player.pause()
		await _shot("%s_title_%03.1f" % [prefix, at])
	screen.close()
	await _frames(2)


func _open(id: StringName, scene: String) -> TGameScreen:
	if scene.is_empty():
		return TGameScreens.open(self, id)
	var screen: TGameScreen = (load(scene) as PackedScene).instantiate() as TGameScreen
	TGameScreens.push(self, screen, id)
	return screen


func _playing(player_name: String) -> void:
	TSave.new_game()
	TSave.state().player_name = player_name
	TSave.state().player_sheet = HERO_SHEET
	TSave.state().place_key = "TITLE_GAME_NAME"
	TSave.state().set_playtime_ms((12 * 60 + 34) * 60000)
	var party_class: Variant = _global_class(&"TParty")
	if party_class != null:
		var party: Object = (party_class as GDScript).call(&"current")
		var pokemon_class: GDScript = _global_class(&"TPokemon") as GDScript
		for species: String in ["Snivy", "Pikachu", "Zorua", "Charizard", "Lucario", "Kyogre"]:
			party.call(&"add", pokemon_class.call(&"create", species, 12))


func _global_class(class_id: StringName) -> Variant:
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		if entry.get("class") == class_id:
			return load(str(entry.get("path")))
	return null


func _menu(prefix: String, scene: String) -> void:
	TSave.delete_slot(0)
	TSave.new_game()
	var menu: TTitleMenuScreen = _open(TTitleMenu.SCREEN_ID, scene) as TTitleMenuScreen
	await _shot(prefix + "_empty")
	menu.close()
	await _frames(2)
	_playing("Hilda")
	TSave.save_slot(0)
	TSave.new_game()
	menu = _open(TTitleMenu.SCREEN_ID, scene) as TTitleMenuScreen
	await _shot(prefix + "_save")
	menu.select(1)
	await _shot(prefix + "_new_game")
	menu.ask_new_game()
	await _shot(prefix + "_warning")
	TLocale.set_locale("es")
	await _shot(prefix + "_warning_es")
	TLocale.set_locale("en")
	menu.close_warning()
	menu.close()
	await _frames(2)


func _save(prefix: String, scene: String) -> void:
	TSave.delete_slot(0)
	_playing("Hilda")
	var screen: TSaveScreen = _open(TSaveScreen.SCREEN_ID, scene) as TSaveScreen
	screen.done_seconds = 0.0
	await _shot(prefix + "_ask")
	screen.answer(true)
	await _shot(prefix + "_saving")
	for i: int in 120:
		if screen.state == TSaveScreen.State.DONE:
			break
		await process_frame
	await _shot(prefix + "_done")
	screen.finish()
	await _frames(2)
	_playing("Hilbert")
	screen = _open(TSaveScreen.SCREEN_ID, scene) as TSaveScreen
	screen.answer(true)
	await _shot(prefix + "_overwrite")
	screen.close()
	await _frames(2)


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _shot(name: String) -> void:
	await _frames(6)
	var host: TesseraScreenHost = TGameScreens.host()
	RenderingServer.force_draw()
	var image: Image = root.get_texture().get_image()
	if image == null or image.is_invisible():
		image = host.viewport.get_texture().get_image()
		var shown: Vector2i = Vector2i(host.content_rect().size)
		image.resize(shown.x, shown.y, Image.INTERPOLATE_NEAREST)
	image.save_png(out.path_join(name + ".png"))
	print("saved ", name)
