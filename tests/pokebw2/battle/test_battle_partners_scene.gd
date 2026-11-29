extends TTest
## The battle scene bound to partner seats (two players sharing a doubles side against the
## computer): menus only for the seat's own slot, choices only for that slot, the waiting-for-partner
## text, the party menu with the partner's Pokémon shown but not choosable, a forced switch of the
## partner's slot opening nothing; then whole battles with the real simulator, one scene per partner
## and both partners in one scene (`bind_partners`), and no orphan nodes.

const SCENE_PATH: String = "res://addons/tessera_pokebw2/battle/scene/battle_scene.tscn"
const SEED: String = "sodium,00112233445566778899aabbccddeeff"
const REAL_A: String = "Charizard @ Charcoal\nAbility: Blaze\nLevel: 50\n- Flamethrower\n- Air Slash\n- Protect\n- Dragon Pulse\n\nPikachu @ Light Ball\nAbility: Static\nLevel: 50\n- Thunderbolt\n- Quick Attack\n- Protect\n- Iron Tail\n\nEevee @ Eviolite\nAbility: Adaptability\nLevel: 50\n- Return\n- Quick Attack\n- Protect\n- Bite"
const REAL_B: String = "Lucario @ Life Orb\nAbility: Inner Focus\nLevel: 50\n- Aura Sphere\n- Flash Cannon\n- Extreme Speed\n- Protect\n\nGengar @ Spell Tag\nAbility: Cursed Body\nLevel: 50\n- Shadow Ball\n- Sludge Bomb\n- Protect\n- Thunderbolt\n\nLapras @ Leftovers\nAbility: Water Absorb\nLevel: 50\n- Surf\n- Ice Beam\n- Protect\n- Body Slam"
const REAL_AI: String = "Garchomp @ Choice Scarf\nAbility: Rough Skin\nLevel: 50\n- Earthquake\n- Dragon Claw\n- Rock Slide\n- Iron Head\n\nSnorlax @ Leftovers\nAbility: Thick Fat\nLevel: 50\n- Body Slam\n- Earthquake\n- Protect\n- Crunch\n\nTyranitar @ Smooth Rock\nAbility: Sand Stream\nLevel: 50\n- Rock Slide\n- Crunch\n- Protect\n- Earthquake\n\nVenusaur @ Black Sludge\nAbility: Overgrow\nLevel: 50\n- Sludge Bomb\n- Giga Drain\n- Protect\n- Sleep Powder"

const FIELD: PackedStringArray = [
	"|gametype|doubles",
	"|switch|p1a: Charizard|Charizard, L50, M|153/153",
	"|switch|p1b: Lucario|Lucario, L50, M|130/130",
	"|switch|p2a: Garchomp|Garchomp, L50, M|100/100",
	"|switch|p2b: Snorlax|Snorlax, L50, M|100/100",
	"|turn|1",
]


class FakeClient:
	extends TBattleClient
	var choices: PackedStringArray = PackedStringArray()
	var undo_count: int = 0

	func _init(p_seat: String, p_slot: int) -> void:
		seat = p_seat
		side = TBattleSetup.side_of(p_seat)
		slots = PackedInt32Array([p_slot])
		format = TBattleBackend.DOUBLES

	func choose(choice: String) -> void:
		choices.append(choice)

	func undo() -> void:
		undo_count += 1

	func is_active() -> bool:
		return true

	func play(lines: PackedStringArray) -> void:
		var events: Array[TBattleEvent] = []
		for text: String in lines:
			events.append(TBattleEvent.parse(text))
		events_received.emit(events)

	func send(data: Dictionary) -> void:
		last_request = TBattleRequest.from_dict(side, data)
		set_partner_waiting(not last_request.partner_slots.is_empty())
		request_received.emit(last_request)


