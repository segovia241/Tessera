extends TTest
## Game flags (`TGameFlags`): definitions of every kind over the save's flags, variables and texts,
## defaults and their project setting overrides, scripts reading and writing them, the changed
## signal, saving and loading, the Running Shoes gate and the debug menu's "Flags" entry.

const SWITCH_ON: StringName = &"FLAG_TEST_ON"
const SWITCH_OFF: StringName = &"FLAG_TEST_OFF"
const NUMBER: StringName = &"VAR_TEST_LEVEL"
const CHOICE: StringName = &"VAR_TEST_MODE"
const TEXT: StringName = &"TEXT_TEST_RIVAL"
const SECTION: String = "DEBUG_SECTION_GAME"
const PATH: String = "res://tests/flags.pks"

var map: TesseraMap = null
var runner: TesseraMapScripts = null
var player: TesseraPlayer = null
var changes: Array[StringName] = []
var reloads: int = 0


func run() -> void:
	var scratch: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/flags")
	TSettings.user_path = scratch.path_join("settings.cfg")
	TSave.directory = scratch.path_join("saves")
	TGameBoot.ensure()
	TLocale.load_once()
	TranslationServer.set_locale("en")
	TSave.new_game()
	_define()
	TGameFlags.events().changed.connect(_on_changed)
	TGameFlags.events().reloaded.connect(_on_reloaded)
	_test_registry()
	_test_defaults()
	_test_overrides()
	_test_kinds()
	_test_signals()
	_test_save_load()
	map = TScriptFixtures.town("")
	root.add_child(map)
	current_scene = map
	await _frames(3)
	runner = TesseraMapScripts.of(map, true)
	player = TScriptFixtures.player_of(map)
	await _test_scripts()
	_test_running()
	await _test_debug_menu()
	TGameScreens.close_all()
	for name: StringName in [SWITCH_ON, SWITCH_OFF, NUMBER, CHOICE, TEXT]:
		TGameFlags.undefine(name)
	ProjectSettings.set_setting(TGameFlags.SETTING_PREFIX + String(SWITCH_OFF), null)
	TSave.new_game()
	TSave.delete_slot(0)
	map.queue_free()
	await _frames(2)


func _frames(count: int) -> void:
	for i: int in count:
		await physics_frame


func _on_changed(name: StringName, _value: Variant) -> void:
	changes.append(name)


func _on_reloaded() -> void:
	reloads += 1


func _define() -> void:
	TGameFlags.define_switch(SWITCH_ON, true, "", SECTION, &"test")
	TGameFlags.define_switch(SWITCH_OFF, false, "", SECTION, &"test")
	var level: TGameFlags.Definition = TGameFlags.define_number(NUMBER, 5, 1, 100, "", SECTION, &"test")
	level.presets = PackedInt32Array([25, 75])
	var modes: Dictionary[int, String] = {0: "DEBUG_OFF", 1: "DEBUG_ON", 4: "DEBUG_FLAGS_CURRENT"}
	TGameFlags.define_choice(CHOICE, 1, modes, "", SECTION, &"test")
	TGameFlags.define_text(TEXT, "Hugh", "", SECTION, &"test", 7)


func _test_registry() -> void:
	check(TGameFlags.is_defined(TGameFlags.RUNNING), "registry: the runtime defines the Running Shoes")
	check_eq(TGameFlags.definition(TGameFlags.RUNNING).owner, TGameFlags.OWNER_RUNTIME, "registry: owned by the runtime")
	check(TGameFlags.sections().has(TGameFlags.SECTION_PLAYER) and TGameFlags.sections().has(SECTION), "registry: sections are listed")
	var names: PackedStringArray = PackedStringArray()
	for item: TGameFlags.Definition in TGameFlags.in_section(SECTION):
		names.append(String(item.name))
	check_eq(names, PackedStringArray([SWITCH_ON, SWITCH_OFF, NUMBER, CHOICE, TEXT]), "registry: a section keeps the order of definition")
	check_eq(TGameFlags.definition(CHOICE).min_value, 0, "registry: a choice's range comes from its values")
	check_eq(TGameFlags.definition(CHOICE).max_value, 4, "registry: up to its last value")
	check_eq(TGameFlags.definition(SWITCH_ON).label(), String(SWITCH_ON), "registry: no label key shows the name")


