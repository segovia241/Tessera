extends TTest

const EMERALD_MAP: String = "res://tests/fixtures/pokebw2_maps/maps/petalburg_city.tscn"
const TITLE_FIXTURE: String = "res://addons/tessera_runtime/screens/options/options_screen.tscn"

static var calls: PackedStringArray = PackedStringArray()

var scratch: String = ""


func run() -> void:
	scratch = OS.get_environment("HOME").path_join(".cache/tessera_tests/options")
	TGameScreens.close_all()
	TSettings.clear()
	TSettings.user_path = scratch.path_join("debug_settings.cfg")
	DirAccess.remove_absolute(TSettings.user_path)
	TSave.directory = scratch.path_join("debug_saves")
	TSave.delete_slot(0)
	TDebugMenu.clear()
	TStartMenu.clear()
	TGameBoot.reset()
	TGameBoot.ensure()
	await _frames(2)
	_test_availability()
	_test_registry()
	_test_builtin()
	await _test_screen()
	await _test_submenus()
	await _test_actions()
	await _test_hotkey()
	await _test_unavailable_screen()
	await _test_maps()
	TGameScreens.close_all()
	TDebugMenu.set_fps_visible(false)
	TDebugMenu.ignore_debug_build = false
	ProjectSettings.set_setting(TDebugMenu.SETTING, null)
	TDebugMenu.clear()
	TStartMenu.clear()
	TSettings.clear()
	TGameBoot.reset()
	TSave.delete_slot(0)
	DirAccess.remove_absolute(TSettings.user_path)
	TLocale.set_locale("en")
	await _frames(2)


static func note_a() -> String:
	calls.append("a")
	return "did a"


static func note_b() -> void:
	calls.append("b")


static func never() -> bool:
	return false


static func sub_entries() -> Array[TDebugMenu.Entry]:
	return [TDebugMenu.make("DEBUG_SLOT", note_a, {"slot": 7}), TDebugMenu.make_named("raw name", note_b)]


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _press(screen: TGameScreen, button: int) -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = TPad.action(button)
	press.pressed = true
	screen._unhandled_input(press)


func _key(code: Key) -> InputEventKey:
	var key: InputEventKey = InputEventKey.new()
	key.keycode = code
	key.pressed = true
	return key


func _open() -> TDebugScreen:
	var screen: TDebugScreen = TDebugMenu.open(self) as TDebugScreen
	await _frames(3)
	return screen


func _test_availability() -> void:
	check(OS.is_debug_build() and TDebugMenu.available(), "availability: a debug build has the menu")
	TDebugMenu.ignore_debug_build = true
	check(not TDebugMenu.available(), "availability: a release build does not")
	check(TDebugMenu.open(self) == null and not TGameScreens.any_open(), "availability: open does nothing without it")
	var entry: TStartMenu.Entry = TStartMenu.entry(TDebugMenu.SCREEN_ID)
	check(entry != null and entry.order == 100 and entry.screen_id == TDebugMenu.SCREEN_ID and entry.title_key == "DEBUG_TITLE", "availability: the start menu has the debug entry at 100")
	var listed: Array[TStartMenu.Entry] = TStartMenu.entries()
	check(entry != null and not listed.has(entry) and TStartMenu.entries(false).has(entry), "availability: the entry is hidden in a release build")
	ProjectSettings.set_setting(TDebugMenu.SETTING, true)
	check(TDebugMenu.available(), "availability: the project setting brings it back")
	check(TStartMenu.entries().has(entry), "availability: and shows the start menu entry")
	ProjectSettings.set_setting(TDebugMenu.SETTING, null)
	TDebugMenu.ignore_debug_build = false
	var options: TStartMenu.Entry = TStartMenu.entry(&"options")
	check(options != null and TStartMenu.entries().find(options) < TStartMenu.entries().find(entry), "availability: debug comes after options in the start menu")
	check(TGameScreens.has(TDebugMenu.SCREEN_ID), "availability: the debug screen is registered")