class Rig:
	extends RefCounted
	var viewport: SubViewport
	var scene: TBattleScene
	var driver: TSceneDriver
	var sent: Array[String] = []
	var finished: Array[String] = []

	func on_sent(choice: String) -> void:
		sent.append(choice)

	func on_finished(winner: String) -> void:
		finished.append(winner)


class Seat:
	extends RefCounted
	var client: TBattleLocalClient
	var ai: TBattleRandomAI
	var rejections: PackedStringArray = PackedStringArray()
	var requests: Array[TBattleRequest] = []

	func _init(p_client: TBattleLocalClient) -> void:
		client = p_client
		ai = TBattleRandomAI.new("scene" + p_client.seat, 0.95)
		client.choice_rejected.connect(on_rejected)
		client.request_received.connect(on_request)

	func on_rejected(message: String) -> void:
		rejections.append(message)

	func on_request(request: TBattleRequest) -> void:
		requests.append(request)


var packed: PackedScene


func run() -> void:
	time_limit = 420.0
	packed = load(SCENE_PATH) as PackedScene
	await process_frame
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	await _test_reduced_requests()
	await _test_team_win()
	await _test_hot_seat_order()
	await _test_real_split()
	await _test_real_hot_seat()
	for i: int in 10:
		await process_frame
	check_eq(TShowdownEngine.open_battles(), 0, "no battle is left open")
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	check_eq(orphans_after, orphans_before, "no orphan nodes after freeing every scene")


func _win_message(client: TBattleClient, winner: String) -> String:
	var rig: Rig = _rig()
	rig.scene.bind(client)
	var events: Array[TBattleEvent] = []
	for text: String in ["|player|p1|Nate & Rosa||", "|player|p2|Colress||", "|win|" + winner]:
		events.append(TBattleEvent.parse(text))
	client.events_received.emit(events)
	await _frames(4)
	var shown: String = rig.scene.presenter.messages[-1] if not rig.scene.presenter.messages.is_empty() else ""
	await _free(rig)
	return shown


func _test_team_win() -> void:
	var locale: String = TranslationServer.get_locale()
	TranslationServer.set_locale("es")
	check_eq(await _win_message(FakeClient.new("p1a", 0), "Nate & Rosa"), "¡Nate y Rosa ganaron el combate!", "team win: plural verb and the translated connector")
	check_eq(await _win_message(FakeClient.new("p1b", 1), "Colress"), "¡Colress ganó el combate!", "team win: the computer's win stays singular")
	var single: TBattleClient = FakeClient.new("p1", 0)
	single.slots = PackedInt32Array()
	check_eq(await _win_message(single, "Nate & Rosa"), "¡Nate & Rosa ganó el combate!", "team win: a 1v1 player whose name has '&' keeps its name")
	TranslationServer.set_locale("en")
	check_eq(await _win_message(FakeClient.new("p1a", 0), "Nate & Rosa"), "Nate & Rosa won the battle!", "team win: English")
	TranslationServer.set_locale(locale)


func _rig() -> Rig:
	var rig: Rig = Rig.new()
	rig.viewport = SubViewport.new()
	rig.viewport.size = Vector2i(640, 360)
	root.add_child(rig.viewport)
	rig.scene = packed.instantiate() as TBattleScene
	rig.viewport.add_child(rig.scene)
	rig.scene.presenter.speed = 0.0
	rig.scene.choice_sent.connect(rig.on_sent)
	rig.scene.finished.connect(rig.on_finished)
	rig.driver = TSceneDriver.new(self, rig.scene)
	return rig


func _free(rig: Rig) -> void:
	rig.scene.unbind()
	rig.viewport.queue_free()
	await process_frame
	await process_frame


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _member(ident: String, details: String, condition: String, active: bool, partner: bool) -> Dictionary:
	var entry: Dictionary = {"ident": ident, "details": details, "condition": condition, "active": active}
	if partner:
		entry["partner"] = true
	else:
		entry["stats"] = {"atk": 100, "def": 100, "spa": 100, "spd": 100, "spe": 100}
		entry["moves"] = ["aurasphere", "protect"]
		entry["baseAbility"] = "innerfocus"
		entry["item"] = "lifeorb"
	return entry


