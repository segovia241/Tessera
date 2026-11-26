extends SceneTree
## Screenshots of the B2W2 battle camera at speed 1 (needs a display):
## godot --path . --resolution 1280x720 -s res://tests/pokebw2/battle/scene_lib/capture_battle_camera.gd -- <output prefix>
## Replays Showdown's protocol (pokemon-showdown, seed 1,2,3,4) and a recorded doubles battle, and
## pauses the tree at chosen moments: the default framing, the defender shot of Tackle and the
## attacker shot of Work Up with the UI hidden, the stat-up right after Work Up, the doubles move
## menu (wide) and Surf in doubles (wide).

const SCENE_PATH: String = "res://addons/tessera_pokebw2/battle/scene/battle_scene.tscn"
const FIXTURES: String = "res://tests/pokebw2/battle/fixtures/scene/"
const SINGLES: PackedStringArray = [
	"|gametype|singles", "|player|p1|A||", "|player|p2|B||", "|gen|9", "|teamsize|p1|1", "|teamsize|p2|1", "|start",
	"|switch|p1a: Lucario|Lucario, L50, M|145/145", "|switch|p2a: Pikachu|Pikachu, L50, M|110/110", "|turn|1",
	"|move|p2a: Pikachu|Growl|p1a: Lucario", "|-unboost|p1a: Lucario|atk|1",
	"|move|p1a: Lucario|Tackle|p2a: Pikachu", "|-damage|p2a: Pikachu|85/110", "|", "|upkeep", "|turn|2",
	"|move|p1a: Lucario|Work Up|p1a: Lucario", "|-boost|p1a: Lucario|atk|1", "|-boost|p1a: Lucario|spa|1",
	"|move|p2a: Pikachu|Growl|p1a: Lucario", "|-unboost|p1a: Lucario|atk|1", "|", "|upkeep", "|turn|3",
]
const DOUBLES: PackedStringArray = [
	"|gametype|doubles", "|player|p1|A||", "|player|p2|B||", "|gen|9", "|teamsize|p1|2", "|teamsize|p2|2", "|start",
	"|switch|p1a: Lucario|Lucario, L50, M|145/145", "|switch|p1b: Eevee|Eevee, L50, M|130/130",
	"|switch|p2a: Pikachu|Pikachu, L50, M|110/110", "|switch|p2b: Charizard|Charizard, L50, M|153/153", "|turn|1",
	"|move|p1a: Lucario|Surf|p2a: Pikachu|[spread] p1b,p2a,p2b", "|-supereffective|p2b: Charizard",
	"|-damage|p1b: Eevee|85/130", "|-damage|p2a: Pikachu|59/110", "|-damage|p2b: Charizard|51/153",
	"|", "|upkeep", "|turn|2",
]

var _out: String = ""
var _container: SubViewportContainer
var _scene: TBattleScene


func _init() -> void:
	_out = OS.get_cmdline_user_args()[0]
	_run.call_deferred()


func _shot(tag: String) -> void:
	paused = true
	for i: int in 4:
		await process_frame
	RenderingServer.force_draw(false)
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png("%s-%s.png" % [_out, tag])
	var hud: bool = _scene.layout.hud.visible if _scene.layout != null else false
	print("[shot] %s zoom %.3f hud %s message %s" % [tag, _scene.camera.stage.scale.x, str(hud), str(_scene.message_box.visible)])
	paused = false


func _make(client: TBattleClient) -> void:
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
	_scene = (load(SCENE_PATH) as PackedScene).instantiate() as TBattleScene
	viewport.add_child(_scene)
	_scene.presenter.speed = 1.0
	_scene.bind(client)


func _script(lines: PackedStringArray) -> TSceneScriptClient:
	var client: TSceneScriptClient = TSceneScriptClient.new()
	client.side = "p1"
	client.format = "gen9doublescustomgame" if lines.has("|gametype|doubles") else "gen9customgame"
	client.steps.append({"events": Array(lines)})
	return client


func _wait_shot(shot: StringName) -> void:
	while true:
		var got: Variant = await _scene.camera.shot_started
		print("[cam] shot ", got, " ", _scene.presenter.messages[-1] if not _scene.presenter.messages.is_empty() else "")
		if got == shot:
			break
	while _scene.camera.mover.flags & TBattleCameraMover.MOVE:
		await process_frame


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var singles: TSceneScriptClient = _script(SINGLES)
	await _make(singles)
	await process_frame
	await _shot("default")
	singles.start()
	var defender: bool = false
	while not defender:
		await _wait_shot(&"single_enemy")
		defender = _scene.presenter.messages[-1].contains("Tackle")
	await _shot("defender")
	while true:
		var got: Variant = await _scene.presenter.animation_started
		print("[cam] animation ", got)
		if got == "workup":
			break
	await _wait_shot(&"single_player")
	await _shot("workup")
	while true:
		var effect: Array = await _scene.presenter.effects.effect_started
		print("[cam] effect ", effect)
		if effect[0] == &"stat_up":
			break
	for i: int in 8:
		await process_frame
	await _shot("after-workup")
	var doubles: TSceneScriptClient = TSceneScriptClient.from_fixture(FIXTURES + "doubles_001.scene.json", "p1")
	await _make(doubles)
	doubles.start()
	var driver: TSceneDriver = TSceneDriver.new(self, _scene)
	await driver.settle(6000)
	driver.perform(doubles.expected_choices[0])
	await driver.settle(6000)
	for i: int in 20:
		await process_frame
	await _shot("doubles-command")
	_scene.command_menu.fight_button.pressed.emit()
	for i: int in 40:
		await process_frame
	await _shot("doubles-moves")
	var spread: TSceneScriptClient = _script(DOUBLES)
	await _make(spread)
	spread.start()
	await _wait_shot(&"wide")
	await _shot("doubles-spread")
	quit()
