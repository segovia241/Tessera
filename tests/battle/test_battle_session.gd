extends TTest
## TBattleSession against the scripted backend: worker thread, per-seat filtering, AI seats,
## hot-seat, illegal and stale choices, undo, forfeit, cancel mid-turn, replay and leaks.

const DEADLINE_MS: int = 10000


class ForfeitBackend:
	extends TScriptedBattleBackend

	func forfeit(side: String) -> void:
		scripted_forfeit(side)


class Seat:
	extends RefCounted
	var client: TBattleClient
	var bot: TBattleRandomAI
	var events: Array[TBattleEvent] = []
	var requests: Array[TBattleRequest] = []
	var rejections: PackedStringArray = PackedStringArray()
	var winner: String = ""
	var ended: int = 0
	var autoplay: bool = true

	func _init(p_client: TBattleClient, bot_seed: String) -> void:
		client = p_client
		bot = TBattleRandomAI.new(bot_seed)
		client.events_received.connect(_on_events)
		client.request_received.connect(_on_request)
		client.choice_rejected.connect(_on_rejected)
		client.ended.connect(_on_ended)

	func _on_events(list: Array[TBattleEvent]) -> void:
		events.append_array(list)

	func _on_rejected(message: String) -> void:
		rejections.append(message)

	func _on_ended(name: String) -> void:
		winner = name
		ended += 1

	func _on_request(request: TBattleRequest) -> void:
		requests.append(request)
		if autoplay and not request.is_wait():
			client.choose(bot.choose(request))

	func text() -> String:
		var lines: PackedStringArray = PackedStringArray()
		for event: TBattleEvent in events:
			lines.append(event.line)
		return "\n".join(lines)


func run() -> void:
	await _test_vs_ai()
	await _test_hot_seat()
	await _test_ai_vs_ai_and_replay()
	await _test_doubles()
	await _test_team_preview()
	await _test_rejections_and_undo()
	await _test_forfeit()
	await _test_cancel_mid_turn()
	await _test_dropped_mid_battle()
	await _test_no_leaks()


func _wait(condition: Callable, ms: int = DEADLINE_MS) -> bool:
	var deadline: int = Time.get_ticks_msec() + ms
	while not condition.call():
		if Time.get_ticks_msec() > deadline:
			return false
		await process_frame
	return true


func _backend(delay: int = 2) -> TScriptedBattleBackend:
	var backend: TScriptedBattleBackend = TScriptedBattleBackend.new()
	backend.turn_delay_ms = delay
	return backend


func _check_private(seat: Seat, side: String, label: String) -> void:
	var other: String = "p2" if side == "p1" else "p1"
	var leak: String = TBattleFixtures.find_any(seat.text(), TBattleFixtures.secrets_of(other))
	check(leak.is_empty(), "%s: %s never sees %s's private data (found '%s')" % [label, side, other, leak])
	var own: int = 0
	for event: TBattleEvent in seat.events:
		check(event.private_side.is_empty() or event.private_side == side, "%s: %s only gets its own private versions" % [label, side])
		if event.private_side == side:
			own += 1
	check(own > 0, "%s: %s gets the private versions of its own lines (%d)" % [label, side, own])
	for request: TBattleRequest in seat.requests:
		check_eq(request.side, side, "%s: %s only gets its own requests" % [label, side])


func _test_vs_ai() -> void:
	var backend: TScriptedBattleBackend = _backend()
	var setup: TBattleSetup = TBattleSetup.vs_ai(TBattleFixtures.TEAM_A, TBattleFixtures.TEAM_B, TBattleBackend.SINGLES, "Ann", "Rival")
	setup.battle_seed = "sodium,00112233445566778899aabbccddeeff"
	var session: TBattleSession = TBattleSession.new(setup, backend)
	var requests_for: PackedStringArray = PackedStringArray()
	session.side_request.connect(func(side: String, _r: TBattleRequest) -> void: requests_for.append(side))
	var seat: Seat = Seat.new(session.client("p1"), "player")
	check(session.client("p2") == null, "an AI seat has no local client")
	check(session.client("p1") == seat.client, "client() returns the same live client")
	check_eq(session.start(), OK, "vs AI: starts")
	check(session.has_thread(), "vs AI: runs on a worker thread")
	check(await _wait(func() -> bool: return seat.ended > 0), "vs AI: the battle ends")
	check_eq(seat.ended, 1, "vs AI: ended once")
	check(seat.winner == "Ann" or seat.winner == "Rival", "vs AI: a player wins (%s)" % seat.winner)
	check_eq(backend.main_thread_calls, 0, "vs AI: the backend never runs on the main thread (%d calls)" % backend.calls)
	check(not requests_for.has("p2"), "vs AI: the AI's requests never leave the worker")
	check(seat.requests.size() >= 2, "vs AI: the player got requests (%d)" % seat.requests.size())
	_check_private(seat, "p1", "vs AI")
	check(seat.rejections.is_empty(), "vs AI: random legal choices are accepted (%s)" % ", ".join(seat.rejections))
	check(not seat.client.is_active(), "vs AI: the client is inactive at the end")
	check(await _wait(func() -> bool: return not session.has_thread()), "vs AI: the worker thread is joined")
	check(session.record.inputs.size() >= 2, "vs AI: the record has the inputs (%d)" % session.record.inputs.size())
	check(session.record.inputs[0].begins_with(">p"), "vs AI: inputs use the input log syntax")
	check_eq(session.record.winner, seat.winner, "vs AI: the record keeps the winner")
	check_eq(session.record.setup.battle_seed, setup.battle_seed, "vs AI: the record keeps the seed")


