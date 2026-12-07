extends TTest

var map: TesseraMap = null
var player: TesseraPlayer = null


func run() -> void:
	TSettings.user_path = OS.get_environment("HOME").path_join(".cache/tessera_tests/menu/settings.cfg")
	TGameBoot.ensure()
	TSave.new_game()
	map = TScriptFixtures.town()
	root.add_child(map)
	current_scene = map
	await _frames(3)
	player = TScriptFixtures.player_of(map)
	var presses: int = 0
	while TGameScreens.any_open() and presses < 30:
		await _press(TPad.A)
		presses += 1
	await _frames(4)
	check(player != null and player.can_open_menu(), "the player stands free on the map")
	await _press(TPad.X)
	var menu: TStartMenuScreen = TGameScreens.top() as TStartMenuScreen
	check(menu != null, "menu (X) opens the in-game menu")
	if menu != null:
		check(not menu.opaque, "the map stays visible under it")
		check(player.player_controller.is_locked(), "the player cannot move while it is open")
		var titles: PackedStringArray = PackedStringArray()
		for row: TStartMenuEntryRow in menu.entry_rows:
			titles.append(row.entry.title_key)
		check(titles.has("PARTY_MENU_TITLE") and titles.has("OPTIONS_TITLE"), "it lists the registered entries (%s)" % ", ".join(titles))
		check(titles.has("DEBUG_TITLE"), "the debug menu is an entry in a debug run")
		check(menu.back_button != null and menu.description_label != null, "the menu has a Back button and a description band (pbs style)")
		if menu.description_label != null:
			check_eq(menu.description_label.text, tr(&"START_MENU_DESC_PARTY"), "the band says what the selected entry does")
		check(not TTouchControls.shown(), "it is touched: the on-screen pad hides while it is open")
		var debug_row: TStartMenuEntryRow = null
		for row: TStartMenuEntryRow in menu.entry_rows:
			if row.entry.id == TDebugMenu.SCREEN_ID:
				debug_row = row
		if debug_row != null:
			debug_row.button.pressed.emit()
			var waited: int = 0
			while not (TGameScreens.top() is TDebugScreen) and waited < 120:
				await _frames(1)
				waited += 1
			check(TGameScreens.top() is TDebugScreen, "clicking an entry opens its screen")
			await _press(TPad.B)
			check(TGameScreens.top() == menu, "closing it comes back to the menu")
		await _press(TPad.X)
		check(not TGameScreens.any_open(), "menu (X) closes it")
		await _frames(4)
		check(not TGameScreens.any_open(), "the press that closed it does not open it again")
		check(not player.player_controller.is_locked(), "the player is free again")
		await _press(TPad.X)
		var again: TStartMenuScreen = TGameScreens.top() as TStartMenuScreen
		if again != null and again.back_button != null:
			again.back_button.pressed.emit()
			await _frames(2)
			check(not TGameScreens.any_open(), "touching Back closes it")
		await _frames(4)
	await _test_save_closes_menu()
	await _test_own_list()
	await _test_hidden_shortcut()
	await _test_entry_flags()
	for pad: int in [TPad.X, TPad.B, TPad.A]:
		_event(pad, false)
	map.queue_free()
	await _frames(2)


func _frames(count: int) -> void:
	for i: int in count:
		await physics_frame


func _event(pad: int, down: bool) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = TPad.action(pad)
	event.pressed = down
	Input.parse_input_event(event)


func _press(pad: int) -> void:
	_event(pad, true)
	await _frames(2)
	_event(pad, false)
	await _frames(2)