func _test_defaults() -> void:
	var state: TGameState = TSave.state()
	check(state.flag(SWITCH_ON) and TScript.get_flag(String(SWITCH_ON)), "defaults: a switch on by default reads on without being set")
	check(not state.flag(SWITCH_OFF), "defaults: a switch off by default reads off")
	check_eq(state.get_var(NUMBER), 5, "defaults: a number reads its default")
	check_eq(TScript.get_var(String(NUMBER)), 5, "defaults: scripts read it too")
	check_eq(state.get_var(CHOICE), 1, "defaults: a choice reads its default")
	check_eq(state.get_text(TEXT), "Hugh", "defaults: a text reads its default")
	check(not state.has_flag(SWITCH_ON) and not state.has_var(NUMBER) and not state.has_text(TEXT), "defaults: nothing is stored")
	state.set_flag(SWITCH_ON, false)
	check(not state.flag(SWITCH_ON) and state.has_flag(SWITCH_ON), "defaults: clearing a flag that is on by default stores off")
	TGameFlags.reset(SWITCH_ON)
	check(state.flag(SWITCH_ON) and not state.has_flag(SWITCH_ON), "defaults: reset brings the default back")
	state.set_var(NUMBER, 0)
	check(state.has_var(NUMBER) and TGameFlags.number(NUMBER) == 1, "defaults: 0 over a default is stored, and a number keeps its range")
	TGameFlags.reset(NUMBER)
	check_eq(TGameFlags.number(NUMBER), 5, "defaults: reset forgets the number")
	state.set_text(TEXT, "")
	check(state.has_text(TEXT) and TGameFlags.text(TEXT) == "", "defaults: an empty text over a default is stored")
	TGameFlags.reset(TEXT, TGameFlags.Kind.TEXT)
	check_eq(TGameFlags.text(TEXT), "Hugh", "defaults: reset forgets the text")
	state.set_flag(&"FLAG_TEST_LOOSE", false)
	check(not state.has_flag(&"FLAG_TEST_LOOSE"), "defaults: clearing a flag nobody defined stores nothing, as before")


func _test_overrides() -> void:
	var setting: String = TGameFlags.SETTING_PREFIX + String(SWITCH_OFF)
	ProjectSettings.set_setting(setting, true)
	check(TSave.state().flag(SWITCH_OFF), "overrides: tessera/flags/<name> changes the default")
	check_eq(TGameFlags.definition(SWITCH_OFF).default_value(), true, "overrides: the definition reports it")
	ProjectSettings.set_setting(TGameFlags.SETTING_PREFIX + String(NUMBER), 500)
	check_eq(TSave.state().get_var(NUMBER), 100, "overrides: a number's override is kept in range")
	ProjectSettings.set_setting(TGameFlags.SETTING_PREFIX + String(NUMBER), null)
	ProjectSettings.set_setting(TGameFlags.SETTING_PREFIX + String(TEXT), "Nate")
	check_eq(TGameFlags.text(TEXT), "Nate", "overrides: a text's override")
	ProjectSettings.set_setting(TGameFlags.SETTING_PREFIX + String(TEXT), null)
	ProjectSettings.set_setting(setting, null)
	check(not TSave.state().flag(SWITCH_OFF), "overrides: without the setting the definition's default is back")


func _test_kinds() -> void:
	TGameFlags.set_value(NUMBER, 250)
	check_eq(TGameFlags.value(NUMBER), 100, "kinds: a number is clamped to its maximum")
	TGameFlags.set_value(NUMBER, -3)
	check_eq(TGameFlags.value(NUMBER), 1, "kinds: and to its minimum")
	TGameFlags.set_value(CHOICE, 4)
	check_eq(TGameFlags.value(CHOICE), 4, "kinds: a choice takes one of its values")
	TGameFlags.set_value(CHOICE, 3)
	check_eq(TGameFlags.value(CHOICE), 1, "kinds: a value that is not a choice gives the default")
	check_eq(TGameFlags.value_text(CHOICE), "On", "kinds: a choice shows its label")
	TGameFlags.set_value(TEXT, "Rosa")
	check_eq(TGameFlags.value_text(TEXT), "\"Rosa\"", "kinds: a text shows quoted")
	check_eq(TGameFlags.value_text(SWITCH_ON), "On", "kinds: a switch shows on or off")
	check(TGameFlags.is_changed(TEXT) and not TGameFlags.is_changed(SWITCH_ON), "kinds: is_changed compares with the default")
	TGameFlags.set_value(&"VAR_TEST_LOOSE", 70000, TGameFlags.Kind.NUMBER)
	check_eq(TSave.state().get_var(&"VAR_TEST_LOOSE"), 0xFFFF, "kinds: a variable nobody defined is kept to 16 bits")
	TSave.new_game()


