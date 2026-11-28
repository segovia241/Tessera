extends TTest

const PATH: String = "res://tests/vm.pks"

var map: TesseraMap = null
var runner: TesseraMapScripts = null
var player: TesseraPlayer = null
var guard: TesseraActor = null


func run() -> void:
	TSettings.user_path = OS.get_environment("HOME").path_join(".cache/tessera_tests/script/settings.cfg")
	TGameBoot.ensure()
	TMessage.set_style(null)
	TSettings.set_value(TSettings.TEXT_SPEED, 2, false)
	_test_registry()
	_test_values()
	await _fresh()
	await _test_flow()
	await _test_flags_and_vars()
	await _test_waits_and_errors()
	await _test_registered_commands()
	await _fresh()
	await _test_messages()
	await _test_choices()
	await _fresh()
	await _test_lock_and_facing()
	await _test_movement()
	await _fresh()
	await _test_objects()
	await _test_sound_and_fades()
	await _test_warp()
	_release_pad()
	map.queue_free()
	await _frames(2)


func _fresh() -> void:
	if map != null:
		map.queue_free()
		await _frames(2)
	TGameScreens.close_all()
	TSave.new_game()
	TScript.clear_memory()
	TMessage.clear_text_vars()
	TScript.rng.seed = 1234
	map = TScriptFixtures.town("")
	root.add_child(map)
	current_scene = map
	await _frames(3)
	runner = TesseraMapScripts.of(map)
	player = TScriptFixtures.player_of(map)
	guard = TScriptFixtures.named(map, "Guard")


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


func _release_pad() -> void:
	for pad: int in [TPad.A, TPad.B, TPad.DPAD_UP, TPad.DPAD_DOWN]:
		_event(pad, false)


func _until(condition: Callable, limit: int = 900) -> int:
	var frames: int = 0
	while frames < limit and not condition.call():
		await physics_frame
		frames += 1
	return frames


func _program(body: String, extra: String = "") -> TPksProgram:
	var program: TPksProgram = TPksProgram.from_source("script Main {\n%s\n}\n%s" % [body, extra], PATH)
	check(program.error.is_empty(), "the test script compiles (%s)" % program.error)
	return program


func _start(body: String, target: TesseraActor = null, extra: String = "") -> TScriptContext:
	return runner.run_program(_program(body, extra), "Main", target)


func _run(body: String, target: TesseraActor = null, extra: String = "") -> TScriptContext:
	var context: TScriptContext = _start(body, target, extra)
	await _until(func() -> bool: return context.done and not runner.is_running())
	return context


func _printed() -> bool:
	var box: TMessageScreen = TMessage.box()
	return box != null and box.is_printed()


func _shown() -> String:
	var box: TMessageScreen = TMessage.box()
	return box.text.shown_text() if box != null else ""


func _var(var_name: String) -> int:
	return TScript.get_var(var_name)


func _test_registry() -> void:
	check(TScript.has_command("msgbox") and TScript.has_command("goto_if_ge") and TScript.has_command("warp"), "registry: the core commands are registered")
	check(TScript.has_command("choosestarter") and TScript.is_stub("choosestarter") and not TScript.is_stub("msgbox"), "registry: commands of other systems are stubs")
	check(TScript.has_command("giveitem") and not TScript.is_stub("giveitem"), "registry: the runtime's inventory implements the item commands")
	var unlisted: PackedStringArray = PackedStringArray()
	for stub: String in TScript.stub_names():
		if not TScriptStubs.COMMANDS.has(stub):
			unlisted.append(stub)
	check(unlisted.is_empty() and not TScript.stub_names().is_empty(), "registry: every stub is one of TScriptStubs.COMMANDS (%s)" % ", ".join(unlisted))
	for command: String in TScriptStubs.COMMANDS:
		check(TScript.has_command(command), "registry: %s is registered (a stub or a system's)" % command)
	for command: String in ["end", "return", "goto", "call", "compare", "setflag", "setvar", "random", "lock", "release", "faceplayer",
			"applymovement", "waitmovement", "delay", "playse", "playbgm", "fadescreen", "warp", "special", "multichoice", "yesnobox"]:
		check(TScript.has_command(command) and not TScript.is_stub(command), "registry: %s is implemented" % command)
	check(TBootCheck.booted_script(), "registry: the script boot ran")


