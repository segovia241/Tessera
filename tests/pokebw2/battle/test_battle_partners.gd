extends TTest
## Two partners sharing a doubles side against the computer (TBattleSetup.team_vs_ai): reduced
## requests, merged choices, choices for the other slot or the other's Pokémon rejected, forced
## switches asking only the partner concerned, undo per partner, a partner handed to the AI,
## replay of the record and leaks; with the scripted backend and with the real simulator.

const DEADLINE_MS: int = 15000
const SEED: String = "sodium,00112233445566778899aabbccddeeff"
const REAL_A: String = "Charizard @ Charcoal\nAbility: Blaze\nLevel: 50\n- Flamethrower\n- Air Slash\n- Protect\n- Dragon Pulse\n\nPikachu @ Light Ball\nAbility: Static\nLevel: 50\n- Thunderbolt\n- Quick Attack\n- Protect\n- Iron Tail\n\nEevee @ Eviolite\nAbility: Adaptability\nLevel: 50\n- Return\n- Quick Attack\n- Protect\n- Bite"
const REAL_B: String = "Lucario @ Life Orb\nAbility: Inner Focus\nLevel: 50\n- Aura Sphere\n- Flash Cannon\n- Extreme Speed\n- Protect\n\nGengar @ Spell Tag\nAbility: Cursed Body\nLevel: 50\n- Shadow Ball\n- Sludge Bomb\n- Protect\n- Thunderbolt\n\nLapras @ Leftovers\nAbility: Water Absorb\nLevel: 50\n- Surf\n- Ice Beam\n- Protect\n- Body Slam"
const REAL_AI: String = "Garchomp @ Choice Scarf\nAbility: Rough Skin\nLevel: 50\n- Earthquake\n- Dragon Claw\n- Rock Slide\n- Iron Head\n\nSnorlax @ Leftovers\nAbility: Thick Fat\nLevel: 50\n- Body Slam\n- Earthquake\n- Protect\n- Crunch\n\nTyranitar @ Smooth Rock\nAbility: Sand Stream\nLevel: 50\n- Rock Slide\n- Crunch\n- Protect\n- Earthquake\n\nVenusaur @ Black Sludge\nAbility: Overgrow\nLevel: 50\n- Sludge Bomb\n- Giga Drain\n- Protect\n- Sleep Powder"


func run() -> void:
	time_limit = 300.0
	_test_setup()
	_test_delegated_switch()
	await _test_hot_seat(false)
	await _test_hot_seat(true)
	await _test_rejections_and_undo()
	await _test_forced_switch()
	await _test_hand_to_ai()
	await _test_no_leaks()
	await _test_real_engine()


func _wait(condition: Callable, ms: int = DEADLINE_MS) -> bool:
	var deadline: int = Time.get_ticks_msec() + ms
	while not condition.call():
		if Time.get_ticks_msec() > deadline:
			return false
		await process_frame
	return true


func _backend(preview: bool = false) -> TScriptedBattleBackend:
	var backend: TScriptedBattleBackend = TScriptedBattleBackend.new()
	backend.turn_delay_ms = 1
	backend.team_preview = preview
	return backend


func _setup() -> TBattleSetup:
	var setup: TBattleSetup = TBattleSetup.team_vs_ai(TBattleFixtures.PARTNER_A, TBattleFixtures.PARTNER_B, TBattleFixtures.TEAM_B, "Ann", "Bea", "Rival")
	setup.battle_seed = SEED
	return setup


func _request_text(seat: TBattleTestSeat) -> String:
	var texts: PackedStringArray = PackedStringArray()
	for request: TBattleRequest in seat.requests:
		texts.append(JSON.stringify(request.raw))
	return "\n".join(texts)


