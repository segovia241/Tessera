extends SceneTree
## One side of a real online battle for screenshots: run it twice, as host and guest, over ENet on
## this machine. The host challenges, the guest accepts, the host runs TShowdownEngine, and each
## game plays its seat through its own battle scene, pressing the menus. Each saves screenshots of
## its own view and prints what it sees, to compare both sides:
## godot --path . --resolution 1280x720 -s res://tests/pokebw2/battle/scene_lib/capture_net_battle.gd -- role=host port=27600 out=<prefix> [format=doubles]
## godot --path . --resolution 1280x720 -s res://tests/pokebw2/battle/scene_lib/capture_net_battle.gd -- role=guest port=27600 out=<prefix> [format=doubles]

const SCENE_PATH: String = "res://addons/tessera_pokebw2/battle/scene/battle_scene.tscn"
const TEAM_HOST: String = "Charizard @ Charizardite X\nAbility: Blaze\nLevel: 50\n- Flare Blitz\n- Dragon Claw\n- Earthquake\n- Roost\n\nPikachu @ Light Ball\nAbility: Static\nLevel: 50\n- Thunderbolt\n- Quick Attack\n- Iron Tail\n- Protect\n\nEevee @ Eviolite\nAbility: Adaptability\nLevel: 50\n- Return\n- Quick Attack\n- Protect\n- Bite"
const TEAM_GUEST: String = "Lucario @ Lucarionite\nAbility: Inner Focus\nLevel: 50\n- Aura Sphere\n- Flash Cannon\n- Extreme Speed\n- Protect\n\nEevee @ Eviolite\nAbility: Adaptability\nLevel: 50\n- Return\n- Quick Attack\n- Protect\n- Bite\n\nPikachu @ Light Ball\nAbility: Static\nLevel: 50\n- Thunderbolt\n- Quick Attack\n- Iron Tail\n- Protect"

var _role: String = "host"
var _port: int = 27600
var _out: String = ""
var _format: String = TBattleBackend.SINGLES
var _session: TNetSession
var _net: TBattleNet
var _client: TBattleNetClient
var _scene: TBattleScene


func _init() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var key: String = arg.get_slice("=", 0)
		var value: String = arg.get_slice("=", 1)
		match key:
			"role":
				_role = value
			"port":
				_port = value.to_int()
			"out":
				_out = value
			"format":
				_format = TBattleBackend.DOUBLES if value == "doubles" else TBattleBackend.SINGLES
	_run.call_deferred()


func _poll() -> void:
	if _session != null:
		_session.poll()
	if _net != null:
		_net.poll()


func _wait_until(condition: Callable, seconds: float) -> bool:
	var waited: float = 0.0
	while not condition.call() and waited < seconds:
		await process_frame
		waited += get_root().get_process_delta_time()
	return condition.call()


func _shot(tag: String) -> void:
	if _out.is_empty() or DisplayServer.get_name() == "headless":
		return
	for i: int in 6:
		await process_frame
	RenderingServer.force_draw(false)
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png("%s-%s-%s.png" % [_out, _role, tag])
	print("[net-shot] %s %s" % [_role, tag])


func _say(tag: String) -> void:
	var parts: PackedStringArray = PackedStringArray()
	for slot: TBattleSlot in _scene.active_slots():
		if slot.mon != null:
			parts.append("%s %s %s/%s %s" % [slot.name, slot.mon.name, str(slot.hp_box.hp_bar.value), str(slot.hp_box.hp_bar.max_value), slot.hp_box.hp_text.text if slot.hp_box.hp_text != null and slot.hp_box.hp_text.visible else "-"])
	print("[net-view] %s %s side=%s | %s" % [_role, tag, _client.side, " | ".join(parts)])


func _run() -> void:
	root.size = Vector2i(1280, 720)
	TranslationServer.set_locale("es")
	process_frame.connect(_poll)
	_session = TNetSession.new()
	_session.game_id = "tessera_battle_capture"
	_session.player_name = "Nate" if _role == "host" else "Rosa"
	_net = TBattleNet.new(_session)
	_net.battle_started.connect(func(client: TBattleNetClient) -> void: _client = client)
	var enet: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	if _role == "host":
		enet.create_server(_port, 4)
		_session.host(enet)
		if not await _wait_until(func() -> bool: return _session.players().size() >= 2, 30.0):
			print("[net] host: nobody joined")
			quit(1)
			return
		var guest: int = 0
		for peer: int in _session.players().keys():
			if peer != _session.local_peer_id():
				guest = peer
		_net.challenge(guest, _format, TEAM_HOST)
	else:
		enet.create_client("127.0.0.1", _port)
		_session.join(enet)
		_net.challenged.connect(func(challenger: int, challenge_id: int, _f: String) -> void: _net.accept(challenger, challenge_id, TEAM_GUEST))
	if not await _wait_until(func() -> bool: return _client != null, 30.0):
		print("[net] %s: the battle did not start" % _role)
		quit(1)
		return
	await _play()
	quit()


func _play() -> void:
	var container: SubViewportContainer = SubViewportContainer.new()
	container.stretch = true
	container.stretch_shrink = 2
	container.size = Vector2(1280, 720)
	container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(container)
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(640, 360)
	container.add_child(viewport)
	_scene = (load(SCENE_PATH) as PackedScene).instantiate() as TBattleScene
	viewport.add_child(_scene)
	_scene.presenter.speed = 0.0
	_scene.bind(_client)
	if OS.get_environment("TESSERA_NET_TRACE") == "1":
		_client.events_received.connect(func(events: Array[TBattleEvent]) -> void:
			for e: TBattleEvent in events:
				if e.type in ["switch", "-damage", "-heal"]:
					print("[net-line] %s %s" % [_role, e.line]))
	var driver: TSceneDriver = TSceneDriver.new(self, _scene)
	var ai: TBattleRandomAI = TBattleRandomAI.new("net-" + _role, 0.9, 1.0)
	var finished: Array[String] = []
	_scene.finished.connect(func(winner: String) -> void: finished.append(winner))
	var turn: int = 0
	var started: int = Time.get_ticks_msec()
	while finished.is_empty() and Time.get_ticks_msec() - started < 120000:
		if not await driver.settle(1200):
			continue
		if not finished.is_empty() or _client.last_request == null:
			break
		if turn == 1 or turn == 3:
			_say("turn%02d" % turn)
			await _shot("turn%02d" % turn)
		if turn == 1 and _scene.command_menu.visible:
			_scene.command_menu.fight_button.pressed.emit()
			await _shot("moves")
			_scene.move_menu.back_button.pressed.emit()
		var choice: String = ai.choose(_client.last_request)
		driver.perform(choice if not choice.is_empty() else "default")
		turn += 1
	await _wait_until(func() -> bool: return not finished.is_empty(), 20.0)
	await _shot("end")
	print("[net-end] %s side=%s choices=%d winner=%s reason=%s" % [_role, _client.side, turn, finished[0] if not finished.is_empty() else "?", _client.end_reason])
	for i: int in 30:
		await process_frame
