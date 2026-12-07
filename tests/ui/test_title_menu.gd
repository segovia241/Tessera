extends TTest

const PLAIN_SCENE: String = "res://addons/tessera_runtime/screens/title_menu/title_menu_screen.tscn"
const PLAIN_PREVIEW: String = "res://addons/tessera_runtime/screens/title_menu/state_save_preview.tscn"
const MODULE_BOOT: String = "res://addons/tessera_pokebw2/screens/title_menu/tessera_boot.gd"
const MODULE_SCENE: String = "res://addons/tessera_pokebw2/screens/title_menu/bw2_title_menu_screen.tscn"
const MODULE_PREVIEW: String = "res://addons/tessera_pokebw2/screens/title_menu/bw2_state_save_preview.tscn"
const START_SCENE: String = "res://tests/ui/scene_lib/title_start_scene.tscn"
const HERO_SHEET: String = "res://tests/ui/scene_lib/title_test_sheet.png"
const STORY_FLAG: StringName = &"test_story"
const KURONIA_SCENE: String = "res://addons/tessera_kuronia/screens/title_night/kuronia_night_title_menu.tscn"

static var extra_runs: int = 0
static var extra_visible: bool = true

var scratch: String = ""
var saved_directory: String = ""
var saved_start: Variant = null


static func run_extra(_menu: TTitleMenuScreen) -> void:
	extra_runs += 1


static func is_extra_visible() -> bool:
	return extra_visible


static func yes() -> bool:
	return true


func run() -> void:
	scratch = OS.get_environment("HOME").path_join(".cache/tessera_tests/title")
	saved_directory = TSave.directory
	saved_start = ProjectSettings.get_setting(TTitleMenu.START_SETTING, null)
	TSave.directory = scratch.path_join("menu_saves")
	TSave.delete_slot(0)
	TSettings.user_path = scratch.path_join("menu_settings.cfg")
	TGameScreens.close_all()
	TGameBoot.reset()
	TTitleMenu.clear()
	TGameBoot.ensure()
	TSave.new_game()
	_test_registry()
	_test_preview_model()
	await _test_without_save(true)
	await _test_with_save(true)
	await _test_pointer(true)
	await _test_extra_entries()
	await _test_start_targets()
	if ResourceLoader.exists(MODULE_BOOT):
		await _test_module()
		await _test_without_save(false)
		await _test_with_save(false)
		await _test_pointer(false)
	if ResourceLoader.exists(KURONIA_SCENE):
		await _test_kuronia_sounds()
	TGameScreens.close_all()
	TSave.delete_slot(0)
	TSave.new_game()
	ProjectSettings.set_setting(TTitleMenu.START_SETTING, saved_start)
	TSave.directory = saved_directory
	TGameBoot.reset()


## Waits until the loading screen Continue and New Game open has closed, and a few frames more.
func _until_loaded() -> void:
	for i: int in 600:
		await process_frame
		if not TGameScreens.is_open(TGameLoading.SCREEN_ID):
			break
	await _frames(3)


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _press(screen: TGameScreen, button: int) -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = TPad.action(button)
	press.pressed = true
	screen._unhandled_input(press)


func _click_on(target: Control) -> void:
	target.notification(Control.NOTIFICATION_MOUSE_ENTER)
	var at: Vector2 = target.get_global_rect().get_center()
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
	if is_instance_valid(target):
		target.notification(Control.NOTIFICATION_MOUSE_EXIT)


func _open(plain: bool) -> TTitleMenuScreen:
	var screen: TTitleMenuScreen = null
	if plain:
		screen = (load(PLAIN_SCENE) as PackedScene).instantiate() as TTitleMenuScreen
		TGameScreens.push(self, screen, TTitleMenu.SCREEN_ID)
	else:
		screen = TGameScreens.open(self, TTitleMenu.SCREEN_ID) as TTitleMenuScreen
	await _frames(3)
	return screen


func _ids(screen: TTitleMenuScreen) -> Array[StringName]:
	var ids: Array[StringName] = []
	for row: TTitleMenuRow in screen.menu_rows:
		ids.append(row.entry.id)
	return ids


