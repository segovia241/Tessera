extends TTest

const PLAIN_SCENE: String = "res://addons/tessera_runtime/screens/save/save_screen.tscn"
const MODULE_BOOT: String = "res://addons/tessera_pokebw2/screens/save/tessera_boot.gd"
const MODULE_SCENE: String = "res://addons/tessera_pokebw2/screens/save/bw2_save_screen.tscn"
const HERO_SHEET: String = "res://tests/ui/scene_lib/title_test_sheet.png"

var scratch: String = ""
var saved_directory: String = ""
var results: Array[Variant] = []


func run() -> void:
	scratch = OS.get_environment("HOME").path_join(".cache/tessera_tests/title")
	saved_directory = TSave.directory
	TSave.directory = scratch.path_join("save_screen_saves")
	TSave.delete_slot(0)
	TSettings.user_path = scratch.path_join("save_screen_settings.cfg")
	TGameScreens.close_all()
	TGameBoot.reset()
	TGameBoot.ensure()
	_test_registry()
	await _test_flow(true)
	await _test_pointer(true)
	await _test_error(true)
	await _test_map()
	await _test_details()
	if ResourceLoader.exists(MODULE_BOOT):
		await _test_module()
		await _test_flow(false)
		await _test_pointer(false)
		await _test_error(false)
	TGameScreens.close_all()
	TSave.directory = scratch.path_join("save_screen_saves")
	TSave.delete_slot(0)
	TSave.new_game()
	TSave.directory = saved_directory
	TGameBoot.reset()


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _press(screen: TGameScreen, button: int) -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = TPad.action(button)
	press.pressed = true
	screen._unhandled_input(press)


func _click(at: Vector2) -> void:
	var viewport: SubViewport = TGameScreens.host().viewport
	viewport.notification(Node.NOTIFICATION_VP_MOUSE_ENTER)
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	viewport.push_input(motion, true)
	for pressed: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = at
		click.global_position = at
		viewport.push_input(click, true)


func _click_on(target: Control) -> void:
	target.notification(Control.NOTIFICATION_MOUSE_ENTER)
	_click(target.get_global_rect().get_center())
	if is_instance_valid(target):
		target.notification(Control.NOTIFICATION_MOUSE_EXIT)


func _on_closed(value: Variant) -> void:
	results.append(value)


func _open(plain: bool, screen_args: Dictionary = {}) -> TSaveScreen:
	var screen: TSaveScreen = null
	if plain:
		screen = (load(PLAIN_SCENE) as PackedScene).instantiate() as TSaveScreen
		TGameScreens.push(self, screen, TSaveScreen.SCREEN_ID, screen_args)
	else:
		screen = TGameScreens.open(self, TSaveScreen.SCREEN_ID, screen_args) as TSaveScreen
	if screen != null:
		screen.saving_seconds = 0.05
		screen.done_seconds = 0.0
		screen.closed.connect(_on_closed)
	results.clear()
	await _frames(3)
	return screen


func _until(screen: TSaveScreen, state: TSaveScreen.State) -> void:
	for i: int in 240:
		if not is_instance_valid(screen) or screen.is_closing or screen.state == state:
			return
		await process_frame


func _new_game(player_name: String) -> void:
	TSave.new_game()
	TSave.state().player_name = player_name
	TSave.state().player_sheet = HERO_SHEET
	TSave.state().set_playtime_ms(65 * 60000)


func _test_registry() -> void:
	check(TGameScreens.has(TSaveScreen.SCREEN_ID), "registry: the save screen has a scene")
	var entry: TStartMenu.Entry = TStartMenu.entry(TSaveScreen.SCREEN_ID)
	check(entry != null and entry.order == 80 and entry.screen_id == TSaveScreen.SCREEN_ID and entry.title_key == "SAVE_MENU_TITLE", "registry: the in-game menu has Save at order 80")
	_new_game("Hilda")
	var info: Dictionary = TSaveScreen.current_info()
	var summary: Dictionary = TStateSavePreview.summary_of(info)
	check(summary.get("name") == "Hilda" and int(summary.get("playtime_ms", 0)) >= 65 * 60000, "registry: the game being played previews like a save")
	check_eq((info.get("sections") as Dictionary).size(), TSave.section_ids().size(), "registry: with every registered section")
	check(TSaveScreen.find_map(self) == null, "registry: no map outside a map")