func _test_hot_seat() -> void:
	var backend: TScriptedBattleBackend = _backend()
	var setup: TBattleSetup = TBattleSetup.hot_seat(TBattleFixtures.TEAM_A, TBattleFixtures.TEAM_B)
	var session: TBattleSession = TBattleSession.new(setup, backend)
	check(not session.setup.battle_seed.is_empty(), "hot-seat: a seed is picked when none is given")
	var one: Seat = Seat.new(session.client("p1"), "one")
	var two: Seat = Seat.new(session.client("p2"), "two")
	session.start()
	check(await _wait(func() -> bool: return one.ended > 0 and two.ended > 0), "hot-seat: the battle ends for both")
	check_eq(one.winner, two.winner, "hot-seat: both see the same winner")
	_check_private(one, "p1", "hot-seat")
	_check_private(two, "p2", "hot-seat")
	check_eq(one.events.size(), two.events.size(), "hot-seat: both seats get every line, filtered")
	check_eq(backend.main_thread_calls, 0, "hot-seat: no backend call on the main thread")
	check(one.rejections.is_empty() and two.rejections.is_empty(), "hot-seat: no choice rejected")


func _test_ai_vs_ai_and_replay() -> void:
	var setup: TBattleSetup = TBattleSetup.hot_seat(TBattleFixtures.TEAM_A, TBattleFixtures.TEAM_B)
	setup.seats = {"p1": TBattleSetup.Seat.AI, "p2": TBattleSetup.Seat.AI}
	setup.battle_seed = "sodium,ffeeddccbbaa99887766554433221100"
	var session: TBattleSession = TBattleSession.new(setup, _backend(0))
	var public_lines: PackedStringArray = PackedStringArray()
	session.public_events.connect(func(list: Array[TBattleEvent]) -> void:
		for event: TBattleEvent in list:
			public_lines.append(event.line))
	var results: Array[String] = []
	session.ended.connect(func(name: String, reason: String) -> void: results.append_array([name, reason]))
	session.start()
	check(await _wait(func() -> bool: return not results.is_empty()), "AI vs AI: ends")
	check_eq(results[1], TBattleSession.REASON_FINISHED, "AI vs AI: a normal end has no reason")
	var leak: String = TBattleFixtures.find_any("\n".join(public_lines), TBattleFixtures.secrets_of("p1") + TBattleFixtures.secrets_of("p2"))
	check(leak.is_empty(), "AI vs AI: public events hold no private data (%s)" % leak)
	var replayed: PackedStringArray = session.record.replay(_backend(0))
	check(not session.record.raw_log.is_empty(), "AI vs AI: the record keeps the raw log")
	check_eq(replayed, session.record.raw_log, "AI vs AI: replaying setup + inputs gives the same log")
	var again: TBattleSession = TBattleSession.new(setup, _backend(0))
	var again_done: Array[bool] = []
	again.ended.connect(func(_n: String, _r: String) -> void: again_done.append(true))
	again.start()
	check(await _wait(func() -> bool: return not again_done.is_empty()), "AI vs AI: second run ends")
	check_eq(again.record.inputs, session.record.inputs, "AI vs AI: same seed, same AI choices")


func _test_doubles() -> void:
	var backend: TScriptedBattleBackend = _backend()
	var setup: TBattleSetup = TBattleSetup.vs_ai(TBattleFixtures.TEAM_A, TBattleFixtures.TEAM_B, TBattleBackend.DOUBLES)
	var session: TBattleSession = TBattleSession.new(setup, backend)
	var seat: Seat = Seat.new(session.client("p1"), "doubles")
	session.start()
	check(await _wait(func() -> bool: return seat.ended > 0), "doubles: ends")
	check(seat.requests[0].active.size() == 2, "doubles: requests have two active slots")
	check(seat.rejections.is_empty(), "doubles: random choices with targets are legal (%s)" % ", ".join(seat.rejections))
	var doubles_input: bool = false
	for input: String in session.record.inputs:
		doubles_input = doubles_input or input.contains(", ")
	check(doubles_input, "doubles: inputs carry one action per slot")
	_check_private(seat, "p1", "doubles")