func _write_save() -> void:
	TSave.new_game()
	var state: TGameState = TSave.state()
	state.player_name = "Rosa"
	state.player_sheet = HERO_SHEET
	state.place_key = "Aspertia City"
	state.map_path = START_SCENE
	state.set_playtime_ms((12 * 60 + 34) * 60000)
	state.set_flag(STORY_FLAG)
	check_eq(TSave.save_slot(0), OK, "save: the test save is written")
	TSave.new_game()


func _scene_name() -> String:
	return String(current_scene.name) if current_scene != null else ""


func _leave_scene() -> void:
	if current_scene != null:
		current_scene.queue_free()
		current_scene = null
	await _frames(2)


func _test_registry() -> void:
	check(TGameScreens.has(TTitleMenu.SCREEN_ID), "registry: the title menu has a scene")
	var entries: Array[TTitleMenu.Entry] = TTitleMenu.entries(false)
	var ids: Array[StringName] = []
	for item: TTitleMenu.Entry in entries:
		ids.append(item.id)
	check(ids.find(TTitleMenu.CONTINUE) == 0 and ids.find(TTitleMenu.NEW_GAME) == 1 and ids[ids.size() - 1] == TTitleMenu.OPTIONS, "registry: Continue, New Game ... Options (%s)" % str(ids))
	check(not TTitleMenu.entry(TTitleMenu.CONTINUE).is_visible(), "registry: Continue is hidden without a save")
	check_eq(TTitleMenu.entry(TTitleMenu.OPTIONS).screen_id, &"options", "registry: Options opens the options screen")
	check_eq(TSavePreviews.ids()[0], TStateSavePreview.PREVIEW_ID, "registry: the game state preview comes first")
	check(TTitleMenu.is_scene("res://a.tscn") and TTitleMenu.is_scene("uid://abc") and not TTitleMenu.is_scene("gender_select"), "registry: a start target is a scene or a screen id")
	check(not TTitleMenu.can_start("") and not TTitleMenu.can_start("res://missing.tscn") and not TTitleMenu.can_start("test.missing"), "registry: a missing start cannot start")
	check(TTitleMenu.can_start(START_SCENE) and TTitleMenu.can_start("options"), "registry: an existing scene or screen can")


func _test_preview_model() -> void:
	check_eq(TStateSavePreview.time_text(0), "0:00", "preview: no time")
	check_eq(TStateSavePreview.time_text((12 * 60 + 34) * 60000 + 59999), "12:34", "preview: hours and minutes")
	check_eq(TStateSavePreview.time_text(TGameState.PLAYTIME_MAX_MS), "999:59", "preview: the longest time")
	check(TStateSavePreview.standing_frame("") == null and TStateSavePreview.standing_frame("res://missing.png") == null, "preview: no picture without a sheet")
	var frame: AtlasTexture = TStateSavePreview.standing_frame(HERO_SHEET) as AtlasTexture
	check(frame != null and frame.region == Rect2(0, 0, 16, 16), "preview: the picture is the standing frame of the sheet")
	check(TStateSavePreview.summary_of({}).is_empty(), "preview: no summary in an empty slot")
	var state: TGameState = TSave.state()
	state.player_name = "Nate"
	state.player_sheet = HERO_SHEET
	state.place_key = "Floccesy Town"
	var summary: Dictionary = state.summary()
	check(summary.get("name") == "Nate" and summary.get("sheet") == HERO_SHEET and summary.get("place") == "Floccesy Town", "preview: the state's summary carries name, sheet and place")
	var data: Dictionary = state.write()
	state.reset()
	check(state.player_name == "" and state.player_sheet == "" and state.place_key == "" and not state.from_save, "preview: a new game clears them")
	state.read(data)
	check(state.player_name == "Nate" and state.player_sheet == HERO_SHEET and state.place_key == "Floccesy Town" and state.from_save, "preview: and a load restores them")
	state.reset()
	var preview: TStateSavePreview = (load(PLAIN_PREVIEW) as PackedScene).instantiate() as TStateSavePreview
	root.add_child(preview)
	preview.show_save({"sections": {TGameState.ID: {"name": "Nate", "sheet": HERO_SHEET, "place": "Floccesy Town", "playtime_ms": 3723000}}})
	check_eq(preview.name_label.text, "Nate", "preview: shows the name")
	check(preview.place_label.visible and preview.place_label.text == "Floccesy Town", "preview: shows the place")
	check_eq(preview.time_label.text, "1:02", "preview: shows the play time")
	check(preview.picture.texture != null, "preview: shows the player's sprite")
	preview.show_save({"sections": {String(TGameState.ID): {"playtime_ms": 0}}})
	check_eq(preview.name_label.text, "SAVE_PREVIEW_UNNAMED", "preview: a save without a name shows the default one")
	check(not preview.place_label.visible and preview.picture.texture == null, "preview: and no place or sprite")
	preview.queue_free()