func _test_setup() -> void:
	var setup: TBattleSetup = _setup()
	check(setup.is_valid(), "setup: team_vs_ai is valid")
	check_eq(setup.seat_ids(), PackedStringArray(["p1a", "p1b", "p2"]), "setup: seats are the two partners and the AI")
	check_eq(setup.name_of("p1"), "Ann & Bea", "setup: the side is named after both partners")
	var merged: PackedStringArray = TBattleSetup.team_members(setup.teams["p1"])
	check_eq(merged.size(), 4, "setup: the side's team has both partners' members")
	check(merged[0].begins_with("Volt") and merged[1].begins_with("Mind"), "setup: the two leads come first (a's, then b's)")
	check(merged[2].begins_with("Flare") and merged[3].begins_with("Pebble"), "setup: then a's other members, then b's")
	check_eq(setup.partner_owners("p1"), PackedStringArray(["p1a", "p1b", "p1a", "p1b"]), "setup: owners per team position")
	check_eq(setup.initial_slots("p1b"), PackedInt32Array([1]), "setup: partner b starts in slot b")
	var big: TBattleSetup = TBattleSetup.team_vs_ai(TBattleFixtures.TEAM_A + "\n" + TBattleFixtures.PARTNER_A, TBattleFixtures.PARTNER_B, TBattleFixtures.TEAM_B)
	check(not big.is_valid(), "setup: a partner team over partner_team_size is invalid")
	big.partner_team_size = 6
	check(big.is_valid(), "setup: partner_team_size is configurable")
	var singles: TBattleSetup = _setup()
	singles.format = TBattleBackend.SINGLES
	check(not singles.is_valid(), "setup: partners need doubles")
	check(TBattleSetup.vs_ai("a", "b").seat_ids() == PackedStringArray(["p1", "p2"]), "setup: a 1v1 battle keeps one seat per side")


func _mon(name: String, condition: String, active: bool) -> Dictionary:
	return {"ident": "p1: " + name, "details": name + ", L50", "condition": condition, "active": active,
		"moves": ["tackle"], "item": "secretitem"}


func _test_delegated_switch() -> void:
	var group: TBattlePartners = TBattlePartners.new("p1", PackedStringArray(["p1a", "p1b"]), PackedStringArray(["p1a", "p1b", "p1a", "p1b"]))
	var team: Array = [_mon("Volt", "0 fnt", true), _mon("Mind", "100/200", true), _mon("Flare", "0 fnt", false), _mon("Pebble", "50/100", false)]
	group.update(TBattleRequest.from_dict("p1", {"rqid": 7, "forceSwitch": [true, false], "side": {"id": "p1", "pokemon": team}}))
	check(not group.owes("p1a"), "delegated switch: a has nobody left, so it is not asked")
	check_eq(group.owed["p1b"], PackedInt32Array([0]), "delegated switch: b fills a's empty slot from its own bench")
	check(group.reduced["p1a"].is_wait() and group.reduced["p1a"].partner_slots == PackedInt32Array([0]), "delegated switch: a waits for its partner")
	check_eq(group.submit("p1b", "switch 3"), TBattleSession.REJECT_NOT_YOUR_POKEMON, "delegated switch: b cannot bring a's Pokémon")
	check_eq(group.submit("p1b", "switch Pebble"), "", "delegated switch: b brings its own (by name)")
	check_eq(group.merged(), "switch 4, pass", "delegated switch: merged choice")
	group.on_accepted(group.merged())
	check_eq(group.owners, PackedStringArray(["p1b", "p1b", "p1a", "p1a"]), "delegated switch: b now owns both slots")
	var after: Array = [_mon("Pebble", "50/100", true), _mon("Mind", "100/200", true), _mon("Flare", "0 fnt", false), _mon("Volt", "0 fnt", false)]
	group.update(TBattleRequest.from_dict("p1", {"rqid": 8, "active": [{"moves": [{"move": "Tackle", "id": "tackle", "target": "normal"}]}, {"moves": [{"move": "Tackle", "id": "tackle", "target": "normal"}]}], "side": {"id": "p1", "pokemon": after}}))
	check_eq(group.owed["p1b"], PackedInt32Array([0, 1]), "delegated switch: b chooses for both slots next turn")
	check(not JSON.stringify(group.reduced["p1a"].raw).contains("secretitem") or group.reduced["p1a"].team[2].partner == false, "delegated switch: a still gets its own members' sets only")
	check(not JSON.stringify(group.reduced["p1b"].raw["side"]["pokemon"][2]).contains("secretitem"), "delegated switch: b gets no set of a's members")
	check_eq(group.submit("p1b", "move 1 1, move 1 2"), "", "delegated switch: b answers for both slots")
	check_eq(group.merged(), "move 1 1, move 1 2", "delegated switch: b's full choice is the side's")
	var both: TBattlePartners = TBattlePartners.new("p1", PackedStringArray(["p1a", "p1b"]), PackedStringArray(["p1a", "p1b"]))
	var slot_data: Dictionary = {"moves": [{"move": "Tackle", "id": "tackle", "target": "normal"}], "canTerastallize": "Normal"}
	both.update(TBattleRequest.from_dict("p1", {"rqid": 1, "active": [slot_data, slot_data.duplicate(true)], "side": {"id": "p1", "pokemon": [_mon("Volt", "10/10", true), _mon("Mind", "10/10", true)]}}))
	check_eq(both.submit("p1a", "move 1 1 terastallize"), "", "mechanic: a terastallizes")
	check_eq(both.submit("p1b", "move 1 2 terastallize"), TBattleSession.REJECT_MECHANIC_TAKEN, "mechanic: b cannot terastallize in the same turn (one per side)")
	check_eq(both.submit("p1b", "move 1 2"), "", "mechanic: b moves without it")
	check_eq(both.merged(), "move 1 1 terastallize, move 1 2", "mechanic: merged")