func _test_registry() -> void:
	var a: TDebugMenu.Entry = TDebugMenu.register(&"test.a", "DEBUG_SAVE", "TEST_SECTION", note_a, 900)
	var b: TDebugMenu.Entry = TDebugMenu.register(&"test.b", "DEBUG_LOAD", "TEST_SECTION", note_b, 890)
	var early: TDebugMenu.Entry = TDebugMenu.register(&"test.early", "DEBUG_FPS", "TEST_EARLY", note_b, -5)
	var hidden: TDebugMenu.Entry = TDebugMenu.register(&"test.hidden", "DEBUG_FPS", "TEST_SECTION", note_b, 895)
	hidden.visible_when = never
	var menu: TDebugMenu.Entry = TDebugMenu.register_menu(&"test.menu", "DEBUG_OPEN_SCREEN", "TEST_SECTION", sub_entries, 910)
	check(TDebugMenu.entry(&"test.a") == a and a.section == "TEST_SECTION" and a.order == 900 and not a.is_menu(), "registry: register returns the stored entry")
	var list: Array[TDebugMenu.Entry] = TDebugMenu.entries()
	check(list[0] == early, "registry: entries are sorted by order")
	check(list.find(b) < list.find(a) and list.find(a) < list.find(menu) and list.find(menu) == list.size() - 1, "registry: later orders come later")
	check(not list.has(hidden) and TDebugMenu.entries(false).has(hidden), "registry: visible_when hides an entry")
	var sections: PackedStringArray = TDebugMenu.sections_of(list)
	check(sections[0] == "TEST_EARLY" and sections[sections.size() - 1] == "TEST_SECTION", "registry: sections follow their first entry (%s)" % str(sections))
	check_eq(a.text(), "Save", "registry: an entry's title is translated")
	check(menu.is_menu() and menu.children().size() == 2, "registry: a menu entry builds its entries")
	check_eq(menu.children()[0].text(), "Slot 7", "registry: made entries format their title")
	check_eq(menu.children()[1].text(), "raw name", "registry: named entries are shown as they are")
	var replaced: TDebugMenu.Entry = TDebugMenu.register(&"test.a", "DEBUG_SAVE", "TEST_SECTION", note_a, 901)
	check(TDebugMenu.entry(&"test.a") == replaced and TDebugMenu.entries().count(a) == 0, "registry: registering an id again replaces it")
	TDebugMenu.unregister(&"test.early")
	TDebugMenu.unregister(&"test.hidden")
	check(TDebugMenu.entry(&"test.early") == null, "registry: unregister removes an entry")


func _test_builtin() -> void:
	for id: StringName in [TDebugBuiltin.SAVE, TDebugBuiltin.LOAD, TDebugBuiltin.LANGUAGE, TDebugBuiltin.SCREENS, TDebugBuiltin.TITLE, TDebugBuiltin.FULLSCREEN, TDebugBuiltin.FPS]:
		check(TDebugMenu.entry(id) != null, "builtin: the entry %s exists" % id)
	check(TDebugMenu.entry(TDebugBuiltin.LANGUAGE).is_menu() and TDebugMenu.entry(TDebugBuiltin.SCREENS).is_menu(), "builtin: language and screens open submenus")
	check(not TDebugMenu.entry(TDebugBuiltin.SAVE).is_menu(), "builtin: with one slot, save acts at once")
	check_eq(TDebugMenu.entry(TDebugBuiltin.LANGUAGE).status_text(), "English", "builtin: language shows the current one")
	var had_title: bool = TGameScreens.has(TDebugBuiltin.TITLE_SCREEN)
	if not had_title:
		check(not TDebugMenu.entries().has(TDebugMenu.entry(TDebugBuiltin.TITLE)), "builtin: back to the title is hidden without a title screen")
		TGameScreens.register(TDebugBuiltin.TITLE_SCREEN, TITLE_FIXTURE)
	check(TDebugMenu.entries().has(TDebugMenu.entry(TDebugBuiltin.TITLE)), "builtin: back to the title appears with a title screen")
	if not had_title:
		TGameScreens.unregister(TDebugBuiltin.TITLE_SCREEN)
	var ids: PackedStringArray = PackedStringArray()
	for entry: TDebugMenu.Entry in TDebugBuiltin.screen_entries():
		ids.append(entry.text())
	check(ids.has("options") and not ids.has("debug"), "builtin: the screens submenu lists the registered screens (%s)" % str(ids))
	check_eq(TDebugBuiltin.slot_entries(TDebugBuiltin.save).size(), TSave.slot_count(), "builtin: one entry per save slot")


