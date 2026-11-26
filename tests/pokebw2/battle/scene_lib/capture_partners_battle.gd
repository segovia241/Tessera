extends SceneTree
## Plays a partners battle against the AI with the real simulator, one scene per partner (partner a
## on top, partner b below), choices pressed on the menus, and saves screenshots; then one turn of
## both partners in one scene (`bind_partners`):
## godot --path . --resolution 640x360 -s res://tests/pokebw2/battle/scene_lib/capture_partners_battle.gd -- <output prefix>
const SCENE_PATH: String = "res://addons/tessera_pokebw2/battle/scene/battle_scene.tscn"
const SEED: String = "sodium,00112233445566778899aabbccddeeff"
const TEAM_A: String = "Charizard @ Charcoal\nAbility: Blaze\nLevel: 50\n- Flamethrower\n- Air Slash\n- Protect\n- Dragon Pulse\n\nPikachu @ Light Ball\nAbility: Static\nLevel: 50\n- Thunderbolt\n- Quick Attack\n- Protect\n- Iron Tail\n\nEevee @ Eviolite\nAbility: Adaptability\nLevel: 50\n- Return\n- Quick Attack\n- Protect\n- Bite"
const TEAM_B: String = "Lucario @ Life Orb\nAbility: Inner Focus\nLevel: 50\n- Aura Sphere\n- Flash Cannon\n- Extreme Speed\n- Protect\n\nGengar @ Spell Tag\nAbility: Cursed Body\nLevel: 50\n- Shadow Ball\n- Sludge Bomb\n- Protect\n- Thunderbolt\n\nLapras @ Leftovers\nAbility: Water Absorb\nLevel: 50\n- Surf\n- Ice Beam\n- Protect\n- Body Slam"
const TEAM_AI: String = "Garchomp @ Choice Scarf\nAbility: Rough Skin\nLevel: 50\n- Earthquake\n- Dragon Claw\n- Rock Slide\n- Iron Head\n\nSnorlax @ Leftovers\nAbility: Thick Fat\nLevel: 50\n- Body Slam\n- Earthquake\n- Protect\n- Crunch\n\nTyranitar @ Smooth Rock\nAbility: Sand Stream\nLevel: 50\n- Rock Slide\n- Crunch\n- Protect\n- Earthquake\n\nVenusaur @ Black Sludge\nAbility: Overgrow\nLevel: 50\n- Sludge Bomb\n- Giga Drain\n- Protect\n- Sleep Powder"

var _out: String = ""
var _views: Array[SubViewport] = []


func _init() -> void:
	_out = OS.get_cmdline_user_args()[0]
	_run.call_deferred()


func _shot(tag: String) -> void:
	for i: int in 6:
		await process_frame
	RenderingServer.force_draw(false)
	RenderingServer.force_draw(false)
	var image: Image = Image.create_empty(1280, 720 * _views.size(), false, Image.FORMAT_RGBA8)
	for i: int in _views.size():
		var part: Image = _views[i].get_texture().get_image()
		part.convert(Image.FORMAT_RGBA8)
		part.resize(1280, 720, Image.INTERPOLATE_NEAREST)
		image.blit_rect(part, Rect2i(0, 0, 1280, 720), Vector2i(0, 720 * i))
	image.save_png("%s-%s.png" % [_out, tag])
	print("[shot] ", tag)


func _view() -> TBattleScene:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(640, 360)
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	_views.append(viewport)
	var scene: TBattleScene = (load(SCENE_PATH) as PackedScene).instantiate() as TBattleScene
	viewport.add_child(scene)
	scene.presenter.speed = 0.0
	return scene


func _clear() -> void:
	for viewport: SubViewport in _views:
		viewport.queue_free()
	_views.clear()
	await process_frame


func _ready_to_choose(scene: TBattleScene) -> bool:
	return not scene.ended and scene.is_choosing() and not scene.presenter.is_busy()