func _team_b(lead_fainted: bool = false) -> Dictionary:
	return {"name": "Bea", "id": "p1", "pokemon": [
		_member("p1a: Charizard", "Charizard, L50, M", "153/153", true, true),
		_member("p1b: Lucario", "Lucario, L50, M", "0 fnt" if lead_fainted else "130/130", true, false),
		_member("p1: Pikachu", "Pikachu, L50, F", "95/95", false, true),
		_member("p1: Gengar", "Gengar, L50, M", "120/120", false, false),
	]}


func _move_slot() -> Dictionary:
	return {"moves": [
		{"move": "Aura Sphere", "id": "aurasphere", "pp": 32, "maxpp": 32, "target": "any", "disabled": false},
		{"move": "Protect", "id": "protect", "pp": 16, "maxpp": 16, "target": "self", "disabled": false},
	]}


func _waiting_partner() -> String:
	return tr(&"BATTLE_WAITING_PARTNER")


func _test_reduced_requests() -> void:
	var rig: Rig = _rig()
	var scene: TBattleScene = rig.scene
	var client: FakeClient = FakeClient.new("p1b", 1)
	scene.bind(client)
	client.send({"rqid": 3, "teamPreview": true, "maxChosenTeamSize": 4, "side": _team_b(), "slots": [1], "partnerSlots": [0]})
	await _frames(2)
	check(scene.party_menu.visible and scene.party_menu.mode == TBattlePartyMenu.Mode.PREVIEW, "preview: the party menu opens for the leads")
	check_eq(scene.preview_leads(), 1, "preview: a partner picks one lead")
	var buttons: Array[TBattlePartyButton] = scene.party_menu.buttons
	check(buttons[0].disabled and buttons[2].disabled, "preview: the partner's Pokémon are not choosable")
	check(buttons[0].tag_label.visible and buttons[0].tag_label.text == tr(&"BATTLE_PARTY_PARTNER"), "preview: the partner's Pokémon are tagged (%s)" % buttons[0].tag_label.text)
	check(not buttons[1].disabled and not buttons[3].disabled, "preview: the seat's own Pokémon are choosable")
	buttons[3].pressed.emit()
	check_eq(client.choices[-1], "team 42", "preview: one lead, then the seat's other Pokémon only")
	check_eq(scene.message_box.text(), _waiting_partner(), "preview: waiting for the partner")
	client.play(FIELD)
	client.send({"rqid": 4, "active": [{}, _move_slot()], "side": _team_b(), "slots": [1], "partnerSlots": [0]})
	await _frames(2)
	check(scene.command_menu.visible, "move: the command menu opens for the seat's slot")
	check_eq(scene._slot_index, 1, "move: the open slot is the seat's own (b)")
	check(not scene.command_menu.back_button.visible, "move: no Back to the partner's slot")
	check(scene.message_box.text().contains("Lucario"), "move: the prompt names the seat's Pokémon (%s)" % scene.message_box.text())
	scene.command_menu.party_button.pressed.emit()
	check(scene.party_menu.visible, "switch: the party menu opens")
	check(buttons[0].disabled and buttons[2].disabled, "switch: the partner's Pokémon are shown but not choosable")
	check(buttons[0].visible and buttons[2].visible, "switch: the partner's Pokémon are listed")
	check(not scene.party_menu.can_switch(1) and scene.party_menu.can_switch(3), "switch: own active cannot switch in, own bench can")
	buttons[1].pressed.emit()
	check(scene.party_menu.is_showing_actions() and scene.party_menu.shift_button.disabled, "switch: the active Pokémon's options say it is in battle")
	scene.party_menu.back_button.pressed.emit()
	check(scene.party_menu.visible and not scene.party_menu.is_showing_actions(), "switch: Back returns to the team")
	buttons[3].pressed.emit()
	scene.party_menu.shift_button.pressed.emit()
	check_eq(client.choices[-1], "pass, switch 4", "switch: the choice names only the seat's slot")
	check_eq(scene.message_box.text(), _waiting_partner(), "switch: waiting for the partner afterwards")
	scene.wait_cancel_button.pressed.emit()
	check_eq(client.undo_count, 1, "cancel: undo goes to the seat's client")
	check(scene.command_menu.visible, "cancel: the menu reopens")
	rig.driver.perform("move 1 2")
	check_eq(client.choices[-1], "pass, move 1 2", "move: a target choice for the seat's slot")
	client.send({"rqid": 5, "active": [{}, _move_slot()], "side": _team_b(), "slots": [1], "partnerSlots": [0]})
	await _frames(2)
	scene.command_menu.fight_button.pressed.emit()
	scene.move_menu.move_buttons[0].pressed.emit()
	check(scene.target_menu.visible, "move: targets open for a move that needs one")
	check(scene.target_menu.near_buttons[0].visible and not scene.target_menu.near_buttons[0].disabled, "move: the ally (the partner's Pokémon) is a target")
	scene.target_menu.near_buttons[0].pressed.emit()
	check_eq(client.choices[-1], "pass, move 1 -1", "move: targeting the partner's Pokémon")
	client.send({"rqid": 6, "wait": true, "side": _team_b(), "slots": [], "partnerSlots": [0]})
	await _frames(2)
	check(not scene.is_choosing(), "partner's forced switch: no menu opens")
	check_eq(scene.message_box.text(), _waiting_partner(), "partner's forced switch: waiting for the partner")
	client.set_partner_waiting(false)
	check_eq(scene.message_box.text(), tr(&"BATTLE_WAITING"), "partner chose: the waiting text no longer names the partner")
	client.set_partner_waiting(true)
	check_eq(scene.message_box.text(), _waiting_partner(), "partner owes again: waiting for the partner")
	var before: int = client.choices.size()
	client.send({"rqid": 7, "forceSwitch": [false, true], "side": _team_b(true), "slots": [1], "partnerSlots": []})
	await _frames(2)
	check(scene.party_menu.visible and scene.party_menu.mode == TBattlePartyMenu.Mode.FORCED, "own forced switch: the party menu opens")
	check_eq(scene._slot_index, 1, "own forced switch: for the seat's slot")
	check(buttons[0].disabled and buttons[2].disabled and not buttons[3].disabled, "own forced switch: only the seat's bench is choosable")
	buttons[3].pressed.emit()
	scene.party_menu.shift_button.pressed.emit()
	check_eq(client.choices.size(), before + 1, "own forced switch: one choice")
	check_eq(client.choices[-1], "pass, switch 4", "own forced switch: the seat's slot only")
	check_eq(scene.message_box.text(), tr(&"BATTLE_WAITING"), "own forced switch: plain waiting when the partner owes nothing")
	client.choice_rejected.emit("BATTLE_REJECT_NOT_YOUR_POKEMON")
	await _frames(2)
	check(scene.party_menu.visible, "rejected: the request reopens")
	check(scene.message_box.text().contains(tr(&"BATTLE_REJECT_NOT_YOUR_POKEMON")), "rejected: the translated reason (%s)" % scene.message_box.text())
	await _free(rig)