func _test_team_preview() -> void:
	var backend: TScriptedBattleBackend = _backend()
	backend.team_preview = true
	var session: TBattleSession = TBattleSession.new(TBattleSetup.vs_ai(TBattleFixtures.TEAM_A, TBattleFixtures.TEAM_B), backend)
	var seat: Seat = Seat.new(session.client("p1"), "preview")
	session.start()
	check(await _wait(func() -> bool: return seat.ended > 0), "team preview: ends")
	check_eq(seat.requests[0].kind, TBattleRequest.Kind.TEAM_PREVIEW, "team preview: first request is team preview")
	check(session.record.inputs[0].contains(" team ") or session.record.inputs[1].contains(" team "), "team preview: a team order is recorded")
	check(seat.rejections.is_empty(), "team preview: the order is accepted")


func _test_rejections_and_undo() -> void:
	var backend: TScriptedBattleBackend = _backend()
	var session: TBattleSession = TBattleSession.new(TBattleSetup.hot_seat(TBattleFixtures.TEAM_A, TBattleFixtures.TEAM_B), backend)
	var one: Seat = Seat.new(session.client("p1"), "one")
	var two: Seat = Seat.new(session.client("p2"), "two")
	one.autoplay = false
	two.autoplay = false
	var waiting: Array[String] = []
	session.waiting_changed.connect(func(side: String, value: bool) -> void: waiting.append("%s=%s" % [side, value]))
	session.start()
	check(await _wait(func() -> bool: return one.requests.size() == 1 and two.requests.size() == 1), "rejections: both get a request")
	check(session.is_waiting_for("p1") and session.is_waiting_for("p2"), "rejections: both seats are waited for")
	one.client.choose("move 9")
	check(await _wait(func() -> bool: return one.rejections.size() == 1), "rejections: an illegal move is rejected")
	check(one.rejections[0].begins_with("[Invalid choice]"), "rejections: with the backend's message (%s)" % one.rejections[0])
	check(session.is_waiting_for("p1"), "rejections: still waiting for p1 after a rejection")
	one.client.choose("move 1\n>p2 forfeit")
	check_eq(one.rejections[1], TBattleSession.REJECT_MALFORMED, "rejections: a line break is refused before the backend")
	session.choose("p1", "move 1", one.requests[0].rqid - 1)
	check(await _wait(func() -> bool: return one.rejections.size() == 3), "rejections: a stale rqid is rejected")
	check_eq(one.rejections[2], TBattleSession.REJECT_STALE, "rejections: as stale")
	two.client.choose("move 1")
	check(await _wait(func() -> bool: return not session.is_waiting_for("p2")), "undo: p2's choice is accepted")
	two.client.undo()
	check(await _wait(func() -> bool: return session.is_waiting_for("p2")), "undo: p2 is waited for again after undo")
	two.client.choose("move 2")
	one.client.choose("move 1")
	check(await _wait(func() -> bool: return one.requests.size() >= 2), "undo: the turn resolves")
	check(session.record.inputs.has(">p2 undo"), "undo: recorded")
	check(session.record.inputs.has(">p2 move 2") and session.record.inputs.has(">p1 move 1"), "undo: the final choices are recorded")
	check(not session.record.inputs.has(">p1 move 9"), "rejected choices are not recorded")
	check(one.events.size() > 0 and two.events.size() > 0, "events delivered to both seats")
	session.close()
	check_eq(one.ended, 1, "close: ends the battle for the seats")
	check(not session.has_thread(), "close: joins the worker")
	session.choose("p1", "move 1")
	check_eq(one.rejections[one.rejections.size() - 1], TBattleSession.REJECT_NOT_RUNNING, "choices after the end are refused")