func _test_flow(plain: bool) -> void:
	var tag: String = "flow" if plain else "module flow"
	TSave.delete_slot(0)
	_new_game("Hilda")
	var screen: TSaveScreen = await _open(plain)
	check(screen != null, "%s: the screen opens" % tag)
	if screen == null:
		return
	check_eq(screen.state, TSaveScreen.State.ASK, "%s: it asks first" % tag)
	check_eq(screen.message_label.text, "Would you like to save the game?", "%s: with B2W2's question" % tag)
	check(screen.choices.visible and screen.selected_item() == screen.yes_button, "%s: yes is selected" % tag)
	check_eq(screen.preview_nodes.size(), TSavePreviews.ids().size(), "%s: what will be saved is previewed" % tag)
	var preview: TStateSavePreview = screen.preview_nodes[0] as TStateSavePreview
	check(preview != null and preview.name_label.text == "Hilda" and preview.time_label.text == "1:05", "%s: the player and the play time of the game being played" % tag)
	check(preview != null and Rect2(0, 0, 640, 360).encloses(preview.get_global_rect()), "%s: inside the screen" % tag)
	_press(screen, TPad.DPAD_DOWN)
	check_eq(screen.selected_item(), screen.no_button, "%s: down selects no" % tag)
	_press(screen, TPad.A)
	await _frames(2)
	check(not TGameScreens.any_open() and results == [false], "%s: no closes without saving" % tag)
	check(not TSave.has_save(0), "%s: nothing was written" % tag)
	screen = await _open(plain)
	_press(screen, TPad.B)
	await _frames(2)
	check(not TGameScreens.any_open() and results == [false] and not TSave.has_save(0), "%s: cancel is no" % tag)
	screen = await _open(plain)
	_press(screen, TPad.A)
	check_eq(screen.state, TSaveScreen.State.SAVING, "%s: a first save does not warn" % tag)
	check_eq(screen.message_label.text, "Saving... Don't turn off the power.", "%s: it says it is saving" % tag)
	check(not screen.choices.visible, "%s: with no answers on screen" % tag)
	_press(screen, TPad.B)
	_press(screen, TPad.A)
	check(TGameScreens.top() == screen and screen.state == TSaveScreen.State.SAVING, "%s: buttons do nothing while saving" % tag)
	await _until(screen, TSaveScreen.State.DONE)
	check_eq(screen.state, TSaveScreen.State.DONE, "%s: then it is done" % tag)
	check_eq(screen.message_label.text, "Hilda saved the game.", "%s: and says who saved" % tag)
	check(TSave.has_save(0), "%s: the save exists" % tag)
	check_eq(TStateSavePreview.summary_of(TSave.slot_info(0)).get("name"), "Hilda", "%s: with the player's name in its summary" % tag)
	check(TSave.state().from_save, "%s: the game now belongs to that save" % tag)
	await _frames(20)
	check(TGameScreens.top() == screen, "%s: the result waits for a press when it has no time limit" % tag)
	_press(screen, TPad.A)
	await _frames(2)
	check(not TGameScreens.any_open() and results == [true], "%s: a press closes it with true" % tag)
	screen = await _open(plain)
	_press(screen, TPad.A)
	check_eq(screen.state, TSaveScreen.State.SAVING, "%s: saving the same game again does not warn, as in B2W2" % tag)
	screen.done_seconds = 0.1
	await _until(screen, TSaveScreen.State.DONE)
	await create_timer(0.3).timeout
	check(not TGameScreens.any_open() and results == [true], "%s: the result closes by itself after its time" % tag)
	_new_game("Hilbert")
	screen = await _open(plain)
	_press(screen, TPad.A)
	check_eq(screen.state, TSaveScreen.State.OVERWRITE, "%s: a new game over another save warns" % tag)
	check_eq(screen.message_label.text, "There is already a saved game file. Is it OK to overwrite it?", "%s: with the overwrite question" % tag)
	check(screen.choices.visible and screen.selected_item() == screen.no_button, "%s: no is selected" % tag)
	_press(screen, TPad.A)
	await _frames(2)
	check(not TGameScreens.any_open() and results == [false], "%s: no keeps the old save" % tag)
	check_eq(TStateSavePreview.summary_of(TSave.slot_info(0)).get("name"), "Hilda", "%s: untouched" % tag)
	screen = await _open(plain)
	_press(screen, TPad.A)
	_press(screen, TPad.DPAD_UP)
	check_eq(screen.selected_item(), screen.yes_button, "%s: up selects yes" % tag)
	_press(screen, TPad.A)
	check_eq(screen.state, TSaveScreen.State.SAVING, "%s: yes saves over it" % tag)
	await _until(screen, TSaveScreen.State.DONE)
	check_eq(screen.message_label.text, "Hilbert saved the game.", "%s: the new game is saved" % tag)
	check_eq(TStateSavePreview.summary_of(TSave.slot_info(0)).get("name"), "Hilbert", "%s: in the slot" % tag)
	_press(screen, TPad.B)
	await _frames(2)
	check(not TGameScreens.any_open() and results == [true], "%s: cancel closes the result too" % tag)
	screen = await _open(plain)
	screen.always_ask_overwrite = true
	_press(screen, TPad.A)
	check_eq(screen.state, TSaveScreen.State.OVERWRITE, "%s: always_ask_overwrite warns on every save over a save" % tag)
	TSave.state().player_name = ""
	TLocale.set_locale("es")
	await _frames(2)
	check_eq(screen.message_label.text, "Ya hay una partida guardada. ¿Quieres sobrescribirla?", "%s: the message follows the language" % tag)
	_press(screen, TPad.DPAD_UP)
	_press(screen, TPad.A)
	await _until(screen, TSaveScreen.State.DONE)
	check_eq(screen.message_label.text, "Jugador ha guardado la partida.", "%s: a player without a name is called Player, translated" % tag)
	TLocale.set_locale("en")
	TGameScreens.close_all()
	await _frames(2)