func _test_signals() -> void:
	changes.clear()
	TSave.state().set_flag(SWITCH_OFF, true)
	TSave.state().set_flag(SWITCH_OFF, true)
	TSave.state().set_var(NUMBER, 9)
	TSave.state().set_text(TEXT, "Cheren")
	TSave.state().set_flag(SWITCH_ON, true)
	check_eq(str(changes), str([SWITCH_OFF, NUMBER, TEXT]), "signals: changed once per real change (a flag set twice, a default set again)")
	var before: int = reloads
	TSave.new_game()
	check_eq(reloads, before + 1, "signals: a new game reloads")


func _test_save_load() -> void:
	TSave.new_game()
	var state: TGameState = TSave.state()
	state.set_flag(SWITCH_ON, false)
	state.set_flag(SWITCH_OFF, true)
	state.set_var(NUMBER, 42)
	state.set_text(TEXT, "Bianca")
	state.set_text(&"TEXT_TEST_LOOSE", "Iris")
	check_eq(TSave.save_slot(0), OK, "save: written")
	TSave.new_game()
	check(state.flag(SWITCH_ON) and state.get_text(TEXT) == "Hugh", "save: a new game is back to the defaults")
	var before: int = reloads
	check_eq(TSave.load_slot(0), OK, "save: loaded")
	check(reloads > before, "save: loading reloads")
	check(not state.flag(SWITCH_ON), "save: an off over a default that is on comes back")
	check(state.flag(SWITCH_OFF), "save: a flag that is on comes back")
	check_eq(state.get_var(NUMBER), 42, "save: a number comes back")
	check_eq(state.get_text(TEXT), "Bianca", "save: a text comes back")
	check_eq(state.get_text(&"TEXT_TEST_LOOSE"), "Iris", "save: a text nobody defined comes back")
	var written: Dictionary = state.write()
	var flags_off: PackedStringArray = PackedStringArray(written["flags_off"])
	var texts: Dictionary = written["texts"]
	check(flags_off.has(String(SWITCH_ON)) and texts.has(String(TEXT)), "save: written as flags_off and texts")
	var old: TGameState = TGameState.new()
	old.read({"flags": PackedStringArray(["FLAG_X"]), "vars": {"VAR_Y": 3}})
	check(old.flag(&"FLAG_X") and old.get_var(&"VAR_Y") == 3 and old.flag(SWITCH_ON), "save: an older save without flags_off or texts loads")
	TSave.new_game()


func _program(body: String) -> TPksProgram:
	var program: TPksProgram = TPksProgram.from_source("script Main {\n%s\n}\n" % body, PATH)
	check(program.error.is_empty(), "the test script compiles (%s)" % program.error)
	return program


func _test_scripts() -> void:
	TSave.new_game()
	var context: TScriptContext = runner.run_program(_program("""
	if (flag(FLAG_TEST_ON)) {
		setvar(VAR_TEST_SEEN, 1)
	}
	clearflag(FLAG_TEST_ON)
	setflag(FLAG_TEST_OFF)
	addvar(VAR_TEST_LEVEL, 3)
	setvar(VAR_TEST_MODE, 4)
	setstringvar(TEXT_TEST_RIVAL, "Lucas")
	setflag(FLAG_TEST_SCRIPT)
	setvar(VAR_TEST_SCRIPT, 12)
	setstringvar(TEXT_TEST_SCRIPT, "Hi")
"""), "Main")
	for i: int in 60:
		if context.done:
			break
		await physics_frame
	check(context.done and context.error.is_empty(), "scripts: the script ran (%s)" % context.error)
	check_eq(TScript.get_var("VAR_TEST_SEEN"), 1, "scripts: flag() reads a default that is on")
	check(not TGameFlags.flag(SWITCH_ON) and TGameFlags.flag(SWITCH_OFF), "scripts: clearflag and setflag on defined flags")
	check_eq(TGameFlags.number(NUMBER), 8, "scripts: addvar starts from the default")
	check_eq(TGameFlags.value(CHOICE), 4, "scripts: setvar on a choice")
	check_eq(TGameFlags.text(TEXT), "Lucas", "scripts: setstringvar on a text")
	check_eq(TGameFlags.undefined_flags(), PackedStringArray(["FLAG_TEST_SCRIPT"]), "scripts: flags nobody defined are listed")
	check(TGameFlags.undefined_vars().has("VAR_TEST_SCRIPT") and TGameFlags.undefined_vars().has("VAR_TEST_SEEN"), "scripts: and variables")
	check_eq(TGameFlags.undefined_texts(), PackedStringArray(["TEXT_TEST_SCRIPT"]), "scripts: and texts")