func _test_without_save(plain: bool) -> void:
	var tag: String = "no save" if plain else "module, no save"
	TSave.delete_slot(0)
	TSave.new_game()
	ProjectSettings.set_setting(TTitleMenu.START_SETTING, "")
	var screen: TTitleMenuScreen = await _open(plain)
	check(screen != null, "%s: the menu opens" % tag)
	if screen == null:
		return
	var ids: Array[StringName] = _ids(screen)
	check(not ids.has(TTitleMenu.CONTINUE) and ids[0] == TTitleMenu.NEW_GAME and ids.has(TTitleMenu.OPTIONS), "%s: New Game and Options, no Continue (%s)" % [tag, str(ids)])
	check(screen.preview_nodes.is_empty(), "%s: nothing is previewed" % tag)
	check(screen.preview_panel == null or not screen.preview_panel.visible, "%s: the preview panel is hidden" % tag)
	check_eq(screen.selected, 0, "%s: New Game is selected" % tag)
	check(screen.menu_rows[0].is_selected, "%s: its row shows it" % tag)
	_press(screen, TPad.A)
	check_eq(screen.message_label.text, "TITLE_MENU_NO_START", "%s: New Game without a start says so" % tag)
	check(TGameScreens.top() == screen, "%s: and stays on the menu" % tag)
	_press(screen, TPad.DPAD_DOWN)
	check_eq(screen.selected_item(), screen.row_of(TTitleMenu.OPTIONS) if ids.size() == 2 else screen.menu_rows[1], "%s: down moves the selection" % tag)
	screen.select_item(screen.row_of(TTitleMenu.OPTIONS))
	check(screen.row_of(TTitleMenu.OPTIONS).is_selected and not screen.menu_rows[0].is_selected, "%s: the selected row follows" % tag)
	_press(screen, TPad.A)
	await _frames(2)
	var options: TGameScreen = TGameScreens.top()
	check(options != null and options.screen_id == &"options", "%s: Options opens the options screen" % tag)
	if options != null and options != screen:
		options.close()
	await _frames(2)
	check(TGameScreens.top() == screen and screen.selected_item() == screen.row_of(TTitleMenu.OPTIONS), "%s: closing it comes back to the menu on Options" % tag)
	TSave.state().set_flag(STORY_FLAG)
	ProjectSettings.set_setting(TTitleMenu.START_SETTING, START_SCENE)
	screen.select_item(screen.row_of(TTitleMenu.NEW_GAME))
	_press(screen, TPad.A)
	check(not screen.warning_open, "%s: without a save New Game does not ask" % tag)
	await _until_loaded()
	check(not TGameScreens.any_open(), "%s: New Game closes the screens" % tag)
	check_eq(_scene_name(), "TitleTestStart", "%s: and goes to the project's start scene" % tag)
	check(not TSave.state().flag(STORY_FLAG), "%s: with the game reset" % tag)
	await _leave_scene()
	var under: TGameScreen = TGameScreen.new()
	TGameScreens.push(self, under, &"test.title")
	screen = await _open(plain)
	_press(screen, TPad.B)
	await _frames(2)
	check(TGameScreens.top() == under, "%s: cancel goes back to the screen under it (the title)" % tag)
	TGameScreens.close_all()
	await _frames(2)