func _seats(session: TBattleSession) -> Array[TBattleTestSeat]:
	var a: TBattleTestSeat = TBattleTestSeat.new(session.client("p1a"), "partner-a")
	var b: TBattleTestSeat = TBattleTestSeat.new(session.client("p1b"), "partner-b")
	return [a, b]


func _check_partner_privacy(seats: Array[TBattleTestSeat], label: String) -> void:
	var others: Array[PackedStringArray] = [TBattleFixtures.SECRETS_PARTNER_B, TBattleFixtures.SECRETS_PARTNER_A]
	for i: int in 2:
		var seat: TBattleTestSeat = seats[i]
		var name: String = ["a", "b"][i]
		var leak: String = TBattleFixtures.find_any(_request_text(seat), others[i])
		check(leak.is_empty(), "%s: partner %s's requests never carry the other partner's moves, items or abilities (found '%s')" % [label, name, leak])
		var foe: String = TBattleFixtures.find_any(seat.text(), TBattleFixtures.secrets_of("p2"))
		check(foe.is_empty(), "%s: partner %s never sees the AI side's exact HP or items (found '%s')" % [label, name, foe])
		var ally_exact: int = 0
		for event: TBattleEvent in seat.events:
			check(event.private_side.is_empty() or event.private_side == "p1", "%s: partner %s only gets p1's private versions" % [label, name])
			if event.private_side == "p1" and event.actor_slot() != ["a", "b"][i]:
				ally_exact += 1
		check(ally_exact > 0, "%s: partner %s sees its ally's exact HP (%d lines)" % [label, name, ally_exact])
		for request: TBattleRequest in seat.requests:
			check_eq(request.side, "p1", "%s: partner %s's requests are p1's" % [label, name])