func _test_values() -> void:
	TSave.new_game()
	TScript.clear_memory()
	check_eq(TScript.value("12"), 12, "values: decimal")
	check_eq(TScript.value("0x1F"), 31, "values: hexadecimal")
	check_eq(TScript.value("-3"), -3, "values: negative")
	check_eq(TScript.value("MSGBOX_YESNO"), 5, "values: pokeemerald constants")
	check_eq(TScript.value("TRUE") + TScript.value("YES"), 2, "values: TRUE and YES")
	check_eq(TScript.value("(2 + 3) * 4"), 20, "values: expressions")
	check_eq(TScript.value("MSGBOX_NPC | 8"), 10, "values: constants in expressions")
	TScript.set_var("VAR_BASE", 40)
	check_eq(TScript.value("VAR_BASE"), 40, "values: a variable name is read")
	check_eq(TScript.value("VAR_BASE + 2"), 42, "values: variables in expressions")
	check_eq(TScript.raw_value("7"), 7, "values: raw value of a number")
	TScript.register_constant("MY_CONSTANT", 77)
	check_eq(TScript.value("MY_CONSTANT"), 77, "values: registered constants")
	TScript.set_var("VAR_SAVED", 65535 + 2)
	check_eq(TScript.get_var("VAR_SAVED"), 1, "vars: 16 bits, wrapping")
	check_eq(TSave.state().get_var(&"VAR_SAVED"), 1, "vars: VAR_* live in the save")
	TScript.set_var("VAR_TEMP_3", 5)
	TScript.set_var("VAR_RESULT", 9)
	check(TSave.state().get_var(&"VAR_TEMP_3") == 0 and TSave.state().get_var(&"VAR_RESULT") == 0, "vars: temporary and result variables are not saved")
	check_eq(TScript.get_var("0x800D"), 9, "vars: 0x800D is VAR_RESULT")
	TScript.set_var("0x8004", 3)
	check_eq(TScript.get_var("VAR_0x8004"), 3, "vars: special variables by number")
	TScript.set_var("0x4001", 6)
	check_eq(TSave.state().get_var(&"VAR_0x4001"), 6, "vars: 0x4000 variables are saved")
	TScript.clear_temp()
	check(TScript.get_var("VAR_TEMP_3") == 0 and TScript.get_var("VAR_RESULT") == 9, "vars: clear_temp forgets only VAR_TEMP_*")
	TScript.set_flag("FLAG_DONE", true)
	TScript.set_flag("FLAG_TEMP_SEEN", true)
	check(TSave.state().flag(&"FLAG_DONE") and not TSave.state().flag(&"FLAG_TEMP_SEEN"), "flags: FLAG_* are saved, FLAG_TEMP_* are not")
	check(TSave.state().map_flag(&"FLAG_TEMP_SEEN") and TScript.get_flag("FLAG_TEMP_SEEN"), "flags: FLAG_TEMP_* are the map flags of the save")
	TSave.state().clear_map_flags()
	check(not TScript.get_flag("FLAG_TEMP_SEEN") and TScript.get_flag("FLAG_DONE"), "flags: map flags go when a map starts")
	TScript.set_flag("FLAG_DONE", false)
	check(not TScript.get_flag("FLAG_DONE"), "flags: cleared")
	TScript.set_trainer_defeated("TRAINER_TEO", true)
	check(TScript.trainer_defeated("TRAINER_TEO") and not TScript.get_flag("TRAINER_TEO"), "trainers: defeated trainers are kept apart from flags")
	var held: Array[int] = [5]
	TScript.register_var("VAR_HOOKED", func() -> int: return held[0], func(v: int) -> void: held[0] = v)
	TScript.set_var("VAR_HOOKED", 8)
	check(held[0] == 8 and TScript.get_var("VAR_HOOKED") == 8, "vars: a registered variable goes through its getter and setter")
	TScript.unregister_var("VAR_HOOKED")


func _test_flow() -> void:
	var context: TScriptContext = await _run("""
	setvar(VAR_A, 1)
	goto(Skip)
	setvar(VAR_A, 99)
Skip:
	call(Sub)
	call(Sub)
	addvar(VAR_A, 100)
	end
	setvar(VAR_A, 77)
""", null, "script Sub {\n\taddvar(VAR_A, 10)\n\treturn\n}\n")
	check_eq(_var("VAR_A"), 121, "flow: goto skips, call returns, end stops")
	check(context.done and context.error.is_empty(), "flow: finished without errors")
	await _run("""
	setvar(VAR_N, 0)
	setvar(VAR_SUM, 0)
	while (var(VAR_N) < 5) {
		addvar(VAR_N, 1)
		if (var(VAR_N) == 3) {
			continue
		}
		addvar(VAR_SUM, 3)
	}
	if (var(VAR_SUM) >= 12 && !flag(FLAG_NOPE)) {
		setvar(VAR_KIND, 1)
	} elif (var(VAR_SUM) > 100) {
		setvar(VAR_KIND, 2)
	} else {
		setvar(VAR_KIND, 3)
	}
	switch (var(VAR_N)) {
		case 4: setvar(VAR_CASE, 40)
		case 5: setvar(VAR_CASE, 50)
		default: setvar(VAR_CASE, 1)
	}
""")
	check_eq(_var("VAR_N"), 5, "flow: while loop")
	check_eq(_var("VAR_SUM"), 12, "flow: continue skips the rest of the loop")
	check_eq(_var("VAR_KIND"), 1, "flow: if with && and !")
	check_eq(_var("VAR_CASE"), 50, "flow: switch")
	await _run("""
	setvar(VAR_X, 3)
	compare(VAR_X, 3)
	goto_if_eq(Equal)
	setvar(VAR_OUT, 1)
	end
Equal:
	setvar(VAR_OUT, 2)
	goto_if_lt(VAR_X, 10, Less)
	end
Less:
	addvar(VAR_OUT, 10)
	compare_var_to_value(VAR_X, 2)
	call_if_gt(Sub)
	checkflag(FLAG_NOPE)
	goto_if(1, Never)
	setflag(FLAG_YES)
	checkflag(FLAG_YES)
	call_if(1, Sub)
	goto_if_set(FLAG_YES, Done)
Never:
	setvar(VAR_OUT, 0)
Done:
	call_if_unset(FLAG_YES, Sub)
	call_if_set(FLAG_YES, Sub)
	goto_if_unset(FLAG_NOPE, Last)
	setvar(VAR_OUT, 0)
Last:
	end
""", null, "script Sub {\n\taddvar(VAR_OUT, 100)\n\treturn\n}\n")
	check_eq(_var("VAR_OUT"), 312, "flow: compare with goto_if and call_if in every form")
	await _run("call(Deep)", null, "script Deep {\n\taddvar(VAR_DEPTH, 1)\n\tcall(Deep)\n\treturn\n}\n")
	check_eq(_var("VAR_DEPTH"), TScriptContext.MAX_STACK, "flow: calls nest up to 20 deep")
	await _run("""
	random(4)
	copyvar(VAR_R1, VAR_RESULT)
	random(1)
	copyvar(VAR_R2, VAR_RESULT)
""")
	check(_var("VAR_R1") >= 0 and _var("VAR_R1") < 4 and _var("VAR_R2") == 0, "flow: random stays under its limit")