func _test_screen() -> void:
	calls.clear()
	var screen: TDebugScreen = await _open()
	check(screen != null and screen.is_top() and TDebugMenu.is_open(), "screen: it opens")
	if screen == null:
		return
	check_eq(screen.entry_rows.size(), TDebugMenu.entries().size(), "screen: one row per visible entry")
	check_eq(screen.items.size(), screen.entry_rows.size() + 1, "screen: the entries and back can be selected")
	var headers: PackedStringArray = PackedStringArray()
	for child: Node in screen.rows.get_children():
		if child is TDebugSectionHeader:
			headers.append((child as TDebugSectionHeader).title_label.text)
	check_eq(headers, TDebugMenu.sections_of(TDebugMenu.entries()), "screen: one header per section, in order")
	var first: TDebugEntryRow = screen.entry_rows[0]
	check(screen.selected_item() == first and first.entry.id == TDebugBuiltin.SAVE and first.title_label.text == "Save", "screen: the first entry is selected and titled")
	var language: TDebugEntryRow = screen.row_of(TDebugBuiltin.LANGUAGE)
	check(language.status_label.text == "English" and language.submenu_mark.visible and not first.submenu_mark.visible, "screen: a row shows its state and its submenu mark")
	var row_a: TDebugEntryRow = screen.row_of(&"test.a")
	screen.select_item(row_a)
	await _frames(3)
	if row_a.selected_frame != null:
		check(row_a.selected_frame.visible and not first.selected_frame.visible, "screen: the selected entry shows its own frame")
	else:
		check(screen.cursor.visible and screen.cursor.get_global_rect().encloses(row_a.get_global_rect()), "screen: the cursor frames the selected entry")
	check(screen.scroll.get_global_rect().grow(1.0).encloses(row_a.get_global_rect()), "screen: the list scrolls to it")
	_press(screen, TPad.A)
	check_eq(calls, PackedStringArray(["a"]), "screen: interact runs the entry")
	check_eq(screen.status_label.text, "did a", "screen: the text an action returns is shown")
	_press(screen, TPad.DPAD_UP)
	check(screen.selected_item() == screen.row_of(&"test.b"), "screen: up selects the entry before")
	screen.row_of(&"test.b").button.pressed.emit()
	check_eq(calls, PackedStringArray(["a", "b"]), "screen: pressing a row's button runs the entry")
	check_eq(screen.status_label.text, "", "screen: an action that returns nothing clears the text")
	check(screen.is_top(), "screen: the menu stays open after an action")
	screen.select_item(screen.back_button)
	_press(screen, TPad.A)
	check(not TDebugMenu.is_open(), "screen: interact on back closes it")
	await _frames(2)
	screen = await _open()
	_press(screen, TPad.B)
	check(not TDebugMenu.is_open(), "screen: cancel closes it")
	await _frames(2)


func _test_submenus() -> void:
	calls.clear()
	var screen: TDebugScreen = await _open()
	if screen == null:
		return
	screen.select_item(screen.row_of(&"test.menu"))
	_press(screen, TPad.A)
	await _frames(3)
	var sub: TDebugScreen = TGameScreens.top() as TDebugScreen
	check(sub != null and sub != screen and sub.menu == TDebugMenu.entry(&"test.menu"), "submenu: a menu entry opens a screen with its entries")
	check(sub.entry_rows.size() == 2 and sub.title_label.text == "Open a screen", "submenu: it is titled with the entry and lists what it builds")
	_press(sub, TPad.A)
	check_eq(calls, PackedStringArray(["a"]), "submenu: its entries run")
	_press(sub, TPad.B)
	await _frames(2)
	check(TGameScreens.top() == screen, "submenu: cancel goes back to the menu")
	screen.run(TDebugMenu.entry(TDebugBuiltin.LANGUAGE))
	await _frames(3)
	sub = TGameScreens.top() as TDebugScreen
	var names: PackedStringArray = PackedStringArray()
	for row: TDebugEntryRow in sub.entry_rows:
		names.append(row.title_label.text)
	check(names.size() >= 3 and names[0] == "System" and names.has("English") and names.has("Español"), "submenu: languages are listed (%s)" % str(names))
	sub.run(sub.entry_rows[names.find("Español")].entry)
	check(TLocale.current() == "es" and TranslationServer.get_locale() == "es", "submenu: choosing a language applies it")
	await _frames(1)
	check_eq(sub.entry_rows[0].title_label.text, "Sistema", "submenu: its texts follow the language")
	sub.close()
	await _frames(2)
	check_eq(screen.row_of(TDebugBuiltin.LANGUAGE).status_label.text, "Español", "submenu: back in the menu, the entry shows the new language")
	check_eq(screen.row_of(TDebugBuiltin.SAVE).title_label.text, "Guardar", "submenu: and the menu is in that language")
	TDebugBuiltin.set_language("en")
	screen.run(TDebugMenu.entry(TDebugBuiltin.SCREENS))
	await _frames(3)
	sub = TGameScreens.top() as TDebugScreen
	var target: TDebugMenu.Entry = null
	for row: TDebugEntryRow in sub.entry_rows:
		if row.title_label.text == "options":
			target = row.entry
	check(target != null, "submenu: the screens list has the options screen")
	if target != null:
		sub.run(target)
		await _frames(3)
		check(not TDebugMenu.is_open() and TGameScreens.top() is TOptionsScreen and TGameScreens.stack().size() == 1, "submenu: choosing a screen closes the menu and opens it")
	TGameScreens.close_all()
	await _frames(2)