func _check_slots(seats: Array[TBattleTestSeat], label: String) -> void:
	var foreign: int = 0
	var shared: int = 0
	var by_rqid: Dictionary[int, Array] = {}
	for i: int in 2:
		var seat_id: String = ["p1a", "p1b"][i]
		for request: TBattleRequest in seats[i].requests:
			if request.is_wait():
				continue
			if not by_rqid.has(request.rqid):
				by_rqid[request.rqid] = []
			by_rqid[request.rqid].append_array(Array(request.slots))
			for slot: int in request.active.size():
				if not request.owns(slot) and not request.active[slot].moves.is_empty():
					foreign += 1
			for member: TBattleRequest.TeamMember in request.team:
				if member.partner and (not member.moves.is_empty() or not member.item.is_empty()):
					foreign += 1
			for position: int in request.switch_targets():
				if request.team[position - 1].partner:
					foreign += 1
			check(seat_id == seats[i].client.seat, "%s: the seat id" % label)
	for rqid: int in by_rqid.keys():
		var slots: Array = by_rqid[rqid]
		var unique: Dictionary = {}
		for slot: Variant in slots:
			if unique.has(slot):
				shared += 1
			unique[slot] = true
	check_eq(foreign, 0, "%s: a partner never gets the other slot's moves, the partner's sets or the partner's Pokémon as switch targets" % label)
	check_eq(shared, 0, "%s: no slot is ever asked of both partners" % label)


func _p1_inputs(record: TBattleRecord) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for input: String in record.inputs:
		if input.begins_with(">p1 "):
			result.append(input)
	return result


func _merged_inputs(record: TBattleRecord) -> int:
	var count: int = 0
	for input: String in record.inputs:
		if input.begins_with(">p1 ") and input.contains(", "):
			count += 1
	return count


func _test_hot_seat(preview: bool) -> void:
	var label: String = "hot-seat" + (" with team preview" if preview else "")
	var backend: TScriptedBattleBackend = _backend(preview)
	var session: TBattleSession = TBattleSession.new(_setup(), backend)
	check(session.client("p1") == null, "%s: a side with partners has no whole-side client" % label)
	check(session.client("p2") == null, "%s: the AI has no client" % label)
	var seats: Array[TBattleTestSeat] = _seats(session)
	check_eq(seats[0].client.slots, PackedInt32Array([0]), "%s: partner a's client owns slot a" % label)
	check_eq(seats[1].client.side, "p1", "%s: partner b's client is on p1" % label)
	var requests_for: PackedStringArray = PackedStringArray()
	session.side_request.connect(func(seat: String, _r: TBattleRequest) -> void: requests_for.append(seat))
	check_eq(session.start(), OK, "%s: starts" % label)
	check(await _wait(func() -> bool: return seats[0].ended > 0 and seats[1].ended > 0), "%s: the battle ends for both partners" % label)
	check_eq(seats[0].winner, seats[1].winner, "%s: same winner for both (%s)" % [label, seats[0].winner])
	check(seats[0].winner == "Ann & Bea" or seats[0].winner == "Rival", "%s: the team or the AI wins (%s)" % [label, seats[0].winner])
	check(not requests_for.has("p2") and not requests_for.has("p1"), "%s: requests go to partner seats only" % label)
	check(seats[0].rejections.is_empty() and seats[1].rejections.is_empty(), "%s: choices made from the reduced requests are accepted (%s %s)" % [label, ", ".join(seats[0].rejections), ", ".join(seats[1].rejections)])
	check(_merged_inputs(session.record) > 0, "%s: the backend gets merged side choices (%d)" % [label, _merged_inputs(session.record)])
	if preview:
		var team: String = ""
		for input: String in session.record.inputs:
			if input.begins_with(">p1 team "):
				team = input
		check(not team.is_empty(), "%s: one merged team order is recorded (%s)" % [label, team])
		check(team.substr(9, 1) in ["1", "3"] and team.substr(10, 1) in ["2", "4"], "%s: a's lead first, then b's (%s)" % [label, team])
	check_eq(backend.main_thread_calls, 0, "%s: the backend never runs on the main thread" % label)
	_check_partner_privacy(seats, label)
	_check_slots(seats, label)
	await _wait(func() -> bool: return not session.has_thread())
	var replayed: PackedStringArray = session.record.replay(_backend(preview))
	check_eq(replayed, session.record.raw_log, "%s: the record replays to the same log" % label)


func _first_partner_member(request: TBattleRequest, partner: bool) -> int:
	for i: int in request.team.size():
		if request.team[i].partner == partner and not request.team[i].active:
			return i + 1
	return 0


