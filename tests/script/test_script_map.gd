extends TTest

var map: TesseraMap = null
var runner: TesseraMapScripts = null
var player: TesseraPlayer = null


func run() -> void:
	TSettings.user_path = OS.get_environment("HOME").path_join(".cache/tessera_tests/script/settings.cfg")
	TGameBoot.ensure()
	TMessage.set_style(null)
	TSettings.set_value(TSettings.TEXT_SPEED, 2, false)
	TSave.new_game()
	TScript.clear_memory()
	TScript.clear_cache()
	await _open_town()
	await _test_map_scripts()
	await _test_talk()
	await _test_talk_again()
	await _test_message_event()
	await _test_removed_object()
	await _test_trigger()
	await _test_reload()
	for pad: int in [TPad.A, TPad.B, TPad.DPAD_RIGHT]:
		_event(pad, false)
	map.queue_free()
	await _frames(2)


func _open_town() -> void:
	if map != null:
		map.queue_free()
		await _frames(2)
	map = TScriptFixtures.town()
	root.add_child(map)
	current_scene = map
	await _frames(2)
	runner = TesseraMapScripts.of(map)
	player = TScriptFixtures.player_of(map)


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


func _until(condition: Callable, limit: int = 900) -> int:
	var frames: int = 0
	while frames < limit and not condition.call():
		await physics_frame
		frames += 1
	return frames


func _printed() -> bool:
	var box: TMessageScreen = TMessage.box()
	return box != null and box.is_printed()


func _choosing() -> bool:
	var box: TMessageScreen = TMessage.box()
	return box != null and box.is_choosing()


func _shown() -> String:
	var box: TMessageScreen = TMessage.box()
	return box.text.shown_text() if box != null else ""


func _idle() -> bool:
	return not runner.is_running() and not TMessage.is_open() and not player.player_controller.is_locked()


func _walk(pad: int, goal: Vector2i) -> void:
	_event(pad, true)
	await _until(func() -> bool: return player.actor.cell == goal, 120)
	_event(pad, false)
	await _until(func() -> bool: return not player.actor.is_moving(), 60)
	await _frames(2)


func _test_map_scripts() -> void:
	check(runner != null and runner.script_file == TScriptFixtures.TOWN, "map: the scripts node of the map")
	check_eq(TScript.get_var("VAR_TEMP_1"), 7, "map scripts: MAP_SCRIPT_ON_TRANSITION ran when the map started")
	check(TScript.get_flag("FLAG_TEMP_VISITED"), "map scripts: it set a temporary flag")
	await _until(_printed, 200)
	check_eq(_shown(), "Welcome to the town!", "map scripts: the frame table script runs when the player is free, and the load script showed no message")
	check(player.player_controller.is_locked(), "map scripts: the player is locked meanwhile")
	_event(TPad.DPAD_RIGHT, true)
	await _frames(20)
	_event(TPad.DPAD_RIGHT, false)
	check_eq(player.actor.cell, Vector2i(2, 3), "map scripts: the player cannot walk during the script")
	await _frames(3)
	await _press(TPad.A)
	await _until(_idle, 60)
	check(_idle() and TScript.get_var("VAR_TOWN_INTRO") == 1, "map scripts: the script ended and changed its variable")
	await _frames(30)
	check(_idle(), "map scripts: it does not run again")


func _test_talk() -> void:
	var guard: TesseraActor = TScriptFixtures.named(map, "Guard")
	var walker: TesseraActor = TScriptFixtures.named(map, "Walker")
	var started: Array[TScriptContext] = []
	runner.script_started.connect(func(context: TScriptContext) -> void: started.append(context))
	await _walk(TPad.DPAD_RIGHT, Vector2i(3, 3))
	check_eq(player.actor.cell, Vector2i(3, 3), "talk: the player walked next to the guard")
	check_eq(guard.actor.facing, TDir.DOWN, "talk: the guard looks down")
	await _press(TPad.A)
	await _until(_choosing, 300)
	check_eq(started.size(), 1, "talk: interacting with the guard starts its script")
	check(started[0].target == guard and started[0].talk != null and map.talk_session_for(player) == started[0].talk, "talk: with the guard as target, in a talk session")
	check_eq(guard.actor.facing, TDir.LEFT, "talk: the guard turned to the player")
	check(walker.actor.controller.paused, "talk: the other characters stopped")
	check_eq(_shown(), "Will you help me?", "talk: the question")
	check_eq(TScript.get_var("VAR_LAST_TALKED"), 2, "talk: VAR_LAST_TALKED is the guard's local id")
	check_eq(TScript.get_var("VAR_FACING"), TDir.RIGHT, "talk: VAR_FACING is where the player looks")
	await _press(TPad.A)
	await _until(func() -> bool: return _shown() == "Thank you!" and _printed(), 300)
	check(TScript.get_flag("FLAG_TOWN_HELPED") and TScript.get_var("VAR_TOWN_HELPS") == 1, "talk: Yes set the flag and the variable")
	await _frames(3)
	await _press(TPad.A)
	await _until(func() -> bool: return guard.actor.is_moving(), 30)
	check(not TMessage.is_open(), "talk: closemessage closed the box before the guard walks")
	await _until(_idle, 200)
	check_eq(guard.actor.cell, Vector2i(5, 3), "talk: the guard walked one cell")
	check_eq(guard.actor.facing, TDir.LEFT, "talk: and looked back")
	check(_idle() and map.talk_session_for(player) == null, "talk: release ended the talk and freed the player")
	check(not walker.actor.controller.paused, "talk: the other characters move again")
	check(TSave.state().flag(&"FLAG_TOWN_HELPED") and TSave.state().get_var(&"VAR_TOWN_HELPS") == 1, "talk: the progress is in the save state")