func _test_flags_and_vars() -> void:
	await _run("""
	setvar(VAR_A, 5)
	setvar(VAR_B, VAR_A)
	copyvar(VAR_C, VAR_A)
	setorcopyvar(VAR_D, VAR_A)
	setorcopyvar(VAR_E, 9)
	subvar(VAR_A, 2)
	subvar(VAR_C, VAR_E)
	addvar(VAR_E, 0x10)
	setflag(FLAG_ONE)
	setflag(FLAG_TWO)
	clearflag(FLAG_TWO)
	settrainerflag(TRAINER_ANA)
	settrainerflag(TRAINER_LEO)
	cleartrainerflag(TRAINER_LEO)
	if (defeated(TRAINER_ANA) && !defeated(TRAINER_LEO)) {
		setvar(VAR_T, 1)
	}
	setstringvar(TEXT_RIVAL, "Hugh")
	bufferstringvar(STR_VAR_2, TEXT_RIVAL)
	bufferstringvar(STR_VAR_3, TEXT_NOBODY)
""")
	check_eq(TScript.get_text("TEXT_RIVAL"), "Hugh", "texts: setstringvar stores a text in the save")
	check_eq(TSave.state().get_text(&"TEXT_RIVAL"), "Hugh", "texts: kept by TGameState")
	check_eq(TMessage.text_var("STR_VAR_2"), "Hugh", "texts: bufferstringvar copies it to a buffer")
	check_eq(TMessage.text_var("STR_VAR_3"), "", "texts: a text never set is empty")
	check_eq(TMessage.format("{TEXT_RIVAL} waits."), "Hugh waits.", "texts: {TEXT_X} in a message shows the text")
	check_eq(_var("VAR_A"), 3, "vars: setvar and subvar")
	check_eq(_var("VAR_B"), 0, "vars: setvar takes its value as a literal, a variable name counts as 0")
	check_eq(_var("VAR_C"), 65532, "vars: subvar reads a variable and wraps below zero")
	check_eq(_var("VAR_D"), 5, "vars: setorcopyvar copies a variable")
	check_eq(_var("VAR_E"), 25, "vars: setorcopyvar sets a number, addvar adds hexadecimal")
	check(TScript.get_flag("FLAG_ONE") and not TScript.get_flag("FLAG_TWO"), "flags: setflag and clearflag")
	check_eq(_var("VAR_T"), 1, "trainers: settrainerflag, cleartrainerflag and defeated()")


func _test_waits_and_errors() -> void:
	var context: TScriptContext = _start("setvar(VAR_W, 1)\ndelay(20)\nsetvar(VAR_W, 2)")
	check(player.player_controller.is_locked(), "waits: the player is locked while a script runs")
	await _frames(1)
	await _frames(15)
	check(_var("VAR_W") == 1 and not context.done, "waits: delay holds the script")
	var frames: int = await _until(func() -> bool: return _var("VAR_W") == 2, 60)
	check(frames >= 3 and frames <= 7, "waits: delay(20) lasts 20 frames (%d more)" % frames)
	await _until(func() -> bool: return not runner.is_running(), 10)
	check(not player.player_controller.is_locked(), "waits: the player is free when the script ends")
	context = await _run("setvar(VAR_W, 3)\nnotacommand(1, 2)\nsetvar(VAR_W, 4)")
	check_eq(_var("VAR_W"), 4, "errors: an unknown command is skipped")
	check_eq(context.error, "%s:3: unknown command 'notacommand' (TScript.register)" % PATH, "errors: reported with file and line")
	context = await _run("goto(Nowhere)\nsetvar(VAR_W, 5)")
	check(context.error.contains(":2: there is no label 'Nowhere'") and _var("VAR_W") == 5, "errors: a missing label is reported and the script goes on")
	context = await _run("choosestarter()\ncopyvar(VAR_W, VAR_RESULT)\naddvar(VAR_W, 6)")
	check(context.error.contains("the command 'choosestarter' is not available"), "stubs: a stub reports that it is not available")
	check_eq(_var("VAR_W"), 6, "stubs: the script goes on with VAR_RESULT 0")
	context = await _run("special(HealPlayerParty)\nspecial(NoSuchSpecial)")
	check(context.error.contains("unknown special 'NoSuchSpecial'"), "specials: unknown ones are reported")
	var loaded: TPksProgram = _program("setvar(VAR_W, 8)\ndelay(600)\nmsgbox(\"x\")\nsetvar(VAR_W, 9)")
	var immediate: TScriptContext = runner.run_immediate(loaded, "Main")
	check(immediate.done and _var("VAR_W") == 9 and not TMessage.is_open(), "immediate: runs to the end at once, without waits or messages")
	check(not runner.is_running() and not player.player_controller.is_locked(), "immediate: nothing is left running")
	check_eq(TScript.load_program("res://tests/fixtures/script/missing.pks", true).error, "res://tests/fixtures/script/missing.pks: file not found", "programs: a missing file is an error")
	check(runner.run("Whatever") == null, "programs: a map without a script file cannot run a bare label")
	context = runner.run("%s:Town_Trigger" % TScriptFixtures.TOWN)
	check(context != null and context.program.path == TScriptFixtures.TOWN, "programs: a label can name its file")
	await _until(func() -> bool: return not runner.is_running(), 200)
	check(TScript.get_flag("FLAG_TOWN_TRIGGERED"), "programs: and it runs")
	check(TScript.load_program(TScriptFixtures.TOWN) == TScript.load_program(TScriptFixtures.TOWN), "programs: compiled once")


