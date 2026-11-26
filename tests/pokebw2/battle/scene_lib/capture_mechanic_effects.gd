extends SceneTree
## Renders the Mega Evolution and Dynamax transitions (scripted fixtures), and Mega Rayquaza and the
## Primal Reversions of Kyogre and Groudon (a real battle), to PNG files, one every `STEP` frames at
## normal speed (needs a display). With `weather` or `fields` as an argument it plays only the four
## weathers, or the rooms and terrains:
## godot --path . -s res://tests/pokebw2/battle/scene_lib/capture_mechanic_effects.gd -- <output dir>

const FIXTURES: String = "res://tests/pokebw2/battle/fixtures/scene/"
const STEP: int = 12
const LEGENDS_TEAM: String = "Rayquaza||LifeOrb|AirLock|dragondance,extremespeed,earthquake,dragonascent||85,85,85,85,85,85||||100|]Kyogre||BlueOrb|Drizzle|calmmind,icebeam,thunder,surf||85,85,85,85,85,85||||100|]Groudon||RedOrb|Drought|swordsdance,stoneedge,rockpolish,earthquake||85,85,85,85,85,85||||100|"
const WALL_TEAM: String = "Blissey||Leftovers|NaturalCure|softboiled,protect,healbell,lightscreen||85,85,85,85,85,85||||1|"
const LEGENDS_CHOICES: PackedStringArray = ["move 1 mega", "switch 2", "switch 3"]

var out_dir: String = ""
var packed: PackedScene
var container: SubViewportContainer
var viewport: SubViewport


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	out_dir = args[0] if not args.is_empty() and args[0] != "weather" and args[0] != "fields" else OS.get_environment("HOME").path_join(".cache/tessera_tests/mechanic_captures")
	DirAccess.make_dir_recursive_absolute(out_dir)
	TLocale.user_path = OS.get_environment("HOME").path_join(".cache/tessera_tests/locale/tessera_locale.cfg")
	TLocale.set_locale("en")
	packed = load("res://addons/tessera_pokebw2/battle/scene/battle_scene.tscn") as PackedScene
	root.size = Vector2i(1280, 720)
	_run.call_deferred()


func _run() -> void:
	for entry: Array in [["mech_mega_abomasite", "mega", "move 1 mega", 1], ["mech_dynamax_gen8", "dynamax", "move 1 dynamax", 3]]:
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
		var turns: int = int(entry[3])
		while choices <= turns and not scene.ended and frame < 6000:
			if scene.is_choosing() and not scene.presenter.is_busy():
				if choices < turns:
					driver.perform(String(entry[2]) if choices == 0 else "move 1")
				choices += 1
			await process_frame
			frame += 1
			if frame % STEP == 0:
				_shot("%s-%04d" % [String(entry[1]), frame])
	var only: PackedStringArray = OS.get_cmdline_user_args()
	if only.has("weather") or only.has("fields"):
		if only.has("weather"):
			await _cast("weather", "raindance,sunnyday,sandstorm,hail")
		if only.has("fields"):
			await _cast("rooms", "trickroom,wonderroom,magicroom,gravity")
			await _cast("terrains", "electricterrain,grassyterrain,mistyterrain,psychicterrain")
		quit()
		return
	await _legends()
	await _ditto("limber", "ditto-move")
	await _ditto("imposter", "ditto-imposter")
	quit()


## One Pokémon uses its four moves, one per turn, against a wall.
func _cast(tag: String, moves: String) -> void:
	var scene: TBattleScene = _fresh()
	scene.presenter.speed = 1.0
	var caster: String = "Castform||leftovers|forecast|%s||85,85,85,85,85,85||||100|" % moves
	var wall: String = "Blissey||leftovers|naturalcure|softboiled||85,85,85,85,85,85||||1|"
	var session: TBattleSession = TBattleSession.new(TBattleSetup.vs_ai(caster, wall, TBattleBackend.SINGLES, "Nate", "Rival"))
	var client: TBattleLocalClient = session.client("p1")
	scene.bind(client)
	var driver: TSceneDriver = TSceneDriver.new(self, scene)
	session.start()
	var frame: int = 0
	var choices: int = 0
	while choices < 5 and not scene.ended and frame < 9000:
		if scene.is_choosing() and not scene.presenter.is_busy():
			if client.last_request != null and client.last_request.kind == TBattleRequest.Kind.TEAM_PREVIEW:
				driver.perform("default")
			else:
				choices += 1
				if choices < 5:
					driver.perform("move %d" % choices)
		await process_frame
		frame += 1
		if frame % STEP == 0:
			_shot("%s-%04d" % [tag, frame])
	client.forfeit()
	for i: int in 120:
		await process_frame
	session.close()


func _ditto(ability: String, tag: String) -> void:
	var scene: TBattleScene = _fresh()
	scene.presenter.speed = 1.0
	var ditto: String = "Ditto||redorb|%s|transform||85,85,85,85,85,85||||100|" % ability
	var groudon: String = "Groudon||redorb|drought|swordsdance||85,85,85,85,85,85||||100|"
	var session: TBattleSession = TBattleSession.new(TBattleSetup.vs_ai(ditto, groudon, TBattleBackend.SINGLES, "Nate", "Rival"))
	var client: TBattleLocalClient = session.client("p1")
	scene.bind(client)
	var driver: TSceneDriver = TSceneDriver.new(self, scene)
	session.start()
	var frame: int = 0
	var choices: int = 0
	while choices < 2 and not scene.ended and frame < 6000:
		if scene.is_choosing() and not scene.presenter.is_busy():
			if client.last_request != null and client.last_request.kind == TBattleRequest.Kind.TEAM_PREVIEW:
				driver.perform("default")
			else:
				choices += 1
				if choices < 2:
					driver.perform("move 1")
		await process_frame
		frame += 1
		if frame % STEP == 0:
			_shot("%s-%04d" % [tag, frame])
	client.forfeit()
	for i: int in 120:
		await process_frame
	session.close()


func _legends() -> void:
	var scene: TBattleScene = _fresh()
	scene.presenter.speed = 0.0
	var session: TBattleSession = TBattleSession.new(TBattleSetup.vs_ai(LEGENDS_TEAM, WALL_TEAM, TBattleBackend.SINGLES, "Nate", "Rival"))
	var client: TBattleLocalClient = session.client("p1")
	scene.bind(client)
	var driver: TSceneDriver = TSceneDriver.new(self, scene)
	session.start()
	var frame: int = 0
	var choices: int = -1
	while choices < LEGENDS_CHOICES.size() and not scene.ended and frame < 9000:
		if scene.is_choosing() and not scene.presenter.is_busy():
			if client.last_request != null and client.last_request.kind == TBattleRequest.Kind.TEAM_PREVIEW:
				driver.perform("default")
			else:
				choices += 1
				if choices < LEGENDS_CHOICES.size():
					scene.presenter.speed = 1.0
					driver.perform(LEGENDS_CHOICES[choices])
		await process_frame
		frame += 1
		if choices >= 0 and frame % STEP == 0:
			_shot("legends-%04d" % frame)
	session.close()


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


func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
