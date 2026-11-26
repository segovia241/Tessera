extends SceneTree
## Renders the battle scene with animated species sheets to PNG files (needs a display):
## godot --path . -s res://tests/pokebw2/battle/scene_lib/capture_battle_sprites.gd -- <output dir>

var out_dir: String = ""
var packed: PackedScene
var container: SubViewportContainer
var viewport: SubViewport


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	out_dir = args[0] if not args.is_empty() else OS.get_environment("HOME").path_join(".cache/tessera_tests/battle_captures")
	DirAccess.make_dir_recursive_absolute(out_dir)
	TLocale.user_path = OS.get_environment("HOME").path_join(".cache/tessera_tests/locale/tessera_locale.cfg")
	TLocale.set_locale("en")
	packed = load("res://addons/tessera_pokebw2/battle/scene/battle_scene.tscn") as PackedScene
	root.size = Vector2i(1280, 720)
	_run.call_deferred()


func _run() -> void:
	var scene: TBattleScene = _fresh("gen9customgame")
	_play(scene, ["|player|p1|Red||", "|player|p2|Blue||", "|gametype|singles", "|start",
		"|switch|p1a: Pikachu|Pikachu, F|100/100", "|switch|p2a: Charizard|Charizard, M|100/100", "|turn|1"])
	await _wait(0.4)
	await _shot("sprites-singles-idle")
	await _wait(1.3)
	await _shot("sprites-singles-mid-animation")
	_play(scene, ["|detailschange|p2a: Charizard|Charizard-Mega-X, M", "|-mega|p2a: Charizard|Charizard|Charizardite X"])
	await _wait(0.5)
	await _shot("sprites-mega-charizard-x")
	_play(scene, ["|-start|p1a: Pikachu|Dynamax|Gmax"])
	await _wait(0.5)
	await _shot("sprites-gmax-pikachu")
	scene.presenter.speed = 1.0
	_play(scene, ["|faint|p2a: Charizard"])
	await _wait(0.3)
	await _shot("sprites-faint")
	await _wait(1.5)

	scene = _fresh("gen9doublescustomgame")
	_play(scene, ["|player|p1|Red||", "|player|p2|Blue||", "|gametype|doubles", "|start",
		"|switch|p1a: Lucario|Lucario, M|100/100", "|switch|p1b: Eevee|Eevee, F|100/100",
		"|switch|p2a: Charizard|Charizard, M, shiny|100/100", "|switch|p2b: Pikachu|Pikachu, M|100/100", "|turn|1"])
	await _wait(0.6)
	await _shot("sprites-doubles-idle")
	_play(scene, ["|detailschange|p1a: Lucario|Lucario-Mega, M", "|-mega|p1a: Lucario|Lucario|Lucarionite",
		"|-start|p2a: Charizard|Dynamax|Gmax"])
	await _wait(0.6)
	await _shot("sprites-doubles-forms")

	scene = _fresh("gen9customgame")
	_play(scene, ["|player|p1|Red||", "|player|p2|Blue||", "|gametype|singles", "|start",
		"|switch|p1a: Charizard|Charizard, M|100/100", "|switch|p2a: Eevee|Eevee, M|100/100", "|turn|1"])
	await _wait(0.6)
	await _shot("sprites-singles-back-charizard")

	scene = _fresh("gen9doublescustomgame")
	_play(scene, ["|player|p1|Red||", "|player|p2|Blue||", "|gametype|doubles", "|start",
		"|switch|p1a: Pikachu|Pikachu, M|100/100", "|switch|p1b: Charizard|Charizard, M|100/100",
		"|switch|p2a: Eevee|Eevee, M|100/100", "|switch|p2b: Lucario|Lucario, F|100/100", "|turn|1"])
	await _wait(0.6)
	await _shot("sprites-doubles-back-charizard")
	_play(scene, ["|detailschange|p1b: Charizard|Charizard-Mega-X, M", "|-mega|p1b: Charizard|Charizard|Charizardite X"])
	await _wait(0.6)
	await _shot("sprites-doubles-back-mega")
	quit()


func _fresh(format: String) -> TBattleScene:
	if container != null:
		container.free()
	container = SubViewportContainer.new()
	container.stretch = true
	container.stretch_shrink = 2
	container.size = Vector2(1280, 720)
	container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(container)
	viewport = SubViewport.new()
	viewport.size = Vector2i(640, 360)
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	container.add_child(viewport)
	var scene: TBattleScene = packed.instantiate() as TBattleScene
	viewport.add_child(scene)
	scene.presenter.speed = 0.0
	var client: TSceneScriptClient = TSceneScriptClient.new()
	client.side = "p1"
	client.format = format
	scene.bind(client)
	return scene


func _play(scene: TBattleScene, lines: Array[String]) -> void:
	var events: Array[TBattleEvent] = []
	for line: String in lines:
		events.append(TBattleEvent.parse(line))
	scene.presenter.enqueue(events)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _shot(name: String) -> void:
	await process_frame
	RenderingServer.force_draw(false)
	RenderingServer.force_draw(false)
	var image: Image = root.get_texture().get_image()
	image.save_png(out_dir.path_join(name + ".png"))
	print("saved ", name)