func _test_registered_commands() -> void:
	var calls: Array[PackedStringArray] = []
	var gate: Array[bool] = [false]
	var wait_gate: Callable = func() -> bool: return gate[0]
	var give: Callable = func(_ctx: TScriptContext, args: PackedStringArray) -> Variant:
		calls.append(args)
		TScript.set_var("VAR_RESULT", 1)
		return wait_gate
	TScript.register("giveitem", give)
	check(not TScript.is_stub("giveitem"), "register: a module's command replaces the stub")
	var context: TScriptContext = _start("giveitem(ITEM_POTION, 2)\ncopyvar(VAR_G, VAR_RESULT)\naddvar(VAR_G, 1)")
	await _frames(5)
	check_eq(calls, [PackedStringArray(["ITEM_POTION", "2"])] as Array[PackedStringArray], "register: the handler gets the arguments as text")
	check(not context.done and _var("VAR_G") == 0, "register: a Callable makes the script wait")
	gate[0] = true
	await _until(func() -> bool: return not runner.is_running(), 20)
	check_eq(_var("VAR_G"), 2, "register: it goes on when the Callable returns true")
	var stop: Callable = func(ctx: TScriptContext, _args: PackedStringArray) -> Variant:
		ctx.data["stopped"] = true
		return TScriptContext.STOP
	TScript.register("stophere", stop)
	context = await _run("stophere\nsetvar(VAR_G, 50)")
	check(context.done and context.data.has("stopped") and _var("VAR_G") == 2, "register: STOP ends the script")
	TScript.register_special("CountSteps", func(_ctx: TScriptContext) -> Variant: return 321)
	await _run("specialvar(VAR_STEPS, CountSteps)\nspecialvar(VAR_FACE, GetPlayerFacingDirection)")
	check_eq(_var("VAR_STEPS"), 321, "specials: specialvar stores what the special returns")
	check_eq(_var("VAR_FACE"), player.actor.facing, "specials: GetPlayerFacingDirection")
	TScript.unregister_special("CountSteps")
	TScript.register_stub("giveitem")
	TScript.unregister("stophere")
	check(TScript.is_stub("giveitem") and not TScript.has_command("stophere"), "register: stubs and removals")


