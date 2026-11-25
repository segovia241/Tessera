extends TTest
## The session, its AI and its clients with the real simulator (TShowdownEngine), on a worker
## thread: AI against AI in singles and doubles, a player seat answering its requests, an exact
## replay of the record, and the Dex caches released once no battle is open.

const FIXTURES: String = "res://tests/pokebw2/battle/fixtures/showdown/"


func run() -> void:
	time_limit = 240.0
	var singles: Dictionary = _teams("singles_001")
	var doubles: Dictionary = _teams("doubles_001")
	var record: TBattleRecord = await _ai_battle(TBattleBackend.SINGLES, singles, "singles")
	if record != null:
		var replayed: PackedStringArray = record.replay(TShowdownEngine.new())
		check_eq(_untimed(replayed), _untimed(record.raw_log), "singles: the record replays to the same log (timestamps aside)")
	await _ai_battle(TBattleBackend.DOUBLES, doubles, "doubles")
	await _player_battle(singles)
	for i: int in 10:
		await process_frame
	check_eq(TShowdownEngine.open_battles(), 0, "no battle is left open")
	check(PSDexMod.Dex == null, "the Dex caches are released once no battle is open")


func _untimed(lines: PackedStringArray) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for line: String in lines:
		if not line.begins_with("|t:|"):
			out.append(line)
	return out


func _teams(fixture: String) -> Dictionary:
	var out: Dictionary = {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(FIXTURES + fixture + ".json"))
	for line: Variant in (data as Dictionary).get("inputLog", []):
		var text: String = str(line)
		if text.begins_with(">player "):
			var player: Variant = JSON.parse_string(text.substr(11))
			out[text.substr(8, 2)] = str((player as Dictionary).get("team", ""))
	return out


func _wait(condition: Callable, seconds: float) -> bool:
	var waited: float = 0.0
	while not condition.call() and waited < seconds:
		await create_timer(0.05).timeout
		waited += 0.05
	return condition.call()


func _ai_battle(battle_format: String, teams: Dictionary, label: String) -> TBattleRecord:
	var setup: TBattleSetup = TBattleSetup.hot_seat(str(teams["p1"]), str(teams["p2"]), battle_format)
	setup.seats["p1"] = TBattleSetup.Seat.AI
	setup.seats["p2"] = TBattleSetup.Seat.AI
	setup.battle_seed = "sodium,00112233445566778899aabbccddeeff"
	var session: TBattleSession = TBattleSession.new(setup)
	var winners: Array[String] = []
	session.ended.connect(func(winner: String, _reason: String) -> void: winners.append(winner))
	var started: int = Time.get_ticks_msec()
	check_eq(session.start(), OK, "%s: starts with the real simulator" % label)
	var frames: int = 0
	var longest: int = 0
	var last: int = Time.get_ticks_msec()
	while winners.is_empty() and Time.get_ticks_msec() - started < 120000:
		await process_frame
		var now: int = Time.get_ticks_msec()
		longest = maxi(longest, now - last)
		last = now
		frames += 1
	check_eq(winners.size(), 1, "%s: AI against AI ends with a winner (%s)" % [label, ", ".join(winners)])
	check(winners.is_empty() or winners[0] == setup.name_of("p1") or winners[0] == setup.name_of("p2"), "%s: the winner is a player's name" % label)
	check(session.record.inputs.size() > 4, "%s: the record has the choices (%d)" % [label, session.record.inputs.size()])
	check(longest < 250, "%s: the main thread never stalls on the simulation (longest frame %d ms over %d frames)" % [label, longest, frames])
	print("[real] %s: %d inputs, %.1f s, longest frame %d ms" % [label, session.record.inputs.size(), (Time.get_ticks_msec() - started) / 1000.0, longest])
	await _wait(func() -> bool: return not session.has_thread(), 5.0)
	session.close()
	return session.record


func _player_battle(teams: Dictionary) -> void:
	var setup: TBattleSetup = TBattleSetup.vs_ai(str(teams["p1"]), str(teams["p2"]))
	var session: TBattleSession = TBattleSession.new(setup)
	var client: TBattleLocalClient = session.client("p1")
	var ai: TBattleRandomAI = TBattleRandomAI.new("player")
	var requests: Array[int] = [0]
	var rejected: PackedStringArray = PackedStringArray()
	var finished: Array[String] = []
	var answer: Callable = func(request: TBattleRequest) -> void:
		requests[0] += 1
		var choice: String = ai.choose(request)
		if not choice.is_empty():
			client.choose(choice)
	client.request_received.connect(answer)
	client.choice_rejected.connect(func(message: String) -> void: rejected.append(message))
	client.ended.connect(func(winner: String) -> void: finished.append(winner))
	check_eq(session.start(), OK, "player: starts")
	check(await _wait(func() -> bool: return not finished.is_empty(), 120.0), "player: the battle ends")
	check(requests[0] > 2, "player: the seat answered its requests (%d)" % requests[0])
	check(rejected.is_empty(), "player: every choice made from the request is accepted (%s)" % ", ".join(rejected))
	await _wait(func() -> bool: return not session.has_thread(), 5.0)
	client.request_received.disconnect(answer)
	session.close()