func _test_talk_again() -> void:
	await _walk(TPad.DPAD_RIGHT, Vector2i(4, 3))
	await _press(TPad.A)
	await _until(_printed, 300)
	check_eq(_shown(), "Thanks again, Player.", "talk again: the flag changes what the guard says")
	await _frames(3)
	await _press(TPad.A)
	await _until(_idle, 60)
	check(_idle(), "talk again: the script ended")
	await _frames(20)
	check(_idle(), "talk again: the press that closed the box did not start the talk again")
	await _press(TPad.B)
	await _frames(10)
	check(_idle(), "talk again: cancel does not talk")


func _test_message_event() -> void:
	var sign_post: TesseraActor = TScriptFixtures.named(map, "Sign")
	map.world.place_actor(player.actor, Vector2i(6, 2), TDir.UP)
	await _frames(2)
	await _press(TPad.A)
	await _until(_printed, 300)
	check_eq(_shown(), "A sign for Player.", "message: an event without a script says its message")
	check_eq(sign_post.actor.facing, TDir.DOWN, "message: a character that does not turn stays as it was")
	await _frames(3)
	await _press(TPad.A)
	await _until(_idle, 60)
	check(_idle(), "message: closed and released")
	map.world.place_actor(player.actor, Vector2i(1, 5), TDir.LEFT)
	await _frames(2)
	await _press(TPad.A)
	await _frames(10)
	check(_idle(), "message: interacting with nothing does nothing")


func _test_removed_object() -> void:
	var ball: TesseraActor = TScriptFixtures.named(map, "Ball")
	map.world.place_actor(player.actor, Vector2i(2, 2), TDir.UP)
	await _frames(2)
	await _press(TPad.A)
	await _until(_printed, 300)
	check_eq(_shown(), "Found a ball.", "remove: the ball's script")
	await _frames(3)
	await _press(TPad.A)
	await _until(_idle, 60)
	check(not ball.visible and map.world.actor_at(Vector2i(2, 1)) == null, "remove: removeobject took the ball away, though it was the one talked to")
	check(TScript.get_flag("FLAG_TOWN_BALL") and _idle(), "remove: its flag is set and the script ended cleanly")
	await _walk(TPad.DPAD_UP, Vector2i(2, 1))
	check_eq(player.actor.cell, Vector2i(2, 1), "remove: the player can walk where the ball was")


func _test_trigger() -> void:
	map.world.place_actor(player.actor, Vector2i(5, 4), TDir.RIGHT)
	await _frames(2)
	_event(TPad.DPAD_RIGHT, true)
	await _until(func() -> bool: return runner.is_running(), 60)
	_event(TPad.DPAD_RIGHT, false)
	check(runner.is_running() and player.actor.cell == Vector2i(6, 4), "trigger: stepping on the cells starts the script")
	await _until(_idle, 200)
	check_eq(player.actor.cell, Vector2i(6, 5), "trigger: the script moved the player")
	check(TScript.get_flag("FLAG_TOWN_TRIGGERED"), "trigger: and set its flag")
	map.world.place_actor(player.actor, Vector2i(6, 4), TDir.RIGHT)
	await _walk(TPad.DPAD_RIGHT, Vector2i(7, 4))
	await _frames(5)
	check(_idle() and player.actor.cell == Vector2i(7, 4), "trigger: it does not run again once its flag is set")


func _test_reload() -> void:
	TScript.set_var("VAR_TEMP_1", 99)
	await _open_town()
	await _frames(20)
	var ball: TesseraActor = TScriptFixtures.named(map, "Ball")
	check(not ball.visible and map.world.actor_at(Vector2i(2, 1)) == null, "reload: a character whose event flag is set does not come out")
	check_eq(TScript.get_var("VAR_TEMP_1"), 7, "reload: temporary variables start over and the load script runs again")
	check(_idle(), "reload: the intro does not run again")
	check(TScript.get_flag("FLAG_TOWN_HELPED"), "reload: saved flags stay")
	var context: TScriptContext = TScript.run(map, TScriptFixtures.TOWN, "Town_Guard", TScriptFixtures.named(map, "Guard"))
	check(context != null and runner.is_running(), "reload: TScript.run starts a script from code")
	await _until(_printed, 300)
	check_eq(_shown(), "Thanks again, Player.", "reload: it runs like the talk")
	await _frames(3)
	await _press(TPad.A)
	await _until(_idle, 60)
	check(_idle(), "reload: and ends")