func _test_rejections_and_undo() -> void:
	var session: TBattleSession = TBattleSession.new(_setup(), _backend())
	var seats: Array[TBattleTestSeat] = _seats(session)
	seats[0].autoplay = false
	seats[1].autoplay = false
	var rejected_sides: PackedStringArray = PackedStringArray()
	session.side_rejected.connect(func(seat: String, message: String) -> void: rejected_sides.append("%s %s" % [seat, message]))
	session.start()
	check(await _wait(func() -> bool: return seats[0].requests.size() == 1 and seats[1].requests.size() == 1), "rules: both partners get a request")
	var a: TBattleRequest = seats[0].requests[0]
	var b: TBattleRequest = seats[1].requests[0]
	check_eq(a.rqid, b.rqid, "rules: one side request, same rqid for both")
	check_eq(a.slots, PackedInt32Array([0]), "rules: partner a chooses for slot a")
	check_eq(b.slots, PackedInt32Array([1]), "rules: partner b chooses for slot b")
	check_eq(a.partner_slots, PackedInt32Array([1]), "rules: a knows b chooses for slot b")
	check(a.active[1].moves.is_empty() and not a.active[0].moves.is_empty(), "rules: a only gets its own slot's moves")
	check(session.is_waiting_for("p1a") and session.is_waiting_for("p1b"), "rules: both partners are waited for")
	var foreign: int = _first_partner_member(a, true)
	var own: int = _first_partner_member(a, false)
	check(foreign > 0 and own > 0, "rules: a sees its own bench and the partner's (%d, %d)" % [own, foreign])
	check(not a.switch_targets().has(foreign) and a.switch_targets().has(own), "rules: only a's own Pokémon are switch targets")
	seats[0].client.choose("pass, move 1 1")
	seats[0].client.choose("move 1 1, move 1 2")
	seats[0].client.choose("switch %d" % foreign)
	seats[0].client.choose("move 1 1, move 1 1, move 1 1")
	session.choose("p1", "move 1 1, move 1 2", a.rqid)
	check(await _wait(func() -> bool: return seats[0].rejections.size() == 4 and rejected_sides.size() == 5), "rules: the bad choices are rejected (%s)" % ", ".join(rejected_sides))
	check_eq(seats[0].rejections[0], TBattleSession.REJECT_NOT_YOUR_SLOT, "rules: a cannot leave its own slot to pass and choose for b's")
	check_eq(seats[0].rejections[1], TBattleSession.REJECT_NOT_YOUR_SLOT, "rules: a cannot choose for b's slot")
	check_eq(seats[0].rejections[2], TBattleSession.REJECT_NOT_YOUR_POKEMON, "rules: a cannot switch in b's Pokémon")
	check_eq(seats[0].rejections[3], TBattleSession.REJECT_MALFORMED, "rules: too many parts are malformed")
	check(rejected_sides.has("p1 " + TBattleSession.REJECT_NOT_YOUR_SLOT), "rules: a whole-side choice is refused when the side has partners")
	seats[0].client.choose("move 1 1")
	check(await _wait(func() -> bool: return not session.is_waiting_for("p1a")), "undo: a's choice for its slot is accepted")
	check(session.is_waiting_for("p1b"), "undo: b is still waited for")
	check_eq(_p1_inputs(session.record).size(), 0, "undo: nothing reaches the simulator before both chose")
	seats[0].client.undo()
	check(await _wait(func() -> bool: return session.is_waiting_for("p1a")), "undo: a is waited for again after its undo")
	seats[0].client.choose("switch %d" % own)
	seats[1].client.choose("pass, move 2 2")
	check(await _wait(func() -> bool: return seats[0].requests.size() >= 2 and seats[1].requests.size() >= 2), "undo: the turn resolves once both chose")
	check_eq(_p1_inputs(session.record)[0], ">p1 switch %d, move 2 2" % own, "merge: a's switch and b's move become one side choice")
	check(not session.record.inputs.has(">p1 undo"), "undo: a partner's undo before the merge never reaches the simulator")
	var next: TBattleRequest = seats[0].requests[seats[0].requests.size() - 1]
	if not next.is_wait() and next.kind == TBattleRequest.Kind.MOVE:
		check_eq(next.team[0].name, a.team[own - 1].name, "merge: a's switched-in Pokémon is now in slot a")
		check(not next.team[0].partner, "ownership: the Pokémon a switched in is still a's")
	session.close()
	check_eq(seats[0].ended, 1, "close: ends for partner a")
	check_eq(seats[1].ended, 1, "close: ends for partner b")