func _test_own_list() -> void:
	var scene: PackedScene = load(TGameScreens.scene_path(TStartMenu.SCREEN_ID)) as PackedScene
	var menu: TStartMenuScreen = scene.instantiate() as TStartMenuScreen
	var own: TStartMenuItem = TStartMenuItem.new()
	own.id = &"town_map"
	own.title_key = "TOWN_MAP"
	own.screen_id = &"town_map"
	menu.entry_ids = [TOptionsScreen.SCREEN_ID, &"town_map", &"nothing", TSaveScreen.SCREEN_ID] as Array[StringName]
	menu.own_entries = [own] as Array[TStartMenuItem]
	menu.shortcuts = {&"pause": TSaveScreen.SCREEN_ID} as Dictionary[StringName, StringName]
	var rest: ImageTexture = ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	var lit: ImageTexture = ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	menu.entry_icons = {TSaveScreen.SCREEN_ID: rest} as Dictionary[StringName, Texture2D]
	menu.entry_selected_icons = {TSaveScreen.SCREEN_ID: lit} as Dictionary[StringName, Texture2D]
	menu.shortcut_label = Label.new()
	menu.add_child(menu.shortcut_label)
	TGameScreens.push(self, menu, TStartMenu.SCREEN_ID)
	await _frames(2)
	var ids: Array[StringName] = []
	for row: TStartMenuEntryRow in menu.entry_rows:
		ids.append(row.entry.id)
	check_eq(ids, [TOptionsScreen.SCREEN_ID, &"town_map", TSaveScreen.SCREEN_ID] as Array[StringName], "own list: entry_ids lists those entries in that order, its own ones too, and skips unknown ids")
	check(menu.shortcut_label.visible and menu.shortcut_label.text.contains("+"), "own list: the shortcut shows its button (%s)" % menu.shortcut_label.text)
	var save_row: TStartMenuEntryRow = menu.entry_rows[2]
	if save_row.icon_rect != null:
		check(save_row.icon_rect.texture == rest, "own list: entry_icons puts the scene's icon on its row")
		menu.select(2)
		check(save_row.icon_rect.texture == lit, "own list: the selected icon while the row is selected")
		menu.select(0)
		check(save_row.icon_rect.texture == rest, "own list: and the icon at rest again")
	_event(TPad.PLUS, true)
	await _frames(20)
	_event(TPad.PLUS, false)
	check(TGameScreens.top() != null and TGameScreens.top().screen_id == TSaveScreen.SCREEN_ID, "own list: the shortcut's button opens its entry")
	TGameScreens.close_all()
	await _frames(2)
	var label: Label = Label.new()
	label.add_theme_font_override(&"font", load("res://addons/tessera_pokebw2/fonts/power_clear.ttf") as Font)
	check_eq(TStartMenuScreen.plain_label("−", label), "-", "own list: a sign the font lacks is written plainly")
	label.free()


func _test_save_closes_menu() -> void:
	var menu: TStartMenuScreen = TGameScreens.open(self, TStartMenu.SCREEN_ID) as TStartMenuScreen
	await _frames(2)
	var saving: TGameScreen = menu.open(TSaveScreen.SCREEN_ID)
	await _frames(2)
	saving.close(false)
	await _frames(2)
	check(TGameScreens.top() == menu, "a save that did not happen comes back to the menu")
	saving = menu.open(TSaveScreen.SCREEN_ID)
	await _frames(2)
	saving.close(true)
	await _frames(2)
	check(not TGameScreens.any_open(), "saving closes the menu, back to the map")
	var sounds: TStartMenuScreen = (load(TGameScreens.scene_path(TStartMenu.SCREEN_ID)) as PackedScene).instantiate() as TStartMenuScreen
	check(sounds.open_sound != null and sounds.close_sound != null and sounds.move_sound != null and sounds.choose_sound != null, "the menu has its open, close, cursor and choose sounds (B2W2's)")
	sounds.free()
	await _frames(4)


func _test_hidden_shortcut() -> void:
	var shown: Array[bool] = [true]
	var entry: TStartMenu.Entry = TStartMenu.register(&"zz_hidden", "OPTIONS_TITLE", TSaveScreen.SCREEN_ID, 1)
	entry.listed = false
	entry.visible_when = func() -> bool: return shown[0]
	var scene: PackedScene = load(TGameScreens.scene_path(TStartMenu.SCREEN_ID)) as PackedScene
	var menu: TStartMenuScreen = scene.instantiate() as TStartMenuScreen
	menu.shortcuts = {&"pause": &"zz_hidden"} as Dictionary[StringName, StringName]
	menu.shortcut_label = Label.new()
	menu.add_child(menu.shortcut_label)
	var button: Button = Button.new()
	menu.add_child(button)
	menu.shortcut_buttons = {&"zz_hidden": button} as Dictionary[StringName, BaseButton]
	var key: Label = Label.new()
	button.add_child(key)
	menu.shortcut_button_keys = {&"zz_hidden": key} as Dictionary[StringName, Label]
	TGameScreens.push(self, menu, TStartMenu.SCREEN_ID)
	await _frames(2)
	var ids: Array[StringName] = []
	for row: TStartMenuEntryRow in menu.entry_rows:
		ids.append(row.entry.id)
	check(not ids.has(&"zz_hidden"), "hidden shortcut: an entry with listed false is not a row")
	check(button.visible and key.visible and key.text.contains("+"), "hidden shortcut: its button shows while the entry is visible, with the action's key (%s)" % key.text)
	check(not menu.shortcut_label.visible, "hidden shortcut: an entry with a button is not written again in the hints")
	button.pressed.emit()
	await _frames(20)
	check(TGameScreens.top() != null and TGameScreens.top().screen_id == TSaveScreen.SCREEN_ID, "hidden shortcut: touching the button opens the entry")
	TGameScreens.close_all()
	await _frames(2)
	shown[0] = false
	menu = scene.instantiate() as TStartMenuScreen
	menu.shortcuts = {&"pause": &"zz_hidden"} as Dictionary[StringName, StringName]
	menu.shortcut_label = Label.new()
	menu.add_child(menu.shortcut_label)
	button = Button.new()
	menu.add_child(button)
	menu.shortcut_buttons = {&"zz_hidden": button} as Dictionary[StringName, BaseButton]
	TGameScreens.push(self, menu, TStartMenu.SCREEN_ID)
	await _frames(2)
	check(not button.visible and not menu.shortcut_label.visible, "hidden shortcut: while the entry is hidden its button hides")
	_event(TPad.PLUS, true)
	await _frames(20)
	_event(TPad.PLUS, false)
	check(TGameScreens.top() == menu, "hidden shortcut: and its game action does nothing")
	TGameScreens.close_all()
	TStartMenu.unregister(&"zz_hidden")
	await _frames(2)


