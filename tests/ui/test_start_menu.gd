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
