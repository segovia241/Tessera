extends SceneTree
## One side of a real online battle for screenshots: run it twice, as host and guest, over ENet on
## this machine. The host challenges, the guest accepts, the host runs TShowdownEngine, and each
## game plays its seat through its own battle scene, pressing the menus. Each saves screenshots of
## its own view and prints what it sees, to compare both sides:
## godot --path . --resolution 1280x720 -s res://tests/pokebw2/battle/scene_lib/capture_net_battle.gd -- role=host port=27600 out=<prefix> [format=doubles]
## godot --path . --resolution 1280x720 -s res://tests/pokebw2/battle/scene_lib/capture_net_battle.gd -- role=guest port=27600 out=<prefix> [format=doubles]
## With `mode=partners` the host invites the guest to team up instead: host = partner a ("p1a"),
## guest = partner b ("p1b"), and the host's computer player is the opponent on p2. Each game then
## also prints every choice it made with the slots it was asked for ("[net-choice]"), and saves
## shots of the first turn, a "waiting for your partner" screen, the party menu, mid-battle and the end.

const SCENE_PATH: String = "res://addons/tessera_pokebw2/battle/scene/battle_scene.tscn"
const TEAM_HOST: String = "Charizard @ Charizardite X\nAbility: Blaze\nLevel: 50\n- Flare Blitz\n- Dragon Claw\n- Earthquake\n- Roost\n\nPikachu @ Light Ball\nAbility: Static\nLevel: 50\n- Thunderbolt\n- Quick Attack\n- Iron Tail\n- Protect\n\nEevee @ Eviolite\nAbility: Adaptability\nLevel: 50\n- Return\n- Quick Attack\n- Protect\n- Bite"
const TEAM_AI: String = "Garchomp @ Choice Scarf\nAbility: Rough Skin\nLevel: 50\n- Earthquake\n- Dragon Claw\n- Rock Slide\n- Iron Head\n\nSnorlax @ Leftovers\nAbility: Thick Fat\nLevel: 50\n- Body Slam\n- Earthquake\n- Protect\n- Crunch\n\nTyranitar @ Smooth Rock\nAbility: Sand Stream\nLevel: 50\n- Rock Slide\n- Crunch\n- Protect\n- Earthquake\n\nVenusaur @ Black Sludge\nAbility: Overgrow\nLevel: 50\n- Sludge Bomb\n- Giga Drain\n- Protect\n- Sleep Powder"
const TEAM_GUEST: String = "Lucario @ Lucarionite\nAbility: Inner Focus\nLevel: 50\n- Aura Sphere\n- Flash Cannon\n- Extreme Speed\n- Protect\n\nEevee @ Eviolite\nAbility: Adaptability\nLevel: 50\n- Return\n- Quick Attack\n- Protect\n- Bite\n\nPikachu @ Light Ball\nAbility: Static\nLevel: 50\n- Thunderbolt\n- Quick Attack\n- Iron Tail\n- Protect"

var _role: String = "host"
var _port: int = 27600
var _out: String = ""
var _format: String = TBattleBackend.SINGLES
var _partners: bool = false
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
			"mode":
				_partners = value == "partners"
				if _partners:
					_format = TBattleBackend.DOUBLES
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
	print("[net-view] %s %s seat=%s | %s" % [_role, tag, _client.seat, " | ".join(parts)])


var _party_open_done: bool = false


func _partner_turn(turn: int, party_done: bool) -> void:
	_party_open_done = false
	if turn == 1 or turn == 5:
		_say("turn%02d" % turn)
		await _shot("first" if turn == 1 else "mid")
	if not party_done and turn >= 1 and _role == "guest" and _scene.command_menu.visible and _scene.command_menu.party_button.visible and not _scene.command_menu.party_button.disabled:
		_scene.command_menu.party_button.pressed.emit()
		var own: int = 0
		var partner: int = 0
		for button: TBattlePartyButton in _scene.party_menu.buttons:
			if button.visible and not button.disabled:
				own += 1
		for member: TBattleRequest.TeamMember in _scene.request.team:
			if member.partner:
				partner += 1
		print("[net-party] %s choosable=%d partner_members=%d" % [_role, own, partner])
		await _shot("party")
		_scene.party_menu.back_button.pressed.emit()
		_party_open_done = true


func _own_only(request: TBattleRequest, choice: String) -> bool:
	if request.kind == TBattleRequest.Kind.TEAM_PREVIEW:
		for c: String in choice.substr(5).split(""):
			if c.is_valid_int() and int(c) <= request.team.size() and request.team[int(c) - 1].partner:
				return false
		return true
	var parts: PackedStringArray = choice.split(", ")
	for slot: int in parts.size():
		if parts[slot] != "pass" and not request.owns(slot):
			return false
		if parts[slot].begins_with("switch ") and request.team[int(parts[slot].substr(7)) - 1].partner:
			return false
	return true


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
		if _partners:
			_net.partner_ai_team = TEAM_AI
			_net.partner_ai_name = "Colress"
			_net.invite_partner(guest, TEAM_HOST)
		else:
			_net.challenge(guest, _format, TEAM_HOST)
	else:
		enet.create_client("127.0.0.1", _port)
		_session.join(enet)
		_net.challenged.connect(func(challenger: int, challenge_id: int, _f: String) -> void: _net.accept(challenger, challenge_id, TEAM_GUEST))
		_net.partner_invited.connect(func(inviter: int, invite_id: int) -> void: _net.accept_partner(inviter, invite_id, TEAM_GUEST))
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
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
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
	var ai: TBattleRandomAI = TBattleRandomAI.new("net-" + _role, 0.9, 0.3 if _partners else 1.0)
	var finished: Array[String] = []
	_scene.finished.connect(func(winner: String) -> void: finished.append(winner))
	var turn: int = 0
	var started: int = Time.get_ticks_msec()
	var waiting_shot: bool = false
	var party_shot: bool = false
	while finished.is_empty() and Time.get_ticks_msec() - started < 150000:
		if not await driver.settle(1200):
			continue
		if not finished.is_empty() or _client.last_request == null:
			break
		if _partners:
			await _partner_turn(turn, party_shot)
			party_shot = party_shot or _party_open_done
		elif turn == 1 or turn == 3:
			_say("turn%02d" % turn)
			await _shot("turn%02d" % turn)
		if not _partners and turn == 1 and _scene.command_menu.visible:
			_scene.command_menu.fight_button.pressed.emit()
			await _shot("moves")
			_scene.move_menu.back_button.pressed.emit()
		if _partners and turn == (2 if _role == "host" else 3):
			await create_timer(1.5).timeout
		var asked: TBattleRequest = _scene.request
		var choice: String = ai.choose(asked)
		driver.perform(choice if not choice.is_empty() else "default")
		if _partners:
			print("[net-choice] %s seat=%s kind=%d slots=%s own=%d choice=%s" % [_role, _client.seat, asked.kind, str(Array(asked.slots)), 1 if _own_only(asked, choice) else 0, choice])
			if not waiting_shot and turn >= 1 and _scene.is_waiting_for_partner():
				waiting_shot = true
				await _shot("waiting")
		turn += 1
	await _wait_until(func() -> bool: return not finished.is_empty(), 20.0)
	await _shot("end")
	print("[net-end] %s side=%s choices=%d winner=%s reason=%s" % [_role, _client.side, turn, finished[0] if not finished.is_empty() else "?", _client.end_reason])
	for i: int in 30:
		await process_frame