func _test_with_save(plain: bool) -> void:
	var tag: String = "save" if plain else "module, save"
	_write_save()
	ProjectSettings.set_setting(TTitleMenu.START_SETTING, START_SCENE)
	var screen: TTitleMenuScreen = await _open(plain)
	if screen == null:
		return
	var ids: Array[StringName] = _ids(screen)
	check(ids[0] == TTitleMenu.CONTINUE and ids[1] == TTitleMenu.NEW_GAME, "%s: Continue comes first (%s)" % [tag, str(ids)])
	check_eq(screen.selected_item(), screen.row_of(TTitleMenu.CONTINUE), "%s: Continue is selected" % tag)
	check_eq(screen.preview_nodes.size(), TSavePreviews.ids().size(), "%s: every registered preview is shown" % tag)
	var preview: TStateSavePreview = screen.preview_nodes[0] as TStateSavePreview if not screen.preview_nodes.is_empty() else null
	check(preview != null, "%s: the first preview is the game state's" % tag)
	if preview != null:
		check(preview.is_visible_in_tree(), "%s: it is on screen" % tag)
		check_eq(preview.name_label.text, "Rosa", "%s: it shows the player's name" % tag)
		check_eq(preview.time_label.text, "12:34", "%s: the play time" % tag)
		check(preview.place_label.text == "Aspertia City" and preview.place_label.visible, "%s: the place" % tag)
		check(preview.picture.texture != null, "%s: and the player's sprite" % tag)
		check(Rect2(0, 0, 640, 360).encloses(preview.get_global_rect()), "%s: inside the screen (%s)" % [tag, preview.get_global_rect()])
	for row: TTitleMenuRow in screen.menu_rows:
		check(Rect2(0, 0, 640, 360).encloses(row.get_global_rect()), "%s: the row %s is inside the screen (%s)" % [tag, row.entry.id, row.get_global_rect()])
	_check_preview_scenes(screen, tag)
	_press(screen, TPad.DPAD_DOWN)
	check_eq(screen.selected_item(), screen.row_of(TTitleMenu.NEW_GAME), "%s: down goes to New Game" % tag)
	TSave.state().set_var(&"test_marker", 7)
	_press(screen, TPad.A)
	check(screen.warning_open and screen.warning.visible, "%s: New Game over a save asks first" % tag)
	check_eq(screen.selected_item(), screen.warning_back_button, "%s: with going back selected" % tag)
	_press(screen, TPad.B)
	check(not screen.warning_open and not screen.warning.visible, "%s: cancel leaves the warning" % tag)
	check(TGameScreens.top() == screen and screen.selected_item() == screen.row_of(TTitleMenu.NEW_GAME), "%s: back on New Game" % tag)
	check_eq(TSave.state().get_var(&"test_marker"), 7, "%s: nothing was reset" % tag)
	_press(screen, TPad.A)
	_press(screen, TPad.A)
	check(not screen.warning_open and TGameScreens.top() == screen, "%s: interact on going back leaves the warning too" % tag)
	_press(screen, TPad.A)
	_press(screen, TPad.DPAD_UP)
	check_eq(screen.selected_item(), screen.warning_confirm_button, "%s: up selects beginning the adventure" % tag)
	_press(screen, TPad.A)
	await _until_loaded()
	check(not TGameScreens.any_open() and _scene_name() == "TitleTestStart", "%s: confirming starts the new game" % tag)
	check_eq(TSave.state().get_var(&"test_marker"), 0, "%s: with the game reset" % tag)
	check(TSave.has_save(0), "%s: the save stays until the new game is saved" % tag)
	await _leave_scene()
	screen = await _open(plain)
	check_eq(screen.selected_item(), screen.row_of(TTitleMenu.CONTINUE), "%s: Continue is selected again" % tag)
	_press(screen, TPad.A)
	await _until_loaded()
	check(not TGameScreens.any_open(), "%s: Continue closes the screens" % tag)
	check_eq(_scene_name(), "TitleTestStart", "%s: goes to the saved map" % tag)
	check(TSave.state().flag(STORY_FLAG) and TSave.state().player_name == "Rosa", "%s: with the saved game loaded" % tag)
	await _leave_scene()
	var file: FileAccess = FileAccess.open(TSave.slot_path(0), FileAccess.WRITE)
	file.store_string("broken")
	file.close()
	DirAccess.remove_absolute(TSave.slot_path(0) + TSaveFile.BACKUP_SUFFIX)
	screen = await _open(plain)
	var broken: TTitleMenuRow = screen.row_of(TTitleMenu.CONTINUE)
	check(broken != null and screen.preview_nodes.is_empty(), "%s: a damaged save still lists Continue, with nothing to preview" % tag)
	if broken != null:
		screen.select_item(broken)
		_press(screen, TPad.A)
		check_eq(screen.message_label.text, "TITLE_MENU_CONTINUE_FAILED", "%s: and Continue says it could not load" % tag)
		check(TGameScreens.top() == screen, "%s: staying on the menu" % tag)
	TGameScreens.close_all()
	TSave.delete_slot(0)
	await _frames(2)