func _test_actions() -> void:
	var screen: TDebugScreen = await _open()
	if screen == null:
		return
	check(not TSave.has_save(0), "actions: no save yet")
	screen.run(TDebugMenu.entry(TDebugBuiltin.LOAD))
	check_eq(screen.status_label.text, "Slot 1 has no save.", "actions: load says the slot is empty")
	screen.run(TDebugMenu.entry(TDebugBuiltin.SAVE))
	check(TSave.has_save(0), "actions: save writes the slot")
	check_eq(screen.status_label.text, "Saved in slot 1.", "actions: and says so")
	TSave.state().set_var(&"test.debug", 5)
	screen.run(TDebugMenu.entry(TDebugBuiltin.LOAD))
	check_eq(TSave.state().get_var(&"test.debug", 0), 0, "actions: load reads the slot back")
	check_eq(screen.status_label.text, "Slot 1 is loaded, but its map does not exist.", "actions: a save without a map stays in the menu")
	check(not TDebugMenu.fps_visible(), "actions: the FPS counter starts hidden")
	screen.run(TDebugMenu.entry(TDebugBuiltin.FPS))
	check(TDebugMenu.fps_visible(), "actions: show FPS adds the counter")
	check_eq(screen.row_of(TDebugBuiltin.FPS).status_label.text, "On", "actions: its row says on")
	await _frames(3)
	var counter: TDebugFps = null
	for child: Node in root.get_children():
		if child is TDebugFps:
			counter = child as TDebugFps
	check(counter != null and counter.label.text.ends_with(" FPS"), "actions: the counter shows the frame rate (%s)" % (counter.label.text if counter != null else ""))
	screen.run(TDebugMenu.entry(TDebugBuiltin.FPS))
	check(not TDebugMenu.fps_visible() and screen.row_of(TDebugBuiltin.FPS).status_label.text == "Off", "actions: again hides it")
	var fullscreen: TDebugEntryRow = screen.row_of(TDebugBuiltin.FULLSCREEN)
	check(fullscreen != null and fullscreen.status_label.text == "Off", "actions: fullscreen shows its state")
	screen.run(TDebugMenu.entry(TDebugBuiltin.FULLSCREEN))
	check(TSettings.value(TSettings.DISPLAY_FULLSCREEN) == true and fullscreen.status_label.text == "On", "actions: fullscreen flips the option")
	screen.run(TDebugMenu.entry(TDebugBuiltin.FULLSCREEN))
	check_eq(TSettings.value(TSettings.DISPLAY_FULLSCREEN), false, "actions: and back")
	TGameScreens.register(TDebugBuiltin.TITLE_SCREEN, TITLE_FIXTURE) if not TGameScreens.has(TDebugBuiltin.TITLE_SCREEN) else null
	var title_path: String = TGameScreens.scene_path(TDebugBuiltin.TITLE_SCREEN)
	screen.run(TDebugMenu.entry(TDebugBuiltin.TITLE))
	await _frames(3)
	check(not TDebugMenu.is_open() and TGameScreens.stack().size() == 1 and TGameScreens.top().screen_id == TDebugBuiltin.TITLE_SCREEN, "actions: back to the title closes everything and opens it")
	if title_path == TITLE_FIXTURE:
		TGameScreens.unregister(TDebugBuiltin.TITLE_SCREEN)
	TGameScreens.close_all()
	await _frames(2)


