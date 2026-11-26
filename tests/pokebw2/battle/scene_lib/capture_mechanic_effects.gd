extends SceneTree
## Renders the Mega Evolution and Dynamax transitions to PNG files, one every `STEP` frames at
## normal speed (needs a display):
## godot --path . -s res://tests/pokebw2/battle/scene_lib/capture_mechanic_effects.gd -- <output dir>

const FIXTURES: String = "res://tests/pokebw2/battle/fixtures/scene/"
const STEP: int = 12

var out_dir: String = ""
var packed: PackedScene
var container: SubViewportContainer
var viewport: SubViewport


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	out_dir = args[0] if not args.is_empty() else OS.get_environment("HOME").path_join(".cache/tessera_tests/mechanic_captures")
	DirAccess.make_dir_recursive_absolute(out_dir)
	TLocale.user_path = OS.get_environment("HOME").path_join(".cache/tessera_tests/locale/tessera_locale.cfg")
	TLocale.set_locale("en")
	packed = load("res://addons/tessera_pokebw2/battle/scene/battle_scene.tscn") as PackedScene
	root.size = Vector2i(1280, 720)
	_run.call_deferred()


func _run() -> void:
	for entry: Array in [["mech_mega_abomasite", "mega", "move 1 mega"], ["mech_dynamax_gen8", "dynamax", "move 1 dynamax"]]:
		var scene: TBattleScene = _fresh()
		scene.presenter.speed = 0.0
		var client: TSceneScriptClient = TSceneScriptClient.from_fixture(FIXTURES + String(entry[0]) + ".scene.json", "p1")
		scene.bind(client)
		client.start()
		var driver: TSceneDriver = TSceneDriver.new(self, scene)
		await driver.settle()
		driver.perform("default")
		await driver.settle()
		scene.presenter.speed = 1.0
		var frame: int = 0
		var choices: int = 0
		while choices < 5 and not scene.ended and frame < 6000:
			if scene.is_choosing() and not scene.presenter.is_busy():
				driver.perform(String(entry[2]) if choices == 0 else "move 1")
				choices += 1
			await process_frame
			frame += 1
			if frame % STEP == 0:
				_shot("%s-%04d" % [String(entry[1]), frame])
	quit()


func _fresh() -> TBattleScene:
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
	container.add_child(viewport)
	var scene: TBattleScene = packed.instantiate() as TBattleScene
	viewport.add_child(scene)
	return scene


func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