func _test_pointer(plain: bool) -> void:
	var tag: String = "pointer" if plain else "module, pointer"
	_write_save()
	ProjectSettings.set_setting(TTitleMenu.START_SETTING, START_SCENE)
	var screen: TTitleMenuScreen = await _open(plain)
	if screen == null:
		return
	_click_on(screen.row_of(TTitleMenu.OPTIONS))
	await _frames(2)
	var options: TGameScreen = TGameScreens.top()
	check(options != null and options.screen_id == &"options", "%s: a click on Options opens it" % tag)
	if options != null and options != screen:
		options.close()
	await _frames(3)
	check_eq(screen.selected_item(), screen.row_of(TTitleMenu.OPTIONS), "%s: the clicked row is the selected one" % tag)
	_click_on(screen.row_of(TTitleMenu.NEW_GAME))
	check(screen.warning_open, "%s: a click on New Game asks" % tag)
	await _frames(2)
	_click_on(screen.warning_back_button)
	check(not screen.warning_open and TGameScreens.top() == screen, "%s: a click on going back leaves the warning" % tag)
	_click_on(screen.row_of(TTitleMenu.NEW_GAME))
	await _frames(2)
	TSave.state().set_var(&"test_marker", 3)
	_click_on(screen.warning_confirm_button)
	await _until_loaded()
	check(not TGameScreens.any_open() and _scene_name() == "TitleTestStart", "%s: a click on beginning starts the new game" % tag)
	check_eq(TSave.state().get_var(&"test_marker"), 0, "%s: reset" % tag)
	await _leave_scene()
	screen = await _open(plain)
	_click_on(screen.row_of(TTitleMenu.CONTINUE).title_label)
	await _until_loaded()
	check(not TGameScreens.any_open() and _scene_name() == "TitleTestStart", "%s: a click on Continue loads the game" % tag)
	check(TSave.state().flag(STORY_FLAG), "%s: with its progress" % tag)
	await _leave_scene()
	TSave.delete_slot(0)


func _test_extra_entries() -> void:
	TSave.delete_slot(0)
	extra_runs = 0
	extra_visible = true
	var gift: TTitleMenu.Entry = TTitleMenu.register(&"test.gift", "TITLE_MENU_OPTIONS", 30)
	gift.action = run_extra
	gift.visible_when = is_extra_visible
	gift.is_new = yes
	var screen: TTitleMenuScreen = await _open(true)
	var ids: Array[StringName] = _ids(screen)
	check_eq(ids, [TTitleMenu.NEW_GAME, &"test.gift", TTitleMenu.OPTIONS] as Array[StringName], "extra: a registered entry is listed by its order")
	check(gift.shows_new(), "extra: it can carry the new mark")
	screen.select_item(screen.row_of(&"test.gift"))
	_press(screen, TPad.A)
	check_eq(extra_runs, 1, "extra: interact runs its action")
	_click_on(screen.row_of(&"test.gift"))
	check_eq(extra_runs, 2, "extra: so does a click")
	extra_visible = false
	screen.rebuild()
	check(not _ids(screen).has(&"test.gift"), "extra: visible_when hides it")
	TTitleMenu.unregister(&"test.gift")
	check(TTitleMenu.entry(&"test.gift") == null, "extra: it can be unregistered")
	var missing: TTitleMenu.Entry = TTitleMenu.register(&"test.missing", "TITLE_MENU_OPTIONS", 40, &"test.no_such_screen")
	screen.rebuild()
	screen.run(missing)
	check_eq(screen.message_label.text, "TITLE_MENU_NO_SCREEN", "extra: an entry whose screen is missing says so")
	TTitleMenu.unregister(&"test.missing")
	TGameScreens.close_all()
	await _frames(2)