func _test_forced_switch() -> void:
	var one_sided: int = 0
	var delegated: int = 0
	var problems: PackedStringArray = PackedStringArray()
	for round_index: int in 6:
		var setup: TBattleSetup = _setup()
		setup.battle_seed = "sodium,%032x" % (round_index * 7919 + 17)
		var session: TBattleSession = TBattleSession.new(setup, _backend())
		var seats: Array[TBattleTestSeat] = _seats(session)
		session.start()
		await _wait(func() -> bool: return seats[0].ended > 0 and seats[1].ended > 0)
		var kinds: Dictionary[int, Array] = {}
		for i: int in 2:
			for request: TBattleRequest in seats[i].requests:
				if not kinds.has(request.rqid):
					kinds[request.rqid] = [null, null]
				kinds[request.rqid][i] = request
		for rqid: int in kinds.keys():
			var pair: Array = kinds[rqid]
			var ra: TBattleRequest = pair[0]
			var rb: TBattleRequest = pair[1]
			if ra == null or rb == null:
				continue
			var switches: int = int(ra.kind == TBattleRequest.Kind.SWITCH) + int(rb.kind == TBattleRequest.Kind.SWITCH)
			if switches == 1 and (ra.is_wait() or rb.is_wait()):
				one_sided += 1
			for request: TBattleRequest in [ra, rb]:
				if request.kind != TBattleRequest.Kind.SWITCH:
					continue
				for slot: int in request.force_switch.size():
					if request.force_switch[slot] and not request.owns(slot):
						problems.append("rqid %d slot %d" % [rqid, slot])
				if request.slots.size() == 2 or (request.slots.size() == 1 and request.team[request.slots[0]].partner):
					delegated += 1
		problems.append_array(seats[0].rejections)
		problems.append_array(seats[1].rejections)
		session.close()
	check(one_sided > 0, "forced switch: when one slot must be refilled only its partner is asked, the other waits (%d times)" % one_sided)
	check(problems.is_empty(), "forced switch: flags only for the seat's own slots and no rejection (%s)" % ", ".join(problems))
	print("[partners] forced switches asking one partner: %d, slots filled by the other partner: %d" % [one_sided, delegated])


func _test_hand_to_ai() -> void:
	var session: TBattleSession = TBattleSession.new(_setup(), _backend())
	var seats: Array[TBattleTestSeat] = _seats(session)
	seats[1].autoplay = false
	session.start()
	check(await _wait(func() -> bool: return seats[1].requests.size() == 1 and seats[0].requests.size() == 1), "AI takeover: first requests")
	session.choose_for("p1b")
	check(await _wait(func() -> bool: return seats[1].requests.size() >= 2 or seats[0].ended > 0), "AI takeover: choose_for answers b's request once")
	var before: int = seats[1].requests.size()
	session.hand_to_ai("p1b")
	check(not session.is_waiting_for("p1b"), "AI takeover: the seat is no longer waited for")
	check(await _wait(func() -> bool: return seats[0].ended > 0), "AI takeover: the battle goes on to the end with a's choices and the AI for b")
	check(seats[1].requests.size() <= before, "AI takeover: the handed seat gets no more requests")
	check(seats[0].rejections.is_empty(), "AI takeover: a's choices are still accepted")
	check(session.client("p1b") == seats[1].client or session.client("p1b") == null, "AI takeover: no new client for an AI seat")
	await _wait(func() -> bool: return not session.has_thread())
	check_eq(session.record.replay(_backend()), session.record.raw_log, "AI takeover: the record still replays")