func _test_running() -> void:
	check(player.player_controller.can_run, "running: the player can run with the default Running Shoes")
	TGameFlags.set_value(TGameFlags.RUNNING, false)
	check(not player.player_controller.can_run, "running: clearing FLAG_SYS_B_DASH stops running at once")
	TGameFlags.set_value(TGameFlags.RUNNING, true)
	check(player.player_controller.can_run, "running: setting it again allows it")
	ProjectSettings.set_setting(TGameFlags.SETTING_PREFIX + String(TGameFlags.RUNNING), false)
	TSave.new_game()
	check(not player.player_controller.can_run, "running: a game can start without the Running Shoes (project setting)")
	ProjectSettings.set_setting(TGameFlags.SETTING_PREFIX + String(TGameFlags.RUNNING), null)
	TSave.new_game()
	check(player.player_controller.can_run, "running: back to the default")


func _child(entries: Array[TDebugMenu.Entry], title: String) -> TDebugMenu.Entry:
	for entry: TDebugMenu.Entry in entries:
		if entry.text() == title:
			return entry
	return null


func _titles(entries: Array[TDebugMenu.Entry]) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for entry: TDebugMenu.Entry in entries:
		out.append(entry.text())
	return out


func _test_debug_menu() -> void:
	TSave.new_game()
	TDebugMenu.ignore_debug_build = false
	var flags: TDebugMenu.Entry = TDebugMenu.entry(TDebugFlags.ENTRY)
	check(flags != null and flags.is_menu() and flags.section == TDebugBuiltin.SECTION_GAME, "debug: Flags is an entry of the Game section")
	if flags == null:
		return
	var top: Array[TDebugMenu.Entry] = flags.children()
	check(_child(top, "Player") != null and _child(top, "Game") != null and _child(top, "Script flags") != null, "debug: one entry per section and Script flags (%s)" % ", ".join(_titles(top)))
	var section: TDebugMenu.Entry = _child(top, "Game")
	var rows: Array[TDebugMenu.Entry] = section.children()
	check_eq(rows.size(), 6, "debug: the section lists its five flags and Reset to default")
	var on_row: TDebugMenu.Entry = rows[0]
	check(not on_row.is_menu() and on_row.status_text() == "On", "debug: a switch shows its value")
	on_row.action.call()
	check(not TGameFlags.flag(SWITCH_ON) and on_row.status_text() == "Off *", "debug: choosing a switch flips it and marks the change")
	var number_row: TDebugMenu.Entry = rows[2]
	check(number_row.is_menu() and number_row.status_text() == "5", "debug: a number opens an editor and shows its value")
	var editor: Array[TDebugMenu.Entry] = number_row.children()
	var editor_titles: PackedStringArray = _titles(editor)
	check_eq(editor_titles, PackedStringArray(["VAR_TEST_LEVEL", "-10", "-1", "+1", "+10", "Minimum (1)", "Maximum (100)", "Set to 25", "Set to 75", "Reset to default (5)"]), "debug: steps, minimum, maximum, presets and the default")
	editor[4].action.call()
	editor[3].action.call()
	check_eq(TGameFlags.number(NUMBER), 16, "debug: +10 then +1")
	editor[1].action.call()
	editor[1].action.call()
	check_eq(TGameFlags.number(NUMBER), 1, "debug: -10 stops at the minimum")
	editor[6].action.call()
	check_eq(TGameFlags.number(NUMBER), 100, "debug: maximum")
	editor[7].action.call()
	check_eq(TGameFlags.number(NUMBER), 25, "debug: a preset")
	check_eq(editor[0].status_text(), "default: 5", "debug: the first row tells the default")
	editor[9].action.call()
	check(TGameFlags.number(NUMBER) == 5 and not TSave.state().has_var(NUMBER), "debug: reset forgets the value")
	var choices: Array[TDebugMenu.Entry] = rows[3].children()
	check_eq(_titles(choices), PackedStringArray(["VAR_TEST_MODE", "Off", "On", "current", "Reset to default (On)"]), "debug: a choice lists its values")
	check(choices[2].status_text() == "current" and choices[1].status_text() == "", "debug: the current choice is marked")
	choices[3].action.call()
	check_eq(TGameFlags.value(CHOICE), 4, "debug: choosing a value sets it")
	var text_row: TDebugMenu.Entry = rows[4]
	check(not text_row.is_menu() and text_row.status_text() == "\"Hugh\"", "debug: a text shows its value")
	text_row.action.call()
	await _frames(3)
	var keyboard: TGameScreen = TGameScreens.top()
	check(keyboard != null and keyboard.screen_id == &"name_input", "debug: a text opens the text entry")
	if keyboard != null:
		check_eq(str(keyboard.args.get("text")), "Hugh", "debug: with the current text")
		TGameScreens.close(keyboard, "Cheren")
	check_eq(TGameFlags.text(TEXT), "Cheren", "debug: the text accepted becomes the value")
	var resets: Array[TDebugMenu.Entry] = rows[5].children()
	check_eq(_titles(resets), PackedStringArray(["Reset FLAG_TEST_ON", "Reset VAR_TEST_MODE", "Reset TEXT_TEST_RIVAL", "Reset the whole section"]), "debug: Reset to default lists what changed")
	resets[0].action.call()
	check(TGameFlags.flag(SWITCH_ON), "debug: one flag back to its default")
	resets[3].action.call()
	check(TGameFlags.value(CHOICE) == 1 and TGameFlags.text(TEXT) == "Hugh", "debug: the whole section back to its defaults")
	check_eq(_titles(rows[5].children()), PackedStringArray(["Everything is at its default"]), "debug: nothing left to reset")
	await _test_debug_scripts(_child(top, "Script flags"))
	await _test_debug_screen(flags)