func _test_start_targets() -> void:
	TSave.delete_slot(0)
	ProjectSettings.set_setting(TTitleMenu.START_SETTING, "options")
	var screen: TTitleMenuScreen = await _open(true)
	TSave.state().set_flag(STORY_FLAG)
	_press(screen, TPad.A)
	await _until_loaded()
	var top: TGameScreen = TGameScreens.top()
	check(top != null and top.screen_id == &"options" and TGameScreens.stack().size() == 1, "start: a screen id as the start opens that screen alone")
	check(not TSave.state().flag(STORY_FLAG), "start: after resetting the game")
	TGameScreens.close_all()
	await _frames(2)
	ProjectSettings.set_setting(TTitleMenu.START_SETTING, "res://tests/ui/scene_lib/missing_scene.tscn")
	screen = await _open(true)
	TSave.state().set_flag(STORY_FLAG)
	_press(screen, TPad.A)
	check_eq(screen.message_label.text, "TITLE_MENU_NO_START", "start: a missing scene says so")
	check(TSave.state().flag(STORY_FLAG), "start: and resets nothing")
	TSave.new_game()
	TGameScreens.close_all()
	await _frames(2)


func _test_module() -> void:
	check_eq(TGameScreens.scene_path(TTitleMenu.SCREEN_ID), MODULE_SCENE, "module: the module's menu is the one the id opens")
	check_eq(TSavePreviews.scene_path(TStateSavePreview.PREVIEW_ID), MODULE_PREVIEW, "module: and its game state preview replaces the plain one")
	check(TSavePreviews.ids().has(&"pokebw2.party"), "module: the party preview is registered")
	_write_save()
	var screen: TTitleMenuScreen = await _open(false)
	check(screen != null and screen.scene_file_path == MODULE_SCENE, "module: opening by id shows it")
	if screen == null:
		return
	check_eq(screen.get_script(), load("res://addons/tessera_runtime/screens/title_menu/t_title_menu_screen.gd"), "module: it runs the generic menu script")
	var resume: TTitleMenuRow = screen.row_of(TTitleMenu.CONTINUE)
	var fresh: TTitleMenuRow = screen.row_of(TTitleMenu.NEW_GAME)
	check_eq(resume.size, Vector2(416, 224), "module: the Continue row is B2W2's panel at 2x")
	check_eq(fresh.size, Vector2(416, 48), "module: the other rows are B2W2's rows at 2x")
	check(resume.previews != null and resume.previews.is_ancestor_of(screen.preview_nodes[0]), "module: the previews are inside the Continue row")
	check(resume.selected_frame.visible and not fresh.selected_frame.visible, "module: the selected row has the cyan frame")
	var font: Font = fresh.title_label.get_theme_font(&"font")
	check(font != null and font.resource_path.contains("/tessera_pokebw2/fonts/"), "module: text uses a module font (%s)" % (font.resource_path if font != null else ""))
	check_eq(screen.preview_nodes.size(), 2, "module: the game state and the party are previewed")
	TGameScreens.close_all()
	TSave.delete_slot(0)
	await _frames(2)


