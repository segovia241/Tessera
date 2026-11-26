extends SceneTree
## Plays real battles against the AI through the battle scene (TShowdownEngine on its worker
## thread, choices pressed on the menus) and saves screenshots:
## godot --path . --resolution 1280x720 -s res://tests/pokebw2/battle/scene_lib/capture_live_battle.gd -- <output prefix>
const SCENE_PATH: String = "res://addons/tessera_pokebw2/battle/scene/battle_scene.tscn"
const FIXTURES: String = "res://tests/pokebw2/battle/fixtures/showdown/"
var _out: String = ""
var _container: SubViewportContainer

func _init() -> void:
	_out = OS.get_cmdline_user_args()[0]
	_run.call_deferred()

func _shot(tag: String) -> void:
	for i: int in 6:
		await process_frame
	RenderingServer.force_draw(false)
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png("%s-%s.png" % [_out, tag])
	print("[shot] ", tag)

func _teams(fixture: String) -> Dictionary:
	var out: Dictionary = {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(FIXTURES + fixture + ".json"))
	for line: Variant in (data as Dictionary).get("inputLog", []):
		var text: String = str(line)
		if text.begins_with(">player "):
			out[text.substr(8, 2)] = str((JSON.parse_string(text.substr(11)) as Dictionary).get("team", ""))
	return out

func _battle(fixture: String, battle_format: String, tag: String, shot_turns: Array[int]) -> void:
	if _container != null:
		_container.queue_free()
		await process_frame
	_container = SubViewportContainer.new()
	_container.stretch = true
	_container.stretch_shrink = 2
	_container.size = Vector2(1280, 720)
	_container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(_container)
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(640, 360)
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_container.add_child(viewport)
	var scene: TBattleScene = (load(SCENE_PATH) as PackedScene).instantiate() as TBattleScene
	viewport.add_child(scene)
	scene.presenter.speed = 0.0
	var teams: Dictionary = _teams(fixture)
	var setup: TBattleSetup = TBattleSetup.vs_ai(str(teams["p1"]), str(teams["p2"]), battle_format, "Nate", "Rival")
	var session: TBattleSession = TBattleSession.new(setup)
	var client: TBattleLocalClient = session.client("p1")
	scene.bind(client)
	var driver: TSceneDriver = TSceneDriver.new(self, scene)
	var ai: TBattleRandomAI = TBattleRandomAI.new("live" + tag, 1.0, 0.4)
	var done: Array[bool] = [false]
	scene.finished.connect(func(_w: String) -> void: done[0] = true)
	var started: int = Time.get_ticks_msec()
	session.start()
	var turn: int = 0
	while not done[0] and Time.get_ticks_msec() - started < 90000:
		if not await driver.settle(1200):
			continue
		if done[0] or client.last_request == null:
			break
		if turn in shot_turns:
			await _shot("%s-turn%02d" % [tag, turn])
			if turn == shot_turns[0] and scene.command_menu.visible:
				scene.command_menu.fight_button.pressed.emit()
				await _shot("%s-moves" % tag)
				scene.move_menu.back_button.pressed.emit()
		var choice: String = ai.choose(client.last_request)
		driver.perform(choice if not choice.is_empty() else "default")
		turn += 1
	await _shot("%s-end" % tag)
	print("[live] %s: %d choices, ended %s, %.1f s" % [tag, turn, str(done[0]), (Time.get_ticks_msec() - started) / 1000.0])
	session.close()

func _run() -> void:
	root.size = Vector2i(1280, 720)
	TranslationServer.set_locale("es")
	await _battle("singles_001", TBattleBackend.SINGLES, "singles", [1, 6, 14])
	await _battle("doubles_001", TBattleBackend.DOUBLES, "doubles", [1, 5])
	quit()