func _test_debug_scripts(scripts: TDebugMenu.Entry) -> void:
	check_eq(_titles(scripts.children()), PackedStringArray(["No flag set by scripts yet"]), "debug: Script flags says when there is nothing")
	TSave.state().set_flag(&"FLAG_TEST_SCRIPT")
	TSave.state().set_var(&"VAR_TEST_SCRIPT", 12)
	TSave.state().set_text(&"TEXT_TEST_SCRIPT", "Hi")
	var list: Array[TDebugMenu.Entry] = scripts.children()
	check_eq(_titles(list), PackedStringArray(["FLAG_TEST_SCRIPT", "VAR_TEST_SCRIPT", "TEXT_TEST_SCRIPT"]), "debug: Script flags lists flags, variables and texts nobody defined")
	check(list[0].section == TDebugFlags.SECTION_RAW_FLAGS and list[1].section == TDebugFlags.SECTION_RAW_VARS and list[2].section == TDebugFlags.SECTION_RAW_TEXTS, "debug: under their headers")
	list[0].action.call()
	check(not TSave.state().flag(&"FLAG_TEST_SCRIPT"), "debug: a script's flag can be turned off")
	var editor: Array[TDebugMenu.Entry] = list[1].children()
	editor[3].action.call()
	check_eq(TSave.state().get_var(&"VAR_TEST_SCRIPT"), 13, "debug: a script's variable can be changed")
	check_eq(editor[6].text(), "Maximum (65535)", "debug: within 16 bits")
	editor[editor.size() - 1].action.call()
	check(not TSave.state().has_var(&"VAR_TEST_SCRIPT"), "debug: and forgotten")
	TSave.state().set_flag(&"FLAG_TEST_SCRIPT")
	await _frames(1)


func _test_debug_screen(flags: TDebugMenu.Entry) -> void:
	TGameScreens.close_all()
	var menu: TDebugScreen = TGameScreens.open(self, TDebugMenu.SCREEN_ID, {TDebugMenu.ARG_MENU: flags}) as TDebugScreen
	await _frames(3)
	check(menu != null and menu.entry_rows.size() >= 3, "screen: the Flags menu opens")
	if menu == null:
		return
	var headers: int = 0
	for child: Node in menu.rows.get_children():
		if child is TDebugSectionHeader:
			headers += 1
	check_eq(headers, 2, "screen: headers for game flags and script flags")
	var game_row: TDebugEntryRow = null
	for row: TDebugEntryRow in menu.entry_rows:
		if row.entry.text() == "Game":
			game_row = row
	check(game_row != null, "screen: the Game section is a row")
	if game_row == null:
		return
	game_row.choose()
	await _frames(3)
	var section_menu: TDebugScreen = TGameScreens.top() as TDebugScreen
	check(section_menu != null and section_menu != menu, "screen: a section opens its own menu")
	if section_menu == null:
		return
	var first: TDebugEntryRow = section_menu.entry_rows[0]
	check_eq(first.status_label.text if first.status_label != null else "", "On", "screen: the row shows the value")
	first.choose()
	await _frames(1)
	check(not TGameFlags.flag(SWITCH_ON), "screen: choosing the row flips the flag")
	check_eq(first.status_label.text if first.status_label != null else "", "Off *", "screen: and the row shows the new value")
	check_eq(section_menu.status_label.text if section_menu.status_label != null else "", "FLAG_TEST_ON = Off", "screen: the menu says what changed")
	TGameScreens.close_all()
	await _frames(2)