func _test_messages() -> void:
	var context: TScriptContext = _start("msgbox(\"One\")\nsetvar(VAR_M, 1)\ndelay(20)\nmsgbox(\"Two.\\pThree\")\nsetvar(VAR_M, 2)\ndelay(20)\nsetvar(VAR_M, 3)")
	await _until(_printed)
	check_eq(_shown(), "One", "msgbox: the text is printed")
	await _frames(10)
	check(_var("VAR_M") == 0 and not context.done, "msgbox: it waits for a press")
	await _press(TPad.A)
	check_eq(_var("VAR_M"), 1, "msgbox: the press lets the script go on")
	check(TMessage.is_open() and _shown() == "One", "msgbox: the box stays open, as in pokeemerald")
	await _until(func() -> bool: return _shown().begins_with("Two"))
	await _until(func() -> bool: return TMessage.box().text.is_prompting())
	check(_var("VAR_M") == 1 and _shown() == "Two.", "msgbox: the next message uses the same box and pages")
	await _press(TPad.A)
	await _until(_printed)
	check_eq(_shown(), "Three", "msgbox: second page")
	await _frames(3)
	await _press(TPad.B)
	check_eq(_var("VAR_M"), 2, "msgbox: cancel also goes on")
	check(TMessage.is_open(), "msgbox: still open while the script goes on")
	await _until(func() -> bool: return not runner.is_running())
	check(_var("VAR_M") == 3 and not TMessage.is_open(), "msgbox: the end of the script closes the box")
	check(not TGameScreens.any_open() and not player.player_controller.is_locked(), "msgbox: nothing is left open or locked")
	context = _start("msgbox(\"Auto\", MSGBOX_AUTOCLOSE)\nsetvar(VAR_M, 4)\ndelay(10)")
	await _until(_printed)
	await _frames(3)
	await _press(TPad.A)
	check(not TMessage.is_open() and _var("VAR_M") == 4, "msgbox: MSGBOX_AUTOCLOSE closes on the press")
	await _until(func() -> bool: return not runner.is_running())
	guard.facing = TDir.DOWN
	guard.actor.facing = TDir.DOWN
	context = _start("msgbox(\"Hi.\", MSGBOX_NPC)\nsetvar(VAR_M, 5)\ndelay(5)", guard)
	await _until(_printed)
	check_eq(guard.actor.facing, TDir.LEFT, "msgbox: MSGBOX_NPC turns the character to the player")
	check(TScriptFixtures.named(map, "Walker").actor.controller.paused, "msgbox: MSGBOX_NPC locks")
	await _frames(3)
	await _press(TPad.A)
	check(not TMessage.is_open() and _var("VAR_M") == 5, "msgbox: MSGBOX_NPC closes and goes on")
	check(not TScriptFixtures.named(map, "Walker").actor.controller.paused, "msgbox: MSGBOX_NPC releases")
	await _until(func() -> bool: return not runner.is_running())
	context = _start("msgbox(\"A sign.\", MSGBOX_SIGN)")
	await _until(_printed)
	await _frames(3)
	await _press(TPad.A)
	await _until(func() -> bool: return not runner.is_running())
	check(not TMessage.is_open(), "msgbox: MSGBOX_SIGN")
	context = _start("message(\"Held\")\nsetvar(VAR_M, 6)\nwaitmessage\nsetvar(VAR_M, 7)\nwaitbuttonpress\nsetvar(VAR_M, 8)\nclosemessage\ndelay(10)\nsetvar(VAR_M, 9)")
	await _frames(2)
	check(_var("VAR_M") == 6 and TMessage.is_open(), "message: does not wait")
	await _until(_printed)
	await _frames(2)
	check_eq(_var("VAR_M"), 7, "waitmessage: waits for the text")
	await _frames(10)
	check_eq(_var("VAR_M"), 7, "waitbuttonpress: waits")
	await _press(TPad.A)
	check(_var("VAR_M") >= 8 and not TMessage.is_open(), "waitbuttonpress and closemessage")
	await _until(func() -> bool: return not runner.is_running())
	TMessage.player_name = "Noa"
	context = _start("setvar(VAR_M, 42)\nbufferstring(STR_VAR_1, \"Potion\")\nbuffernumberstring(STR_VAR_2, VAR_M)\nmsgbox(\"{PLAYER} got {STR_VAR_1} x{STR_VAR_2}!\")")
	await _until(_printed)
	check_eq(_shown(), "Noa got Potion x42!", "buffers: bufferstring, buffernumberstring and {PLAYER}")
	await _frames(3)
	await _press(TPad.A)
	await _until(func() -> bool: return not runner.is_running())
	TMessage.player_name = ""
	var loud: TMessageStyle = TMessageStyle.new()
	loud.line_height = 28
	TMessage.register_style(&"loud", loud)
	context = _start("msgstyle(\"loud\")\nmessage(\"Styled\")\nwaitmessage\ndelay(4)\nmsgstyle(\"\")\nmessage(\"Plain\")\nwaitmessage\ndelay(4)")
	await _until(func() -> bool: return _shown() == "Styled")
	check(TMessage.box().style == loud, "msgstyle: the named style is used")
	await _until(func() -> bool: return _shown() == "Plain")
	check(TMessage.box().style == TMessage.style(), "msgstyle: an empty name goes back to the default")
	await _until(func() -> bool: return not runner.is_running())
	TMessage.unregister_style(&"loud")


func _choosing() -> bool:
	var box: TMessageScreen = TMessage.box()
	return box != null and box.is_choosing()


func _test_choices() -> void:
	var context: TScriptContext = _start("msgbox(\"Sure?\", MSGBOX_YESNO)\ncopyvar(VAR_Y, VAR_RESULT)\naddvar(VAR_Y, 10)\ndelay(10)")
	await _until(_choosing)
	check(TMessage.box().choice_count() == 2 and TMessage.box().choice(0).option_text() == "Yes" and _shown() == "Sure?", "yes/no: Yes and No under the question")
	await _press(TPad.A)
	check_eq(_var("VAR_Y"), 11, "yes/no: Yes gives YES")
	check(not TMessage.is_open(), "yes/no: the box closes after the answer")
	await _until(func() -> bool: return not runner.is_running())
	context = _start("msgbox(\"Sure?\", MSGBOX_YESNO)\ncopyvar(VAR_Y, VAR_RESULT)\naddvar(VAR_Y, 20)")
	await _until(_choosing)
	await _press(TPad.DPAD_DOWN)
	await _press(TPad.A)
	check_eq(_var("VAR_Y"), 20, "yes/no: No gives NO")
	await _until(func() -> bool: return not runner.is_running())
	context = _start("if (msgbox(\"Sure?\", MSGBOX_YESNO) == NO) {\n\tsetvar(VAR_Y, 30)\n}")
	await _until(_choosing)
	await _press(TPad.B)
	await _until(func() -> bool: return not runner.is_running())
	check_eq(_var("VAR_Y"), 30, "yes/no: cancel answers No, and msgbox works as a condition")
	context = _start("message(\"Pick.\")\nwaitmessage\nyesnobox(20, 8)\ncopyvar(VAR_Y, VAR_RESULT)")
	await _until(_choosing)
	check_eq(_shown(), "Pick.", "yesnobox: over the open message")
	await _press(TPad.A)
	await _until(func() -> bool: return not runner.is_running())
	check_eq(_var("VAR_Y"), 1, "yesnobox: VAR_RESULT")
	context = _start("multichoice(0, 0, \"Water|Fire|Grass\", FALSE)\ncopyvar(VAR_Y, VAR_RESULT)")
	await _until(_choosing)
	check(TMessage.box().choice_count() == 3 and TMessage.box().choice(1).option_text() == "Fire", "multichoice: options split at |")
	check(not TMessage.box().frame.visible, "multichoice: no text window without a message")
	await _press(TPad.DPAD_DOWN)
	await _press(TPad.DPAD_DOWN)
	await _press(TPad.A)
	await _until(func() -> bool: return not runner.is_running())
	check_eq(_var("VAR_Y"), 2, "multichoice: the index picked")
	context = _start("multichoice(0, 0, \"Water|Fire|Grass\", FALSE)\ncopyvar(VAR_Y, VAR_RESULT)")
	await _until(_choosing)
	await _press(TPad.B)
	await _until(func() -> bool: return not runner.is_running())
	check_eq(_var("VAR_Y"), 127, "multichoice: cancel gives MULTI_B_PRESSED")
	context = _start("multichoicedefault(0, 0, \"Water|Fire|Grass\", 1, TRUE)\ncopyvar(VAR_Y, VAR_RESULT)")
	await _until(_choosing)
	check_eq(TMessage.box().selected_choice(), 1, "multichoicedefault: the cursor starts on the default")
	await _press(TPad.B)
	check(_choosing(), "multichoicedefault: cancel is ignored when asked to")
	var target: Vector2 = TMessage.box().choice(2).get_global_rect().get_center()
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = target
	click.global_position = target
	TGameScreens.host().viewport.push_input(click)
	await _until(func() -> bool: return not runner.is_running())
	check_eq(_var("VAR_Y"), 2, "multichoice: a click picks an option")
	check(not TGameScreens.any_open(), "choices: nothing is left open")