func _test_hot_seat_order() -> void:
	var rig: Rig = _rig()
	var scene: TBattleScene = rig.scene
	var a: FakeClient = FakeClient.new("p1a", 0)
	var b: FakeClient = FakeClient.new("p1b", 1)
	scene.bind_partners(a, b)
	var team_a: Dictionary = _team_b()
	team_a["pokemon"][0].erase("partner")
	team_a["pokemon"][1]["partner"] = true
	team_a["pokemon"][2].erase("partner")
	team_a["pokemon"][3]["partner"] = true
	a.send({"rqid": 2, "active": [_move_slot(), {}], "side": team_a, "slots": [0], "partnerSlots": [1]})
	b.send({"rqid": 2, "active": [{}, _move_slot()], "side": _team_b(), "slots": [1], "partnerSlots": [0]})
	await _frames(2)
	check(scene.command_menu.visible and scene.controller == a, "hot-seat: partner a chooses first")
	check_eq(scene._slot_index, 0, "hot-seat: for slot a")
	rig.driver.perform("move 2")
	await _frames(2)
	check_eq(a.choices, PackedStringArray(["move 2, pass"]), "hot-seat: a's choice goes to a's client")
	check(scene.command_menu.visible and scene.controller == b, "hot-seat: then partner b gets the menus")
	check_eq(scene._slot_index, 1, "hot-seat: for slot b")
	check(not scene.command_menu.back_button.visible, "hot-seat: no Back into a's slot")
	rig.driver.perform("move 2")
	check_eq(b.choices, PackedStringArray(["pass, move 2"]), "hot-seat: b's choice goes to b's client")
	check_eq(scene.message_box.text(), tr(&"BATTLE_WAITING"), "hot-seat: plain waiting once both chose")
	scene.wait_cancel_button.pressed.emit()
	check(b.undo_count == 1 and a.undo_count == 0, "hot-seat: cancel undoes the last partner's choice")
	check(scene.command_menu.visible and scene.controller == b, "hot-seat: b chooses again")
	rig.driver.perform("move 2")
	a.send({"rqid": 3, "wait": true, "side": team_a, "slots": [], "partnerSlots": [1]})
	b.send({"rqid": 3, "forceSwitch": [false, true], "side": _team_b(true), "slots": [1], "partnerSlots": []})
	await _frames(2)
	check(scene.party_menu.visible and scene.controller == b, "hot-seat: the partner with a forced switch gets the menu, the waiting one none")
	scene.party_menu.buttons[3].pressed.emit()
	check(scene.party_menu.is_showing_actions(), "hot-seat: touching a Pokémon shows its options (B2W2)")
	scene.party_menu.shift_button.pressed.emit()
	await _frames(2)
	check_eq(b.choices[-1], "pass, switch 4", "hot-seat: forced switch for b's slot")
	check(not scene.is_choosing(), "hot-seat: nothing left to choose")
	await _free(rig)