func _test_pointer(plain: bool) -> void:
	var tag: String = "pointer" if plain else "module pointer"
	TSave.delete_slot(0)
	_new_game("Hilda")
	var screen: TSaveScreen = await _open(plain)
	if screen == null:
		return
	_click_on(screen.no_button)
	await _frames(2)
	check(not TGameScreens.any_open() and results == [false], "%s: a click on no closes" % tag)
	screen = await _open(plain)
	_click_on(screen.yes_button)
	check_eq(screen.state, TSaveScreen.State.SAVING, "%s: a click on yes saves" % tag)
	_click(Vector2(320, 100))
	check(TGameScreens.top() == screen, "%s: clicks do nothing while saving" % tag)
	await _until(screen, TSaveScreen.State.DONE)
	check(TSave.has_save(0), "%s: saved" % tag)
	_click(Vector2(320, 100))
	await _frames(2)
	check(not TGameScreens.any_open() and results == [true], "%s: a click anywhere closes the result" % tag)
	_new_game("Hilbert")
	screen = await _open(plain)
	_click_on(screen.yes_button)
	check_eq(screen.state, TSaveScreen.State.OVERWRITE, "%s: the warning shows" % tag)
	await _frames(2)
	_click_on(screen.yes_button)
	check_eq(screen.state, TSaveScreen.State.SAVING, "%s: a click on yes overwrites" % tag)
	await _until(screen, TSaveScreen.State.DONE)
	TGameScreens.close_all()
	await _frames(2)