func _test_lock_and_facing() -> void:
	var walker: TesseraActor = TScriptFixtures.named(map, "Walker")
	var context: TScriptContext = _start("lockall\nsetvar(VAR_L, 1)\ndelay(10)\nreleaseall\nsetvar(VAR_L, 2)\ndelay(10)")
	await _until(func() -> bool: return _var("VAR_L") == 1, 60)
	check(walker.actor.controller.paused and guard.actor.controller == null, "lockall: characters stop moving by themselves")
	await _until(func() -> bool: return _var("VAR_L") == 2, 60)
	check(not walker.actor.controller.paused, "releaseall: they move again")
	check(player.player_controller.is_locked(), "releaseall: the player stays locked until the script ends")
	await _until(func() -> bool: return not runner.is_running())
	check(not player.player_controller.is_locked(), "end: the player is free")
	walker.actor.controller.paused = true
	context = await _run("lockall\nreleaseall")
	check(walker.actor.controller.paused, "release: a character someone else paused stays paused")
	walker.actor.controller.paused = false
	context = await _run("lockall\ndelay(3)")
	check(not walker.actor.controller.paused and context.released, "end: a script that forgets release releases anyway")
	guard.actor.facing = TDir.DOWN
	context = await _run("lock\nfaceplayer\nrelease", guard)
	check_eq(guard.actor.facing, TDir.LEFT, "faceplayer: the character talked to looks at the player")
	walker.actor.controller.paused = true
	context = await _run("turnobject(2, DIR_NORTH)\nturnobject(OBJ_EVENT_ID_PLAYER, DIR_WEST)\nturnobject(Walker, DIR_EAST)")
	check_eq(guard.actor.facing, TDir.UP, "turnobject: by local id")
	check_eq(player.actor.facing, TDir.LEFT, "turnobject: the player")
	check_eq(walker.actor.facing, TDir.RIGHT, "turnobject: by node name")
	context = await _run("faceobject(2, OBJ_EVENT_ID_PLAYER)\nfaceeachother(Walker, 2)")
	check_eq(guard.actor.facing, TDir.RIGHT, "faceeachother: the second looks back")
	check_eq(walker.actor.facing, TDir.LEFT, "faceeachother: the first looks at the second")
	context = await _run("turnobject(44, DIR_NORTH)\nsetvar(VAR_L, 3)")
	check(context.error.contains("there is no object '44'") and _var("VAR_L") == 3, "objects: a missing object is reported and skipped")
	map.world.face(player.actor, TDir.RIGHT)
	walker.actor.controller.paused = false