func _check_parts(choice: String, request: TBattleRequest, label: String) -> bool:
	if request.kind == TBattleRequest.Kind.TEAM_PREVIEW:
		for position: String in choice.substr(5).split(""):
			if request.team[int(position) - 1].partner:
				return false
		return true
	var parts: PackedStringArray = choice.split(", ")
	if parts.size() != request.force_switch.size() and parts.size() != request.active.size():
		push_error("%s: %s for %s" % [label, choice, JSON.stringify(request.raw)])
		return false
	for slot: int in parts.size():
		if not request.owns(slot) and parts[slot] != "pass":
			return false
		if parts[slot].begins_with("switch ") and request.team[int(parts[slot].substr(7)) - 1].partner:
			return false
	return true


func _open_slot_ok(scene: TBattleScene) -> bool:
	if scene.request.kind == TBattleRequest.Kind.TEAM_PREVIEW:
		return true
	return scene.request.owns(scene._slot_index) and not scene.request.slots.is_empty()


func _check_party(scene: TBattleScene, label: String) -> void:
	var request: TBattleRequest = scene.request
	scene.command_menu.party_button.pressed.emit()
	var partners: int = 0
	var shown_ok: bool = true
	for i: int in request.team.size():
		var button: TBattlePartyButton = scene.party_menu.buttons[i]
		if request.team[i].partner:
			partners += 1
			shown_ok = shown_ok and button.visible and button.disabled and button.tag_label.visible
		elif not request.team[i].active and not request.team[i].fainted:
			shown_ok = shown_ok and not button.disabled
	check(partners > 0 and shown_ok, "%s: the party menu lists %d partner Pokémon, shown and not choosable, own bench choosable" % [label, partners])
	scene.party_menu.back_button.pressed.emit()
	check(scene.command_menu.visible, "%s: back from the party menu" % label)