func _test_entry_flags() -> void:
	const FLAG: StringName = &"FLAG_TEST_MENU_SAVE"
	TGameFlags.set_value(FLAG, false, TGameFlags.Kind.SWITCH)
	var scene: PackedScene = load(TGameScreens.scene_path(TStartMenu.SCREEN_ID)) as PackedScene
	var menu: TStartMenuScreen = scene.instantiate() as TStartMenuScreen
	menu.entry_ids = [TOptionsScreen.SCREEN_ID, TSaveScreen.SCREEN_ID] as Array[StringName]
	menu.entry_flags = {TSaveScreen.SCREEN_ID: FLAG} as Dictionary[StringName, StringName]
	menu.shortcuts = {&"pause": TSaveScreen.SCREEN_ID} as Dictionary[StringName, StringName]
	TGameScreens.push(self, menu, TStartMenu.SCREEN_ID)
	await _frames(2)
	check(menu.entry_rows.size() == 1 and menu.entry_rows[0].entry.id == TOptionsScreen.SCREEN_ID and not menu.is_entry_shown(TSaveScreen.SCREEN_ID), "entry flags: an entry whose flag is off is not listed")
	_event(TPad.PLUS, true)
	await _frames(20)
	_event(TPad.PLUS, false)
	check(TGameScreens.top() == menu, "entry flags: nor opened by its shortcut")
	TGameScreens.close_all()
	await _frames(2)
	TGameFlags.set_value(FLAG, true, TGameFlags.Kind.SWITCH)
	menu = scene.instantiate() as TStartMenuScreen
	menu.entry_ids = [TOptionsScreen.SCREEN_ID, TSaveScreen.SCREEN_ID] as Array[StringName]
	menu.entry_flags = {TSaveScreen.SCREEN_ID: FLAG} as Dictionary[StringName, StringName]
	TGameScreens.push(self, menu, TStartMenu.SCREEN_ID)
	await _frames(2)
	check(menu.entry_rows.size() == 2, "entry flags: with the flag on it is listed")
	menu.select(0)
	var save_row: TStartMenuEntryRow = menu.entry_rows[1]
	save_row.button.pressed.emit()
	var touched: AudioStream = TAudio.last_ui()
	check(menu.choose_sound != null and touched == menu.choose_sound and menu.selected == 1, "touch sound: clicking a row plays the choose sound, as A does")
	await _frames(20)
	TGameScreens.close_all()
	await _frames(2)
	TGameFlags.reset(FLAG, TGameFlags.Kind.SWITCH)
	const KURONIA: String = "res://addons/tessera_kuronia/screens/start_menu/kuronia_start_menu.tscn"
	if not ResourceLoader.exists(KURONIA):
		return
	var kuronia: TStartMenuScreen = (load(KURONIA) as PackedScene).instantiate() as TStartMenuScreen
	var expected: Dictionary[StringName, StringName] = {&"party": &"FLAG_SYS_POKEMON_GET", &"pokedex": &"FLAG_SYS_POKEDEX_GET",
			&"dexnav": &"FLAG_SYS_DEXNAV_GET", &"town_map": &"FLAG_SYS_TOWN_MAP_GET", &"box": &"FLAG_SYS_PC_GET"}
	var same: bool = kuronia.entry_flags.size() == expected.size()
	for id: StringName in expected:
		same = same and kuronia.entry_flags.get(id, &"") == expected[id]
		var definition: TGameFlags.Definition = TGameFlags.definition(expected[id])
		same = same and definition != null and definition.base_default == true
	check(same, "entry flags: Kuronia's pause menu hides Pokémon, Pokédex, DexNav, Map and PC boxes behind their flags (Link is not in it: the C-Gear opens from the field), on by default (%s)" % str(kuronia.entry_flags))
	kuronia.free()
	var module: Script = load("res://addons/tessera_kuronia/app/module.gd") as Script
	var flags: Dictionary = module.get_script_constant_map().get("FLAGS", {}) as Dictionary if module != null else {}
	var off: bool = true
	for id: StringName in expected:
		off = off and str(flags.get(String(expected[id]), "")) == "false"
	check(off, "entry flags: a new Kuronia project starts with them off")