func _test_movement() -> void:
	var context: TScriptContext = _start("applymovement(2, moves(walk_right * 2, face_up))\nsetvar(VAR_V, 1)\nwaitmovement(2)\nsetvar(VAR_V, 2)")
	await _frames(3)
	check(_var("VAR_V") == 1 and guard.actor.is_moving(), "applymovement: does not wait")
	var frames: int = await _until(func() -> bool: return _var("VAR_V") == 2, 200)
	check_eq(guard.actor.cell, Vector2i(6, 3), "applymovement: the character walked two cells")
	check_eq(guard.actor.facing, TDir.UP, "applymovement: and faced up")
	check(frames >= 28 and frames <= 36, "waitmovement: two walks take 32 frames (%d after the first 3)" % frames)
	await _until(func() -> bool: return not runner.is_running())
	context = _start("applymovement(OBJ_EVENT_ID_PLAYER, moves(walk_fast_down, walk_slow_left, jump_2_right, delay_16, walk_in_place_up))\nwaitmovement(0)")
	frames = await _until(func() -> bool: return not runner.is_running(), 400)
	check_eq(player.actor.cell, Vector2i(3, 4), "movement: fast, slow, far jump on the player")
	check_eq(player.actor.facing, TDir.UP, "movement: walk in place turns")
	check(frames >= 8 + 31 + 32 + 16 + 16 and frames <= 8 + 31 + 32 + 16 + 16 + 10, "movement: each step takes its frames (%d)" % frames)
	map.world.place_actor(player.actor, Vector2i(2, 3), TDir.RIGHT)
	map.world.place_actor(guard.actor, Vector2i(4, 3), TDir.DOWN)
	context = await _run("applymovement(Guard, Steps)\nwaitmovement(Guard)", null,
		"movement Steps {\n\tlock_facing_direction\n\twalk_left\n\tunlock_facing_direction\n\tjump_in_place_down_up\n\tset_invisible\n}\n")
	check_eq(guard.actor.cell, Vector2i(3, 3), "movement: a named movement, by node name")
	check_eq(guard.actor.facing, TDir.UP, "movement: jump_in_place_down_up ends facing up")
	check(not guard.visible, "movement: set_invisible")
	context = await _run("applymovement(2, moves(set_visible, face_player, walk_right))\nwaitmovement(0)")
	check(guard.visible and guard.actor.cell == Vector2i(4, 3), "movement: set_visible and waitmovement(0)")
	map.world.place_actor(guard.actor, Vector2i(4, 3), TDir.DOWN)
	context = await _run("applymovement(2, moves(face_player))\nwaitmovement(2)")
	check_eq(guard.actor.facing, TDir.LEFT, "movement: face_player")
	context = await _run("applymovement(2, moves(face_away_player, emote_exclamation_mark, acro_wheelie_face_down))\nwaitmovement(2)")
	check(guard.actor.facing == TDir.RIGHT and context.error.is_empty(), "movement: pokeemerald steps without a counterpart are accepted")
	context = await _run("applymovement(2, Bad)\nwaitmovement(2)\nsetvar(VAR_V, 3)", null, "raw `\nBad:\n\twalk_sideways\n\tface_down\n\tstep_end\n`\n")
	check(context.error.contains("unknown movement 'walk_sideways'") and guard.actor.facing == TDir.DOWN and _var("VAR_V") == 3, "movement: an unknown step is reported and skipped")
	context = await _run("walkto(2, 6, 5)\nwaitmovement(2)")
	check_eq(guard.actor.cell, Vector2i(6, 5), "walkto: reaches the cell")
	context = await _run("walkto(2, 4, 4, AXIS_Y_FIRST, SPEED_FAST)\nwaitmovement(2)\napproachplayer(2)\nwaitmovement(2)")
	check_eq(guard.actor.cell, Vector2i(3, 3), "approachplayer: stops next to the player")
	check_eq(guard.actor.facing, TDir.LEFT, "approachplayer: and looks at the player")
	check_eq(TScriptMovement.walk_route(Vector2i(1, 1), Vector2i(3, 0), 0, 0), PackedStringArray(["walk_right", "walk_right", "walk_up"]), "walk_route: sideways first")
	check_eq(TScriptMovement.walk_route(Vector2i(1, 1), Vector2i(0, 2), 1, 2), PackedStringArray(["walk_fast_down", "walk_fast_left"]), "walk_route: upright first, fast")
	var spin: Callable = func(ctx: TScriptContext, moving: TScriptContext.MovementRun) -> void:
		ctx.map.world.face(moving.node.actor, TDir.UP)
		moving.wait = 4
	TScriptMovement.register("spin", spin)
	context = await _run("applymovement(2, Spin)\nwaitmovement(2)", null, "raw `\nSpin:\n\tspin\n\tstep_end\n`\n")
	check(guard.actor.facing == TDir.UP and context.error.is_empty(), "movement: a registered step")
	TScriptMovement.unregister("spin")


func _test_objects() -> void:
	var ball: TesseraActor = TScriptFixtures.named(map, "Ball")
	check(map.world.actor_at(Vector2i(2, 1)) == ball.actor and ball.visible, "objects: the ball is on the map")
	var context: TScriptContext = await _run("setobjectxy(3, 5, 5)\nhideobject(Ball)")
	check(ball.actor.cell == Vector2i(5, 5) and map.world.actor_at(Vector2i(2, 1)) == null, "setobjectxy: moves the character")
	check(not ball.visible and map.world.actor_at(Vector2i(5, 5)) == ball.actor, "hideobject: hidden but still there")
	TScript.maps["MAP_ELSEWHERE"] = "res://tests/fixtures/script/elsewhere.tscn"
	context = await _run("showobject(Ball)\nhideobjectat(3, MAP_ELSEWHERE)")
	check(ball.visible, "showobject, and hideobjectat for another map does nothing")
	TScript.maps.erase("MAP_ELSEWHERE")
	context = await _run("hideobjectat(3)")
	check(not ball.visible, "hideobjectat: hides on this map")
	context = await _run("showobjectat(3)")
	check(ball.visible, "showobjectat: shows again")
	context = await _run("removeobject(3)")
	check(not ball.visible and map.world.actor_at(Vector2i(5, 5)) == null, "removeobject: takes the character off the map")
	check(TScript.get_flag("FLAG_TOWN_BALL"), "removeobject: sets its event flag")
	check(runner.find_object(3) == null, "removeobject: scripts no longer find it")
	context = await _run("addobject(3)")
	check(ball.visible and ball.actor != null and map.world.actor_at(Vector2i(5, 5)) == ball.actor, "addobject: brings it back")
	check(TScript.get_flag("FLAG_TOWN_BALL"), "addobject: leaves the flag alone")
	check(runner.find_object(9) == TScriptFixtures.named(map, "Walker"), "objects: found by actor id too")
	check(runner.find_object(TScript.PLAYER_ID) == player and runner.find_object("Guard") == guard, "objects: the player and node names")
	TScript.set_var("VAR_LAST_TALKED", 2)
	context = await _run("turnobject(VAR_LAST_TALKED, DIR_EAST)")
	check_eq(guard.actor.facing, TDir.RIGHT, "objects: a variable can hold the id")
	context = await _run("removeobject(OBJ_EVENT_ID_PLAYER)")
	check(player.visible and player.actor != null and not player.actor.removed, "removeobject: never removes the player")