func _test_hotkey() -> void:
	var node: TDebugHotkey = TDebugMenu.hotkey_node() as TDebugHotkey
	check(node != null and node.is_inside_tree() and node.get_parent() == root, "hotkey: the listener is installed under the root")
	if node == null:
		return
	TDebugMenu.install(self)
	check(TDebugMenu.hotkey_node() == node, "hotkey: installing again keeps the same listener")
	node._input(_key(KEY_F5))
	check(not TDebugMenu.is_open(), "hotkey: other keys do nothing")
	node._input(_key(KEY_F6))
	await _frames(2)
	check(TDebugMenu.is_open(), "hotkey: F6 opens the menu")
	var options: TGameScreen = TGameScreens.open(self, &"options")
	await _frames(2)
	node._input(_key(KEY_F6))
	await _frames(2)
	check(not TDebugMenu.is_open() and not TGameScreens.any_open() and not is_instance_valid(options), "hotkey: F6 again closes the menu and what it opened")
	var echo: InputEventKey = _key(KEY_F6)
	echo.echo = true
	node._input(echo)
	check(not TDebugMenu.is_open(), "hotkey: a held key does not reopen it")
	var under: TGameScreen = TGameScreens.open(self, &"options")
	await _frames(2)
	node._input(_key(KEY_F6))
	await _frames(2)
	check(TDebugMenu.is_open() and TGameScreens.stack().size() == 2, "hotkey: it opens over another screen")
	node._input(_key(KEY_F6))
	await _frames(2)
	check(TGameScreens.top() == under, "hotkey: closing it leaves that screen")
	TGameScreens.close_all()
	TDebugMenu.hotkey = KEY_F9
	node._input(_key(KEY_F6))
	check(not TDebugMenu.is_open(), "hotkey: the key can be changed")
	node._input(_key(KEY_F9))
	await _frames(2)
	check(TDebugMenu.is_open(), "hotkey: the new key opens it")
	TGameScreens.close_all()
	TDebugMenu.hotkey = KEY_F6
	TDebugMenu.ignore_debug_build = true
	node._input(_key(KEY_F6))
	check(not TDebugMenu.is_open(), "hotkey: nothing happens in a release build")
	TDebugMenu.ignore_debug_build = false
	await _frames(2)


func _test_unavailable_screen() -> void:
	TDebugMenu.ignore_debug_build = true
	var screen: TGameScreen = TGameScreens.open(self, TDebugMenu.SCREEN_ID)
	await _frames(3)
	check(not is_instance_valid(screen) and not TGameScreens.any_open(), "unavailable: the screen opened by id closes itself in a release build")
	TDebugMenu.ignore_debug_build = false


func _test_maps() -> void:
	TDebugMenu.ignore_debug_build = false
	var maps: TDebugMenu.Entry = TDebugMenu.entry(TDebugBuiltin.MAPS)
	var test_map: TDebugMenu.Entry = TDebugMenu.entry(TDebugBuiltin.TEST_MAP)
	check(maps != null and maps.is_menu() and test_map != null, "maps: go to a map and go to the test map are built in")
	check(not TDebugMenu.entries().has(test_map) and TDebugBuiltin.map_entries().is_empty(), "maps: nothing to go to without a map or a res://maps folder")
	change_scene_to_file(EMERALD_MAP)
	await _frames(20)
	var names: PackedStringArray = PackedStringArray()
	for entry: TDebugMenu.Entry in TDebugBuiltin.map_entries():
		names.append(entry.text())
	check(names.has("route_102") and names.has("test_map"), "maps: the maps beside the current one are listed (%s)" % ", ".join(names))
	check_eq(TDebugBuiltin.map_name("res://maps/kuronia/trailer_town.tscn"), "kuronia/trailer_town", "maps: a map in a subfolder of res://maps is named by its path there")
	check(TDebugMenu.entries().has(test_map) and TDebugBuiltin.test_map_path() == EMERALD_MAP.get_base_dir().path_join(TDebugBuiltin.TEST_MAP_FILE), "maps: the test map entry shows when there is one")
	check_eq(TDebugBuiltin.go_to_map("res://no/such_map.tscn"), "There is no map res://no/such_map.tscn.", "maps: a missing map is refused")
	TDebugMenu.open(self)
	await _frames(2)
	check_eq(TDebugBuiltin.go_to_test_map(), "", "maps: going to the test map")
	check(not TDebugMenu.is_open(), "maps: closes the menu")
	for i: int in 120:
		if current_scene != null and current_scene.scene_file_path == TDebugBuiltin.test_map_path() and not TMapTravel.is_traveling():
			break
		await physics_frame
	check(current_scene != null and current_scene.scene_file_path == EMERALD_MAP.get_base_dir().path_join(TDebugBuiltin.TEST_MAP_FILE), "maps: and travels there")
	TMapTravel.cancel()
	unload_current_scene()
	await _frames(2)