func _test_error(plain: bool) -> void:
	var tag: String = "error" if plain else "module error"
	var blocker: String = scratch.path_join("save_blocker")
	DirAccess.make_dir_recursive_absolute(scratch)
	var file: FileAccess = FileAccess.open(blocker, FileAccess.WRITE)
	file.store_string("not a folder")
	file.close()
	TSave.directory = blocker.path_join("saves")
	_new_game("Hilda")
	var screen: TSaveScreen = await _open(plain)
	if screen == null:
		return
	_press(screen, TPad.A)
	await _until(screen, TSaveScreen.State.FAILED)
	check_eq(screen.state, TSaveScreen.State.FAILED, "%s: a save that cannot be written fails" % tag)
	check(screen.last_error != OK, "%s: the error is kept (%s)" % [tag, error_string(screen.last_error)])
	check_eq(screen.message_label.text, "Save error.", "%s: with B2W2's message" % tag)
	check(not TSave.state().from_save, "%s: the game does not belong to a save" % tag)
	await _frames(10)
	check(TGameScreens.top() == screen, "%s: the error waits for a press" % tag)
	_press(screen, TPad.A)
	await _frames(2)
	check(not TGameScreens.any_open() and results == [false], "%s: and closes with false" % tag)
	TSave.directory = scratch.path_join("save_screen_saves")
	DirAccess.remove_absolute(blocker)


func _test_map() -> void:
	TSave.delete_slot(0)
	_new_game("Hilda")
	var map: TesseraMap = TesseraMap.new()
	var properties: TMapProperties = TMapProperties.new()
	properties.place_name_key = &"TEST_PLACE"
	map.properties = properties
	map.scene_file_path = "res://tests/ui/scene_lib/title_start_scene.tscn"
	var screen: TSaveScreen = await _open(true, {"map": map})
	if screen == null:
		map.free()
		return
	check(screen.map == map, "map: the map comes from the arguments")
	check_eq(TSave.state().place_key, "TEST_PLACE", "map: its place name is recorded for the preview")
	var preview: TStateSavePreview = screen.preview_nodes[0] as TStateSavePreview
	check(preview != null and preview.place_label.visible and preview.place_label.text == "TEST_PLACE", "map: and shown")
	_press(screen, TPad.A)
	await _until(screen, TSaveScreen.State.DONE)
	check_eq(TStateSavePreview.summary_of(TSave.slot_info(0)).get("place"), "TEST_PLACE", "map: the save's summary has the place")
	TGameScreens.close_all()
	await _frames(2)
	map.free()


func _test_module() -> void:
	check_eq(TGameScreens.scene_path(TSaveScreen.SCREEN_ID), MODULE_SCENE, "module: the module's save screen is the one the id opens")
	TSave.delete_slot(0)
	_new_game("Hilda")
	var screen: TSaveScreen = await _open(false)
	check(screen != null and screen.scene_file_path == MODULE_SCENE, "module: opening by id shows it")
	if screen == null:
		return
	check_eq(screen.get_script(), load("res://addons/tessera_runtime/screens/save/t_save_screen.gd"), "module: it runs the generic save script")
	var font: Font = screen.message_label.get_theme_font(&"font")
	check(font != null and font.resource_path.contains("/tessera_pokebw2/fonts/"), "module: the message uses a module font (%s)" % (font.resource_path if font != null else ""))
	check_eq(screen.preview_nodes.size(), 2, "module: the game state and the party are previewed")
	TGameScreens.close_all()
	await _frames(2)


