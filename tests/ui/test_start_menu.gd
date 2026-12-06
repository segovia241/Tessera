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