func _test_forfeit() -> void:
	var session: TBattleSession = TBattleSession.new(TBattleSetup.vs_ai(TBattleFixtures.TEAM_A, TBattleFixtures.TEAM_B, TBattleBackend.SINGLES, "Ann", "Rival"), _backend())
	var seat: Seat = Seat.new(session.client("p1"), "ff")
	seat.autoplay = false
	session.start()
	check(await _wait(func() -> bool: return seat.requests.size() == 1), "forfeit: first request")
	seat.client.forfeit()
	check(await _wait(func() -> bool: return seat.ended > 0), "forfeit: ends")
	check_eq(seat.winner, "Rival", "forfeit: the other side wins")
	check_eq(session.end_reason, TBattleSession.REASON_FORFEIT, "forfeit: reason")
	check(seat.text().contains("|win|Rival"), "forfeit: a win line is sent (synthesized without backend support)")
	check(session.record.inputs.has(">forfeit p1"), "forfeit: recorded")
	var backend: ForfeitBackend = ForfeitBackend.new()
	var with_backend: TBattleSession = TBattleSession.new(TBattleSetup.vs_ai(TBattleFixtures.TEAM_A, TBattleFixtures.TEAM_B, TBattleBackend.SINGLES, "Ann", "Rival"), backend)
	var seat2: Seat = Seat.new(with_backend.client("p1"), "ff2")
	seat2.autoplay = false
	with_backend.start()
	check(await _wait(func() -> bool: return seat2.requests.size() == 1), "forfeit (backend): first request")
	seat2.client.forfeit()
	check(await _wait(func() -> bool: return seat2.ended > 0), "forfeit (backend): ends")
	check_eq(seat2.winner, "Rival", "forfeit (backend): the other side wins")
	check(backend.raw_log().has("|win|Rival"), "forfeit (backend): the backend's own forfeit is used")


func _test_cancel_mid_turn() -> void:
	var backend: TScriptedBattleBackend = _backend(600)
	var session: TBattleSession = TBattleSession.new(TBattleSetup.vs_ai(TBattleFixtures.TEAM_A, TBattleFixtures.TEAM_B), backend)
	var seat: Seat = Seat.new(session.client("p1"), "cancel")
	seat.autoplay = false
	session.start()
	check(await _wait(func() -> bool: return seat.requests.size() == 1), "cancel: first request")
	seat.client.choose("move 1")
	OS.delay_msec(100)
	var before: int = Time.get_ticks_usec()
	session.cancel()
	var took: int = Time.get_ticks_usec() - before
	check(took < 20000, "cancel: returns at once mid-turn (%d us)" % took)
	check_eq(seat.ended, 1, "cancel: seats get ended at once")
	check_eq(seat.winner, "", "cancel: no winner")
	check_eq(session.end_reason, TBattleSession.REASON_CANCELLED, "cancel: reason")
	var frames: Array[int] = [0]
	var longest: Array[int] = [0]
	var last: Array[int] = [Time.get_ticks_msec()]
	check(await _wait(func() -> bool:
		var now: int = Time.get_ticks_msec()
		longest[0] = maxi(longest[0], now - last[0])
		last[0] = now
		frames[0] += 1
		return not session.has_thread()), "cancel: the worker stops after its turn and is joined")
	check(longest[0] < 100, "cancel: frames keep flowing while the turn finishes (longest %d ms, %d frames)" % [longest[0], frames[0]])
	check_eq(seat.requests.size(), 1, "cancel: nothing is delivered after cancel")
	check_eq(seat.ended, 1, "cancel: ended only once")


func _test_dropped_mid_battle() -> void:
	var backend: TScriptedBattleBackend = _backend(150)
	var session: TBattleSession = TBattleSession.new(TBattleSetup.vs_ai(TBattleFixtures.TEAM_A, TBattleFixtures.TEAM_B), backend)
	var seat: Seat = Seat.new(session.client("p1"), "drop")
	session.start()
	check(await _wait(func() -> bool: return seat.requests.size() >= 2), "drop: the battle is under way")
	var watch: WeakRef = weakref(session)
	session = null
	seat.client = null
	seat = null
	check(watch.get_ref() == null, "drop: a session no one holds is freed mid-battle (its thread joined)")
	check_eq(backend.main_thread_calls, 0, "drop: the backend still never ran on the main thread")


func _test_no_leaks() -> void:
	await _one_battle()
	await process_frame
	var objects: int = int(Performance.get_monitor(Performance.OBJECT_COUNT))
	var resources: int = int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
	for i: int in 3:
		await _one_battle()
	await process_frame
	await process_frame
	check_eq(int(Performance.get_monitor(Performance.OBJECT_COUNT)), objects, "leaks: object count is back after 3 battles")
	check_eq(int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), resources, "leaks: resource count is back")
	check_eq(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), 0, "leaks: no orphan nodes")


func _one_battle() -> void:
	var session: TBattleSession = TBattleSession.new(TBattleSetup.vs_ai(TBattleFixtures.TEAM_A, TBattleFixtures.TEAM_B), _backend(0))
	var seat: Seat = Seat.new(session.client("p1"), "leak")
	session.start()
	await _wait(func() -> bool: return seat.ended > 0 and not session.has_thread())