func _detail_screen(labels: Dictionary[String, Label], preview: TStateSavePreview) -> TSaveScreen:
	var screen: TSaveScreen = (load(PLAIN_SCENE) as PackedScene).instantiate() as TSaveScreen
	for key: String in ["date", "clock", "place", "play_time", "last_date", "last_clock", "yes", "yes_selected", "no"]:
		var label: Label = Label.new()
		screen.add_child(label)
		labels[key] = label
	var group: Control = Control.new()
	screen.add_child(group)
	screen.date_label = labels["date"]
	screen.clock_label = labels["clock"]
	screen.place_label = labels["place"]
	screen.play_time_label = labels["play_time"]
	screen.last_saved_group = group
	screen.last_saved_date_label = labels["last_date"]
	screen.last_saved_clock_label = labels["last_clock"]
	screen.yes_labels = [labels["yes"], labels["yes_selected"]] as Array[Label]
	screen.no_labels = [labels["no"]] as Array[Label]
	screen.ask_yes_key = "SAVE_YES"
	screen.ask_no_key = "SAVE_NO"
	screen.overwrite_yes_key = "SAVE_OVERWRITE_YES_TEST"
	preview.name_label = Label.new()
	preview.add_child(preview.name_label)
	screen.add_child(preview)
	screen.save_previews = [preview] as Array[Node]
	screen.previews = null
	TGameScreens.push(self, screen, TSaveScreen.SCREEN_ID)
	screen.saving_seconds = 0.05
	screen.done_seconds = 0.0
	screen.closed.connect(_on_closed)
	results.clear()
	await _frames(3)
	return screen


func _test_details() -> void:
	TSave.delete_slot(0)
	_new_game("Hilda")
	var labels: Dictionary[String, Label] = {}
	var preview: TStateSavePreview = TStateSavePreview.new()
	TSave.state().place_key = "TEST_PLACE"
	var screen: TSaveScreen = await _detail_screen(labels, preview)
	var now: int = int(Time.get_unix_time_from_system())
	var bias: int = int(Time.get_time_zone_from_system().get("bias", 0))
	var local: Dictionary = Time.get_datetime_dict_from_unix_time(now + bias * 60)
	check_eq(labels["date"].text, "%02d/%02d/%d" % [int(local["month"]), int(local["day"]), int(local["year"])], "details: today's date in the player's time zone")
	check(labels["clock"].text == "%02d:%02d" % [int(local["hour"]), int(local["minute"])] or labels["clock"].text.length() == 5, "details: the time of day as HH:MM (%s)" % labels["clock"].text)
	check_eq(labels["play_time"].text, "1:05", "details: the play time")
	check(labels["place"].visible and labels["place"].text == "TEST_PLACE", "details: the place the player is in")
	check_eq(preview.name_label.text, "Hilda", "details: save_previews are shown the game being played")
	check(screen.preview_nodes.is_empty(), "details: without previews no registered preview is added")
	check(not screen.last_saved_group.visible, "details: no last save on a first save")
	check(labels["yes"].text == "SAVE_YES" and labels["yes_selected"].text == "SAVE_YES" and labels["no"].text == "SAVE_NO", "details: the answers of the question on every label")
	_press(screen, TPad.A)
	await _until(screen, TSaveScreen.State.DONE)
	check(screen.last_saved_group.visible and labels["last_date"].text == labels["date"].text, "details: after saving, the last save is now (%s %s)" % [labels["last_date"].text, labels["last_clock"].text])
	_press(screen, TPad.A)
	await _frames(2)
	_new_game("Hilbert")
	TSave.state().place_key = ""
	labels.clear()
	preview = TStateSavePreview.new()
	screen = await _detail_screen(labels, preview)
	check(screen.last_saved_group.visible and labels["last_date"].text == TSaveScreen.date_text(int(TSave.slot_info(0).get(TSave.KEY_SAVED_AT, 0)), "SAVE_DATE"), "details: an existing save shows its date")
	check(not labels["place"].visible, "details: no place, no place label")
	_press(screen, TPad.A)
	check_eq(screen.state, TSaveScreen.State.OVERWRITE, "details: the overwrite warning")
	check(labels["yes"].text == "SAVE_OVERWRITE_YES_TEST" and labels["no"].text == "SAVE_NO", "details: the warning's own yes, the question's no when it has none")
	check_eq(TSaveScreen.date_text(0, "SAVE_CLOCK").length(), 5, "details: date_text formats a time")
	TLocale.set_locale("es")
	check_eq(TSaveScreen.date_text(86400 * 40 - bias * 60, "SAVE_DATE"), "10/02/1970", "details: the Spanish date puts the day first")
	TLocale.set_locale("en")
	TGameScreens.close_all()
	await _frames(2)
