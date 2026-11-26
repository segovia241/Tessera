extends TTest
## The runtime's screen commands (`TScreenScript`): `openscreen` opens a registered screen and waits,
## with its result in VAR_RESULT; `nameplayer` and `namebox` keep what was written; `placename` shows
## the place name banner.

var map: TesseraMap = null
var runner: TesseraMapScripts = null


func run() -> void:
	TSettings.user_path = OS.get_environment("HOME").path_join(".cache/tessera_tests/screen_script/settings.cfg")
	TGameBoot.ensure()
	TSave.new_game()
	TScript.clear_memory()
	map = TScriptFixtures.town("")
	root.add_child(map)
	current_scene = map
	await _frames(3)
	runner = TesseraMapScripts.of(map, true)
	await _frames(2)
	for command: String in ["openscreen", "nameplayer", "namebox", "placename"]:
		check(TScript.has_command(command) and not TScript.is_stub(command), "boot: %s is registered" % command)
	await _test_open_screen()
	await _test_names()
	await _test_place_name()
	TGameScreens.close_all()
	map.queue_free()
	await _frames(2)


func _frames(count: int) -> void:
	for i: int in count:
		await physics_frame


func _until(condition: Callable, limit: int = 300) -> bool:
	var frames: int = 0
	while frames < limit and not condition.call():
		await physics_frame
		frames += 1
	return condition.call()


func _start(body: String) -> TScriptContext:
	var program: TPksProgram = TPksProgram.from_source("script Main {\n%s\n}\n" % body, "res://screen_script.pks")
	return runner.run_program(program, "Main")


func _close_top(result: Variant) -> void:
	var top: TGameScreen = TGameScreens.top()
	if top != null:
		TGameScreens.close(top, result)


func _test_open_screen() -> void:
	var context: TScriptContext = _start("openscreen(\"options\")\nsetvar(VAR_TEST_AFTER, 1)")
	check(await _until(func() -> bool: return TGameScreens.is_open(&"options")), "openscreen: the screen opens")
	var top: TGameScreen = TGameScreens.top()
	check(top != null and top.args.get("map") == map, "openscreen: with the map in args.map")
	await _frames(5)
	check(runner.is_running() and TScript.get_var("VAR_TEST_AFTER") == 0, "openscreen: the script waits while it is open")
	_close_top(3)
	await _until(func() -> bool: return not runner.is_running())
	check(not runner.is_running() and TScript.get_var("VAR_TEST_AFTER") == 1, "openscreen: and goes on when it closes")
	check_eq(TScript.get_var("VAR_RESULT"), 3, "openscreen: a number result is VAR_RESULT")
	check(context.error.is_empty(), "openscreen: no error")
	_start("openscreen(options)")
	await _until(func() -> bool: return TGameScreens.is_open(&"options"))
	_close_top("chosen")
	await _until(func() -> bool: return not runner.is_running())
	check_eq(TScript.get_var("VAR_RESULT"), 1, "openscreen: a bare id works, and another result is 1")
	_start("openscreen(\"options\")")
	await _until(func() -> bool: return TGameScreens.is_open(&"options"))
	_close_top(null)
	await _until(func() -> bool: return not runner.is_running())
	check_eq(TScript.get_var("VAR_RESULT"), 0, "openscreen: cancelled is 0")
	var missing: TScriptContext = _start("openscreen(\"no_such_screen\")\nsetvar(VAR_TEST_MISSING, 1)")
	await _until(func() -> bool: return not runner.is_running())
	check(not missing.error.is_empty() and TScript.get_var("VAR_TEST_MISSING") == 1 and not TGameScreens.any_open(), "openscreen: an unknown screen is reported and the script goes on")


func _test_names() -> void:
	TSave.state().player_name = "Old"
	_start("nameplayer")
	check(await _until(func() -> bool: return TGameScreens.is_open(&"name_input")), "nameplayer: the text entry opens")
	check_eq(str(TGameScreens.top().args.get("text", "")), "Old", "nameplayer: with the current name")
	_close_top("Red")
	await _until(func() -> bool: return not runner.is_running())
	check(TSave.state().player_name == "Red" and TScript.get_var("VAR_RESULT") == 1, "nameplayer: keeps the name written")
	_start("nameplayer")
	await _until(func() -> bool: return TGameScreens.is_open(&"name_input"))
	_close_top(null)
	await _until(func() -> bool: return not runner.is_running())
	check(TSave.state().player_name == "Red" and TScript.get_var("VAR_RESULT") == 0, "nameplayer: cancelled keeps the old name")
	_start("setstringvar(TEXT_TEST_BOX, \"Box 1\")\nnamebox(TEXT_TEST_BOX)")
	check(await _until(func() -> bool: return TGameScreens.is_open(&"name_input")), "namebox: the text entry opens")
	check_eq(str(TGameScreens.top().args.get("text", "")), "Box 1", "namebox: with the saved text")
	_close_top("Party")
	await _until(func() -> bool: return not runner.is_running())
	check_eq(TScript.get_text("TEXT_TEST_BOX"), "Party", "namebox: keeps the name in the text")
	var unnamed: TScriptContext = _start("namebox")
	await _until(func() -> bool: return not runner.is_running())
	check(not unnamed.error.is_empty() and not TGameScreens.any_open(), "namebox: needs a text name")


func _test_place_name() -> void:
	TPlaceName.reset()
	_start("placename(\"Somewhere\")")
	await _until(func() -> bool: return not runner.is_running())
	var shown: bool = await _until(func() -> bool: return TPlaceName.popup() != null and TPlaceName.popup().visible, 120)
	check(shown, "placename: the banner shows the text given")
	var nameless: TScriptContext = _start("placename")
	await _until(func() -> bool: return not runner.is_running())
	check(not nameless.error.is_empty(), "placename: a map without a place name is reported")