func _test_no_leaks() -> void:
	await _one_battle()
	await process_frame
	var objects: int = int(Performance.get_monitor(Performance.OBJECT_COUNT))
	var resources: int = int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
	for i: int in 3:
		await _one_battle()
	await process_frame
	await process_frame
	check_eq(int(Performance.get_monitor(Performance.OBJECT_COUNT)), objects, "leaks: object count is back after 3 partner battles")
	check_eq(int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), resources, "leaks: resource count is back")


func _one_battle() -> void:
	var session: TBattleSession = TBattleSession.new(_setup(), _backend())
	var seats: Array[TBattleTestSeat] = _seats(session)
	session.start()
	await _wait(func() -> bool: return seats[0].ended > 0 and not session.has_thread())


func _untimed(lines: PackedStringArray) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for line: String in lines:
		if not line.begins_with("|t:|"):
			out.append(line)
	return out


func _test_real_engine() -> void:
	var setup: TBattleSetup = TBattleSetup.team_vs_ai(REAL_A, REAL_B, REAL_AI, "Nate", "Rosa", "Colress")
	setup.battle_seed = SEED
	var session: TBattleSession = TBattleSession.new(setup)
	var seats: Array[TBattleTestSeat] = _seats(session)
	var started: int = Time.get_ticks_msec()
	check_eq(session.start(), OK, "real: starts with TShowdownEngine")
	check(await _wait(func() -> bool: return seats[0].ended > 0 and seats[1].ended > 0, 180000), "real: the partners' battle against the AI ends")
	check_eq(seats[0].winner, seats[1].winner, "real: same winner for both partners (%s)" % seats[0].winner)
	check(seats[0].winner == "Nate & Rosa" or seats[0].winner == "Colress", "real: the team or the AI wins (%s)" % seats[0].winner)
	check(seats[0].rejections.is_empty() and seats[1].rejections.is_empty(), "real: every partner choice is accepted (%s %s)" % [", ".join(seats[0].rejections), ", ".join(seats[1].rejections)])
	var team: String = ""
	for input: String in session.record.inputs:
		if input.begins_with(">p1 team "):
			team = input
	check(not team.is_empty(), "real: team preview gives one merged order (%s)" % team)
	check(_merged_inputs(session.record) > 2, "real: merged side choices reach Showdown (%d)" % _merged_inputs(session.record))
	_check_slots(seats, "real")
	var foe_exact: PackedStringArray = PackedStringArray()
	var ally_exact: int = 0
	for i: int in 2:
		for event: TBattleEvent in seats[i].events:
			if event.type != "-damage" and event.type != "switch" and event.type != "-heal":
				continue
			var hp: String = event.arg(2) if event.type == "switch" else event.arg(1)
			if hp.is_empty() or hp.begins_with("0"):
				continue
			if event.actor_side() == "p2" and not hp.get_slice(" ", 0).ends_with("/100"):
				foe_exact.append(event.line)
			elif event.actor_side() == "p1" and event.actor_slot() != ["a", "b"][i] and not hp.get_slice(" ", 0).ends_with("/100"):
				ally_exact += 1
	check(foe_exact.is_empty(), "real: partners only get percentages for the AI side (%s)" % ", ".join(foe_exact.slice(0, 3)))
	check(ally_exact > 0, "real: each partner sees its ally's exact HP (%d lines)" % ally_exact)
	print("[partners] real battle: %d inputs, %.1f s, winner %s" % [session.record.inputs.size(), (Time.get_ticks_msec() - started) / 1000.0, seats[0].winner])
	await _wait(func() -> bool: return not session.has_thread(), 5000)
	var replayed: PackedStringArray = session.record.replay(TShowdownEngine.new())
	check_eq(_untimed(replayed), _untimed(session.record.raw_log), "real: the record replays to the same log (timestamps aside)")
	session.close()
	for i: int in 10:
		await process_frame
	check_eq(TShowdownEngine.open_battles(), 0, "real: no battle is left open")
	check(PSDexMod.Dex == null, "real: the Dex caches are released")