## A menu's `preview_scenes` replaces the registered scene of an id, and adds no id of its own.
func _check_preview_scenes(screen: TTitleMenuScreen, tag: String) -> void:
	var registered: String = TSavePreviews.scene_path(TStateSavePreview.PREVIEW_ID)
	var other: String = PLAIN_PREVIEW if registered != PLAIN_PREVIEW else MODULE_PREVIEW
	screen.preview_scenes = {TStateSavePreview.PREVIEW_ID: load(other) as PackedScene, &"test.not_registered": load(other) as PackedScene}
	screen.rebuild()
	check_eq(screen.preview_nodes.size(), TSavePreviews.ids().size(), "%s: the menu's own preview scenes add no preview" % tag)
	var first: Node = screen.preview_nodes[0] if not screen.preview_nodes.is_empty() else null
	check(first != null and first.scene_file_path == other, "%s: the menu's own scene shows the game state (%s)" % [tag, first.scene_file_path if first != null else "none"])
	screen.preview_scenes = {}
	screen.rebuild()
	first = screen.preview_nodes[0] if not screen.preview_nodes.is_empty() else null
	check(first != null and first.scene_file_path == registered, "%s: without it the registered scene again" % tag)


## Kuronia's menu: its music, a click sounding as A, the warning's own sounds, the music stopping when
## Continue leaves for a map. Prints the order of the sounds, which cannot be heard here.
func _test_kuronia_sounds() -> void:
	_write_save()
	ProjectSettings.set_setting(TTitleMenu.START_SETTING, START_SCENE)
	TMapMusic.stop()
	var screen: TTitleMenuScreen = (load(KURONIA_SCENE) as PackedScene).instantiate() as TTitleMenuScreen
	TGameScreens.push(self, screen, TTitleMenu.SCREEN_ID)
	await _frames(3)
	var start_ms: int = Time.get_ticks_msec()
	var music: AudioStream = screen.music
	check(music != null and TMapMusic.current() == music, "kuronia: the menu starts its music")
	var ogg: AudioStreamOggVorbis = music as AudioStreamOggVorbis
	check(ogg != null and ogg.loop, "kuronia: an OGG that loops")
	print("[sound] %d ms music %s" % [Time.get_ticks_msec() - start_ms, music.resource_path.get_file() if music != null else "none"])
	_click_on(screen.row_of(TTitleMenu.OPTIONS))
	await _frames(2)
	check(TAudio.last_ui() == screen.choose_sound and screen.choose_sound != null, "kuronia: a click on a row plays the choose sound")
	print("[sound] %d ms click Options: %s" % [Time.get_ticks_msec() - start_ms, _ui_name()])
	var options: TGameScreen = TGameScreens.top()
	if options != null and options != screen:
		options.close()
	await _frames(3)
	_click_on(screen.row_of(TTitleMenu.NEW_GAME))
	check(screen.warning_open and TAudio.last_ui() == screen.warning_open_sound and screen.warning_open_sound != null, "kuronia: the warning opens with its sound")
	print("[sound] %d ms click New Game, warning: %s" % [Time.get_ticks_msec() - start_ms, _ui_name()])
	await _frames(2)
	_press(screen, TPad.DPAD_UP)
	check(TAudio.last_ui() == screen.move_sound, "kuronia: moving in the warning sounds")
	_press(screen, TPad.B)
	check(not screen.warning_open and TAudio.last_ui() == screen.warning_back_sound and screen.warning_back_sound != null, "kuronia: B leaves the warning with its sound")
	print("[sound] %d ms B in the warning: %s" % [Time.get_ticks_msec() - start_ms, _ui_name()])
	_click_on(screen.row_of(TTitleMenu.NEW_GAME))
	await _frames(2)
	_click_on(screen.warning_back_button)
	await _frames(2)
	check(not screen.warning_open and TAudio.last_ui() == screen.warning_back_sound, "kuronia: a click on going back sounds as going back")
	print("[sound] %d ms click Back in the warning: %s" % [Time.get_ticks_msec() - start_ms, _ui_name()])
	_click_on(screen.row_of(TTitleMenu.CONTINUE).title_label)
	await _until_loaded()
	check(_scene_name() == "TitleTestStart" and TMapMusic.current() != music, "kuronia: Continue stops the menu's music on a map without music")
	print("[sound] %d ms Continue: music %s" % [Time.get_ticks_msec() - start_ms, TMapMusic.current()])
	await _leave_scene()
	TSave.delete_slot(0)


func _ui_name() -> String:
	var stream: AudioStream = TAudio.last_ui()
	return stream.resource_path.get_file() if stream != null else "none"
