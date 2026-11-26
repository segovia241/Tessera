extends SceneTree
## Renders the battle scene to PNG files for visual review (needs a display):
## godot --path . -s res://tests/pokebw2/battle/scene_lib/capture_battle_scene.gd -- <output dir>

const FIXTURES: String = "res://tests/pokebw2/battle/fixtures/scene/"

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
	var scene: TBattleScene = _fresh()
	for i: int in 30:
		await process_frame
	await _shot("battle-editor")
	scene.layouts[0].set_shown(false)
	scene.layouts[1].set_shown(true)
	await _shot("battle-editor-doubles")

	scene = _fresh()
	var client: TSceneScriptClient = _bind(scene, "singles_001")
	var driver: TSceneDriver = TSceneDriver.new(self, scene)
	await driver.settle()
	await _shot("battle-singles-preview")
	driver.perform("default")
	await driver.settle()
	await _shot("battle-singles")
	scene.command_menu.fight_button.pressed.emit()
	scene.move_menu.tera_toggle.button_pressed = true
	await _shot("battle-singles-moves-tera")
	scene.move_menu.back_button.pressed.emit()
	var index: int = 1
	while index < 12:
		driver.perform(client.expected_choices[index])
		index += 1
		await driver.settle()
	await _shot("battle-singles-midgame")
	scene.command_menu.party_button.pressed.emit()
	await _shot("battle-singles-party")

	scene = _fresh()
	client = _bind(scene, "doubles_001")
	driver = TSceneDriver.new(self, scene)
	await driver.settle()
	driver.perform("default")
	await driver.settle()
	await _shot("battle-doubles")
	scene.command_menu.fight_button.pressed.emit()
	scene.move_menu.move_buttons[3].pressed.emit()
	await _shot("battle-doubles-target")
	scene.target_menu.far_buttons[0].pressed.emit()
	await _shot("battle-doubles-second-slot")
	scene.command_menu.back_button.pressed.emit()
	index = 1
	while index < 6:
		driver.perform(client.expected_choices[index])
		index += 1
		await driver.settle()
	await _shot("battle-doubles-midgame")

	for entry: Array in [["mech_dynamax_gen8", "dynamax"], ["mech_z_aloraichiumz", "zmove"], ["mech_mega_abomasite", "mega"]]:
		scene = _fresh()
		client = _bind(scene, String(entry[0]))
		driver = TSceneDriver.new(self, scene)
		await driver.settle()
		driver.perform("default")
		await driver.settle()
		scene.command_menu.fight_button.pressed.emit()
		await _shot("battle-moves-" + String(entry[1]) + "-off")
		scene.move_menu._toggle_for(String(entry[1])).button_pressed = true
		await _shot("battle-moves-" + String(entry[1]))
		scene.move_menu.move_buttons[0].pressed.emit()
		await driver.settle()
		await _shot("battle-after-" + String(entry[1]))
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
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	container.add_child(viewport)
	var scene: TBattleScene = packed.instantiate() as TBattleScene
	viewport.add_child(scene)
	return scene


func _bind(scene: TBattleScene, fixture: String) -> TSceneScriptClient:
	scene.presenter.speed = 0.0
	var client: TSceneScriptClient = TSceneScriptClient.from_fixture(FIXTURES + fixture + ".scene.json", "p1")
	scene.bind(client)
	client.start()
	return client


func _shot(name: String) -> void:
	for i: int in 8:
		await process_frame
	RenderingServer.force_draw(false)
	RenderingServer.force_draw(false)
	var image: Image = root.get_texture().get_image()
	image.save_png(out_dir.path_join(name + ".png"))
	print("saved ", name)