func _split() -> void:
	var setup: TBattleSetup = TBattleSetup.team_vs_ai(TEAM_A, TEAM_B, TEAM_AI, "Nate", "Rosa", "Colress")
	setup.battle_seed = SEED
	var session: TBattleSession = TBattleSession.new(setup)
	var clients: Array[TBattleLocalClient] = [session.client("p1a"), session.client("p1b")]
	var scenes: Array[TBattleScene] = [_view(), _view()]
	var ais: Array[TBattleRandomAI] = [TBattleRandomAI.new("shot-a", 0.95), TBattleRandomAI.new("shot-b", 0.95)]
	var drivers: Array[TSceneDriver] = []
	for i: int in 2:
		scenes[i].bind(clients[i])
		drivers.append(TSceneDriver.new(self, scenes[i]))
	session.start()
	var moves: Array[int] = [0, 0]
	var turn_one: bool = false
	var party_shot: bool = false
	var mid_shot: bool = false
	var started: int = Time.get_ticks_msec()
	while not (scenes[0].ended and scenes[1].ended) and Time.get_ticks_msec() - started < 120000:
		await process_frame
		if not turn_one and _ready_to_choose(scenes[0]) and _ready_to_choose(scenes[1]) and scenes[0].request.kind == TBattleRequest.Kind.MOVE and scenes[1].request.kind == TBattleRequest.Kind.MOVE:
			turn_one = true
			await _shot("turn1-both-choose")
			drivers[0].perform(ais[0].choose(scenes[0].request))
			await _shot("turn1-a-waits-b-chooses")
			scenes[1].command_menu.party_button.pressed.emit()
			party_shot = true
			await _shot("party-partner-not-choosable")
			scenes[1].party_menu.back_button.pressed.emit()
			continue
		for i: int in 2:
			if not _ready_to_choose(scenes[i]):
				continue
			if scenes[i].request.kind == TBattleRequest.Kind.MOVE:
				moves[i] += 1
			if not mid_shot and moves[0] >= 4 and moves[1] >= 4:
				mid_shot = true
				await _shot("mid-battle")
			var choice: String = ais[i].choose(scenes[i].request)
			drivers[i].perform(choice if not choice.is_empty() else "default")
	await _shot("end")
	print("[partners] split: ended %s %s, party shot %s, %.1f s" % [str(scenes[0].ended), str(scenes[1].ended), str(party_shot), (Time.get_ticks_msec() - started) / 1000.0])
	for scene: TBattleScene in scenes:
		scene.unbind()
	await _clear()
	session.close()


func _hot_seat() -> void:
	var setup: TBattleSetup = TBattleSetup.team_vs_ai(TEAM_A, TEAM_B, TEAM_AI, "Nate", "Rosa", "Colress")
	setup.battle_seed = SEED
	var session: TBattleSession = TBattleSession.new(setup)
	var scene: TBattleScene = _view()
	scene.bind_partners(session.client("p1a"), session.client("p1b"))
	var driver: TSceneDriver = TSceneDriver.new(self, scene)
	var ai: TBattleRandomAI = TBattleRandomAI.new("shot-hot", 0.95)
	session.start()
	var started: int = Time.get_ticks_msec()
	var shots: int = 0
	while shots < 2 and Time.get_ticks_msec() - started < 60000:
		if not await driver.settle(1200):
			continue
		if scene.request.kind == TBattleRequest.Kind.MOVE:
			await _shot("hotseat-turn1-%s" % scene.controller.seat)
			shots += 1
		var choice: String = ai.choose(scene.request)
		driver.perform(choice if not choice.is_empty() else "default")
		await process_frame
	scene.unbind()
	await _clear()
	session.close()


func _run() -> void:
	root.size = Vector2i(640, 360)
	root.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	TranslationServer.set_locale("es")
	await _split()
	await _hot_seat()
	for i: int in 30:
		await create_timer(0.1).timeout
	quit()