func _test_sound_and_fades() -> void:
	TScript.sounds["SE_BLIP"] = TScriptFixtures.SOUND
	TScript.music["MUS_TEST"] = TScriptFixtures.SOUND
	TScript.fanfares["MUS_FANFARE"] = TScriptFixtures.SOUND
	var blip: AudioStream = load(TScriptFixtures.SOUND) as AudioStream
	check(blip != null and TScript.sound_stream("SE_BLIP") == blip, "sound: names resolve to streams")
	var context: TScriptContext = await _run("playse(SE_BLIP)\nwaitse\nplayse(SE_MISSING)\nsetvar(VAR_S, 1)")
	check(context.error.contains("there is no sound 'SE_MISSING'") and _var("VAR_S") == 1, "playse: a missing sound is reported")
	check(runner._sound_player != null and runner._sound_player.stream == blip, "playse: plays the sound")
	context = await _run("playbgm(MUS_TEST, TRUE)\ndelay(3)")
	check(TMapMusic.current() == blip and runner.saved_music == blip, "playbgm: plays and saves the music")
	context = _start("fadeoutbgm(4)\nsetvar(VAR_S, 2)\nfadeinbgm(4)\ndelay(30)")
	await _until(func() -> bool: return _var("VAR_S") == 2, 120)
	check(runner.music_player() != null and runner.music_player().volume_db <= -50.0, "fadeoutbgm: waits for the music to fade out")
	await _until(func() -> bool: return not runner.is_running(), 120)
	check(runner.music_player().volume_db >= -1.0, "fadeinbgm: brings it back")
	context = await _run("fadedefaultbgm\nsavebgm(MUS_TEST)\nplayfanfare(MUS_FANFARE)\nwaitfanfare\nfadenewbgm(MUS_TEST)\nplaybgm(MUS_NONE, FALSE)")
	check(context.error.contains("there is no music 'MUS_NONE'") and TMapMusic.current() == blip, "music: fadenewbgm plays, missing music is reported")
	TMapMusic.stop()
	context = _start("fadescreen(FADE_TO_BLACK)\nsetvar(VAR_S, 3)\ndelay(5)\nfadescreenspeed(FADE_FROM_BLACK, 4)\nsetvar(VAR_S, 4)")
	await _until(func() -> bool: return _var("VAR_S") == 3, 120)
	check(runner.screen_fade() >= 0.99, "fadescreen: waits until the screen is covered")
	await _until(func() -> bool: return _var("VAR_S") == 4, 120)
	check(runner.screen_fade() <= 0.01, "fadescreen: and uncovers it")
	await _until(func() -> bool: return not runner.is_running(), 60)
	TScript.sounds.erase("SE_BLIP")
	TScript.music.erase("MUS_TEST")
	TScript.fanfares.erase("MUS_FANFARE")


func _test_warp() -> void:
	var context: TScriptContext = await _run("warp(MAP_NOWHERE, 1, 1)\nsetvar(VAR_P, 1)")
	check(context.error.contains("warp: there is no map 'MAP_NOWHERE'") and _var("VAR_P") == 1, "warp: an unknown map is reported")
	TScript.maps["MAP_OTHER"] = "res://templates/game_base/maps/start_map.tscn"
	check_eq(TScript.map_scene_path("MAP_OTHER"), "res://templates/game_base/maps/start_map.tscn", "warp: map names resolve")
	TMapTravel.change_scenes = false
	context = _start("warp(MAP_OTHER, Door)\nsetvar(VAR_P, 2)")
	await _frames(3)
	check(TMapTravel.is_traveling() and TMapTravel.active.map_path == TScript.maps["MAP_OTHER"], "warp: the game travels to the map")
	check_eq(TMapTravel.arrival.get("warp"), &"Door", "warp: to the named warp")
	check(not context.done and _var("VAR_P") == 1, "warp: the script does not go on")
	TMapTravel.cancel()
	TMapTravel.change_scenes = true
	TScript.maps.erase("MAP_OTHER")
	runner.contexts.clear()
	context.dispose()
	await _frames(2)


class TBootCheck:
	extends RefCounted

	static func booted_script() -> bool:
		for path: String in TGameBoot.booted():
			if path.ends_with("tessera_runtime/script/tessera_boot.gd"):
				return true
		return false