func _test_real_split() -> void:
	var setup: TBattleSetup = TBattleSetup.team_vs_ai(REAL_A, REAL_B, REAL_AI, "Nate", "Rosa", "Colress")
	setup.battle_seed = SEED
	var session: TBattleSession = TBattleSession.new(setup)
	var seats: Array[Seat] = [Seat.new(session.client("p1a")), Seat.new(session.client("p1b"))]
	var rigs: Array[Rig] = [_rig(), _rig()]
	for i: int in 2:
		rigs[i].scene.bind(seats[i].client)
	check_eq(session.start(), OK, "split: starts with TShowdownEngine")
	var wrong_slot: int = 0
	var wrong_choice: int = 0
	var choices: Array[int] = [0, 0]
	var waiting_partner: int = 0
	var stale_partner_text: int = 0
	var partner_switch_idle: int = 0
	var party_checked: bool = false
	var deadline: int = Time.get_ticks_msec() + 200000
	while Time.get_ticks_msec() < deadline and not (rigs[0].scene.ended and rigs[1].scene.ended):
		await process_frame
		for i: int in 2:
			var scene: TBattleScene = rigs[i].scene
			var other: TBattleScene = rigs[1 - i].scene
			if scene.ended or scene.presenter.is_busy():
				continue
			if not scene.is_choosing():
				if scene.request != null and scene.request.is_wait() and not scene.request.partner_slots.is_empty() and other.request != null and other.request.kind == TBattleRequest.Kind.SWITCH and other.is_choosing():
					partner_switch_idle += 1
				continue
			if not _open_slot_ok(scene):
				wrong_slot += 1
			if not party_checked and scene.request.kind == TBattleRequest.Kind.MOVE and scene.command_menu.visible and scene.command_menu.party_button.visible and not scene.command_menu.party_button.disabled:
				_check_party(scene, "split %s" % seats[i].client.seat)
				party_checked = true
			var request: TBattleRequest = scene.request
			var sent_before: int = rigs[i].sent.size()
			var choice: String = seats[i].ai.choose(request)
			rigs[i].driver.perform(choice if not choice.is_empty() else "default")
			if rigs[i].sent.size() == sent_before + 1:
				choices[i] += 1
				if not _check_parts(rigs[i].sent[-1], request, "split"):
					wrong_choice += 1
					push_error("split %s sent %s" % [seats[i].client.seat, rigs[i].sent[-1]])
				if not other.ended and not request.partner_slots.is_empty() and scene.message_box.text() == _waiting_partner():
					waiting_partner += 1
				if not seats[i].client.partner_waiting and scene.message_box.text() == _waiting_partner():
					stale_partner_text += 1
	check(rigs[0].scene.ended and rigs[1].scene.ended, "split: both scenes see the battle end")
	check(rigs[0].finished.size() == 1 and rigs[0].finished == rigs[1].finished, "split: same winner on both scenes (%s / %s)" % [str(rigs[0].finished), str(rigs[1].finished)])
	check(rigs[0].finished.size() == 1 and (rigs[0].finished[0] == "Nate & Rosa" or rigs[0].finished[0] == "Colress"), "split: the team or the AI wins")
	check(choices[0] > 2 and choices[1] > 2, "split: each partner chose through its menus (%d, %d)" % [choices[0], choices[1]])
	check_eq(wrong_slot, 0, "split: menus open only for the scene's own slot")
	check_eq(stale_partner_text, 0, "split: 'waiting for your partner' only while the partner still owes a choice")
	check_eq(wrong_choice, 0, "split: every choice is for the scene's own slot and Pokémon")
	check(waiting_partner > 0, "split: the waiting-for-partner text shows (%d times)" % waiting_partner)
	check(party_checked, "split: the party menu was checked mid-battle")
	check(seats[0].rejections.is_empty() and seats[1].rejections.is_empty(), "split: no choice rejected (%s %s)" % [", ".join(seats[0].rejections), ", ".join(seats[1].rejections)])
	print("[partners scene] split: %d + %d choices, waiting text %d, partner forced switch frames idle %d, winner %s" % [choices[0], choices[1], waiting_partner, partner_switch_idle, str(rigs[0].finished)])
	for rig: Rig in rigs:
		await _free(rig)
	for i: int in 30:
		if not session.has_thread():
			break
		await create_timer(0.1).timeout
	session.close()


func _test_real_hot_seat() -> void:
	var setup: TBattleSetup = TBattleSetup.team_vs_ai(REAL_B, REAL_A, REAL_AI, "Rosa", "Nate", "Colress")
	setup.battle_seed = "sodium,ffeeddccbbaa99887766554433221100"
	var session: TBattleSession = TBattleSession.new(setup)
	var seats: Array[Seat] = [Seat.new(session.client("p1a")), Seat.new(session.client("p1b"))]
	var rig: Rig = _rig()
	var scene: TBattleScene = rig.scene
	scene.bind_partners(seats[0].client, seats[1].client)
	check_eq(session.start(), OK, "hot-seat: starts with TShowdownEngine")
	var by_seat: Dictionary[String, int] = {"p1a": 0, "p1b": 0}
	var wrong: int = 0
	var handovers: int = 0
	var last_seat: String = ""
	var deadline: int = Time.get_ticks_msec() + 200000
	while Time.get_ticks_msec() < deadline and not scene.ended:
		if not await rig.driver.settle(1200):
			continue
		if scene.ended:
			break
		var seat: String = scene.controller.seat
		var request: TBattleRequest = scene.request
		if not _open_slot_ok(scene) or scene.controller.last_request != request:
			wrong += 1
		var ai: TBattleRandomAI = seats[0].ai if seat == "p1a" else seats[1].ai
		var choice: String = ai.choose(request)
		var before: int = rig.sent.size()
		rig.driver.perform(choice if not choice.is_empty() else "default")
		if rig.sent.size() == before + 1:
			by_seat[seat] += 1
			if not _check_parts(rig.sent[-1], request, "hot-seat"):
				wrong += 1
				push_error("hot-seat %s sent %s" % [seat, rig.sent[-1]])
			if not last_seat.is_empty() and last_seat != seat:
				handovers += 1
			last_seat = seat
		await process_frame
	check(scene.ended and rig.finished.size() == 1, "hot-seat: the battle ends (%s)" % str(rig.finished))
	check(by_seat["p1a"] > 2 and by_seat["p1b"] > 2, "hot-seat: both partners chose in the one scene (%d, %d)" % [by_seat["p1a"], by_seat["p1b"]])
	check(handovers > 2, "hot-seat: the menus pass between the partners (%d handovers)" % handovers)
	check_eq(wrong, 0, "hot-seat: each choice is for the choosing partner's slot, sent by its client")
	check(seats[0].rejections.is_empty() and seats[1].rejections.is_empty(), "hot-seat: no choice rejected (%s %s)" % [", ".join(seats[0].rejections), ", ".join(seats[1].rejections)])
	print("[partners scene] hot-seat: %d + %d choices, %d handovers, winner %s" % [by_seat["p1a"], by_seat["p1b"], handovers, str(rig.finished)])
	await _free(rig)
	for i: int in 30:
		if not session.has_thread():
			break
		await create_timer(0.1).timeout
	session.close()
