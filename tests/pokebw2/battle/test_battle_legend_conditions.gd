extends TTest

const EVS: String = "||85,85,85,85,85,85||||"
const WALL: String = "Blissey||leftovers|naturalcure|softboiled" + EVS + "1|"
const THIEF: String = "Weavile||choicescarf|pressure|knockoff" + EVS + "100|"


class Result:
	extends RefCounted
	var lines: PackedStringArray = PackedStringArray()
	var mega_flags: Array[bool] = []
	var active_names: PackedStringArray = PackedStringArray()
	var rejected: PackedStringArray = PackedStringArray()
	var client: TBattleLocalClient = null
	var choices: PackedStringArray = PackedStringArray()
	var next: int = 0
	var done: bool = false

	func on_events(events: Array[TBattleEvent]) -> void:
		for event: TBattleEvent in events:
			lines.append(event.line)

	func on_rejected(message: String) -> void:
		rejected.append(message)

	func on_ended(_winner: String) -> void:
		done = true

	func on_request(request: TBattleRequest) -> void:
		if request.kind == TBattleRequest.Kind.WAIT:
			return
		if request.kind == TBattleRequest.Kind.TEAM_PREVIEW:
			client.choose("default")
			return
		if request.kind == TBattleRequest.Kind.MOVE and not request.active.is_empty():
			mega_flags.append(request.active[0].can_mega_evolve)
			active_names.append(request.team[0].name if not request.team.is_empty() else "")
		if next < choices.size():
			next += 1
			client.choose(choices[next - 1])
		else:
			client.forfeit()

	func index_of(part: String, from: int = 0) -> int:
		for i: int in range(from, lines.size()):
			if lines[i].contains(part):
				return i
		return -1

	func count_of(part: String) -> int:
		var total: int = 0
		for line: String in lines:
			if line.contains(part):
				total += 1
		return total


func run() -> void:
	await _test_rayquaza()
	await _test_primal()
	await _test_sharing()
	await _test_ditto()
	for i: int in 10:
		await process_frame
	check_eq(TShowdownEngine.open_battles(), 0, "no battle is left open")


func _mon(species: String, item: String, ability: String, moves: String) -> String:
	return "%s||%s|%s|%s%s100|" % [species, item, ability, moves, EVS]


func _rayquaza(item: String, moves: String = "dragondance,extremespeed,earthquake,dragonascent") -> String:
	return _mon("Rayquaza", item, "airlock", moves)


func _play(team: String, foe: String, choices: PackedStringArray, options: Dictionary = {}) -> Result:
	var result: Result = Result.new()
	var setup: TBattleSetup = TBattleSetup.vs_ai(team, foe, TBattleBackend.SINGLES, "Nate", "Rival")
	setup.options = options
	var session: TBattleSession = TBattleSession.new(setup)
	var client: TBattleLocalClient = session.client("p1")
	result.client = client
	result.choices = choices
	client.events_received.connect(result.on_events)
	client.choice_rejected.connect(result.on_rejected)
	client.ended.connect(result.on_ended)
	client.request_received.connect(result.on_request)
	session.start()
	var limit: int = Time.get_ticks_msec() + 60000
	while Time.get_ticks_msec() < limit and (not result.done or session.has_thread()):
		await process_frame
	check(result.done, "the battle ends")
	check(result.rejected.is_empty(), "no choice was rejected (%s)" % ", ".join(result.rejected))
	client.events_received.disconnect(result.on_events)
	client.choice_rejected.disconnect(result.on_rejected)
	client.ended.disconnect(result.on_ended)
	client.request_received.disconnect(result.on_request)
	result.client = null
	session.close()
	return result


func _test_rayquaza() -> void:
	var held: Result = await _play(_rayquaza("lifeorb"), WALL, PackedStringArray(["move 1"]))
	check(held.mega_flags[0], "rayquaza: can Mega Evolve with Dragon Ascent and any held item")
	check_eq(held.count_of("|-mega|"), 0, "rayquaza: it only Mega Evolves when the player asks for it")
	var bare: Result = await _play(_rayquaza(""), WALL, PackedStringArray(["move 1"]))
	check(bare.mega_flags[0], "rayquaza: can Mega Evolve holding nothing")
	var no_move: Result = await _play(_rayquaza("lifeorb", "dragondance,extremespeed,earthquake,outrage"), WALL, PackedStringArray(["move 1"]))
	check(not no_move.mega_flags[0], "rayquaza: cannot Mega Evolve without Dragon Ascent")
	var crystal: Result = await _play(_rayquaza("dragoniumz"), WALL, PackedStringArray(["move 1"]))
	check(not crystal.mega_flags[0], "rayquaza: cannot Mega Evolve holding a Z-Crystal")
	var banned: Result = await _play(_rayquaza("lifeorb"), WALL, PackedStringArray(["move 1"]), {"mega_rayquaza": false})
	check(not banned.mega_flags[0], "rayquaza: cannot Mega Evolve when the battle turns the option off")
	var mega: Result = await _play(_rayquaza("lifeorb"), WALL, PackedStringArray(["move 1 mega", "move 1"]))
	var change: int = mega.index_of("|detailschange|p1a: Rayquaza|Rayquaza-Mega")
	var event: int = mega.index_of("|-mega|p1a: Rayquaza|")
	var move: int = mega.index_of("|move|p1a: Rayquaza|Dragon Dance")
	check(change >= 0 and event == change + 1, "rayquaza: detailschange then -mega")
	check_eq(mega.lines[event] if event >= 0 else "", "|-mega|p1a: Rayquaza|Rayquaza|", "rayquaza: -mega comes with no item")
	check(mega.index_of("|turn|1") < event and event < move, "rayquaza: it Mega Evolves during the turn, before its move")
	check(mega.mega_flags[0] and not mega.mega_flags.slice(1).has(true), "rayquaza: once per battle")
	check_eq(mega.count_of("|-mega|"), 1, "rayquaza: one -mega line")


func _test_primal() -> void:
	var kyogre: String = _mon("Kyogre", "blueorb", "drizzle", "calmmind,icebeam,thunder,surf")
	var groudon: String = _mon("Groudon", "redorb", "drought", "swordsdance,stoneedge,rockpolish,earthquake")
	for entry: Array in [[kyogre, "Kyogre", "Blue Orb", "Primordial Sea"], [groudon, "Groudon", "Red Orb", "Desolate Land"]]:
		var name: String = entry[1]
		var lead: Result = await _play(String(entry[0]), WALL, PackedStringArray(["move 1"]))
		var change: int = lead.index_of("|detailschange|p1a: %s|%s-Primal" % [name, name])
		var event: int = lead.index_of("|-primal|p1a: %s" % name)
		check(change >= 0 and event == change + 1, "%s: detailschange then -primal" % name)
		check(lead.lines[event].ends_with("|" + String(entry[2])), "%s: -primal names the orb (%s)" % [name, lead.lines[event]])
		check(event < lead.index_of("|turn|1"), "%s: it reverts when it enters, before the first turn" % name)
		check(lead.index_of("|switch|p1a: %s" % name) < change, "%s: after it is sent out" % name)
		check(not lead.mega_flags[0], "%s: there is nothing to choose, no Mega option" % name)
		check(lead.index_of(String(entry[3])) > event, "%s: its primal ability starts after the reversion" % name)
	var no_orb: Result = await _play(_mon("Kyogre", "leftovers", "drizzle", "calmmind,surf"), WALL, PackedStringArray(["move 1"]))
	check_eq(no_orb.count_of("|-primal|"), 0, "kyogre: no reversion without its orb")
	var wrong_orb: Result = await _play(_mon("Kyogre", "redorb", "drizzle", "calmmind,surf"), WALL, PackedStringArray(["move 1"]))
	check_eq(wrong_orb.count_of("|-primal|"), 0, "kyogre: no reversion with Groudon's orb")
	var other: Result = await _play(_mon("Blastoise", "blueorb", "torrent", "irondefense,surf"), WALL, PackedStringArray(["move 1"]))
	check_eq(other.count_of("|-primal|"), 0, "another species holding the orb does not revert")
	var bench: Result = await _play(_rayquaza("lifeorb") + "]" + kyogre, WALL, PackedStringArray(["move 1", "switch 2", "move 1"]))
	var entered: int = bench.index_of("|switch|p1a: Kyogre")
	check(entered > bench.index_of("|turn|1") and bench.index_of("|-primal|p1a: Kyogre") > entered, "kyogre: on the bench it stays normal until it enters")
	check(bench.index_of("Kyogre-Primal") > entered, "kyogre: nothing shows the primal form before it enters")
	var back: Result = await _play(kyogre + "]" + _rayquaza("lifeorb"), WALL, PackedStringArray(["switch 2", "switch 2", "move 1"]))
	check_eq(back.count_of("|-primal|"), 1, "kyogre: it reverts once")
	check(back.index_of("|switch|p1a: Kyogre|Kyogre-Primal", back.index_of("|turn|2")) >= 0, "kyogre: it comes back in already as the primal form")
	var knocked: Result = await _play(kyogre, THIEF, PackedStringArray(["move 1", "move 1"]))
	check(knocked.index_of("|move|p2a: Weavile|Knock Off") >= 0, "kyogre: Knock Off was used on it")
	check_eq(knocked.count_of("|-enditem|p1a: Kyogre"), 0, "kyogre: the orb cannot be knocked off")


func _test_sharing() -> void:
	var kyogre: String = _mon("Kyogre", "blueorb", "drizzle", "calmmind,icebeam,thunder,surf")
	var groudon: String = _mon("Groudon", "redorb", "drought", "swordsdance,stoneedge,rockpolish,earthquake")
	var abomasnow: String = _mon("Abomasnow", "abomasite", "snowwarning", "protect,woodhammer")
	var both: Result = await _play(kyogre + "]" + _rayquaza("lifeorb") + "]" + groudon, WALL, PackedStringArray(["switch 2", "move 1 mega", "switch 3", "move 1"]))
	check_eq(both.count_of("|-primal|"), 2, "sharing: both Primal Reversions in one battle")
	check_eq(both.count_of("|-mega|"), 1, "sharing: and a Mega Evolution in the same battle")
	check(both.mega_flags.size() > 1 and both.mega_flags[1], "sharing: a Primal Reversion does not use up the Mega Evolution")
	var first: Result = await _play(_rayquaza("lifeorb") + "]" + abomasnow, WALL, PackedStringArray(["move 1 mega", "switch 2", "move 1"]))
	check_eq(first.active_names[first.active_names.size() - 1], "Abomasnow", "sharing: Abomasnow is out")
	check(not first.mega_flags[first.mega_flags.size() - 1], "sharing: Rayquaza's Mega Evolution is the team's one Mega Evolution")
	var second: Result = await _play(abomasnow + "]" + _rayquaza("lifeorb"), WALL, PackedStringArray(["move 1 mega", "switch 2", "move 1"]))
	check_eq(second.active_names[second.active_names.size() - 1], "Rayquaza", "sharing: Rayquaza is out")
	check(not second.mega_flags[second.mega_flags.size() - 1], "sharing: Rayquaza cannot Mega Evolve after another Mega Evolution")


func _test_ditto() -> void:
	var groudon: String = _mon("Groudon", "redorb", "drought", "swordsdance")
	var moved: Result = await _play(_mon("Ditto", "redorb", "limber", "transform"), groudon, PackedStringArray(["move 1", "move 1"]))
	var used: int = moved.index_of("|move|p1a: Ditto|Transform|p2a: Groudon")
	check(used > moved.index_of("|-primal|p2a: Groudon"), "ditto move: Groudon is already primal when Transform is used")
	check_eq(moved.lines[used + 1] if used >= 0 else "", "|-transform|p1a: Ditto|p2a: Groudon", "ditto move: -transform right after the move")
	check_eq(moved.count_of("|-primal|p1a"), 0, "ditto move: the copy does not revert, even holding the Red Orb")
	check_eq(moved.count_of("|detailschange|p1a"), 0, "ditto move: no form change of its own")
	check(moved.index_of("|move|p1a: Ditto|Swords Dance") > used, "ditto move: it uses the copied moves")
	check(not moved.mega_flags.has(true), "ditto move: no Mega option")
	var lead: Result = await _play(_mon("Ditto", "redorb", "imposter", "transform"), groudon, PackedStringArray(["move 1"]))
	var copied: int = lead.index_of("|-transform|p1a: Ditto|p2a: Groudon|[from] ability: Imposter")
	check(copied >= 0 and copied < lead.index_of("|turn|1"), "ditto imposter: it transforms by itself when it enters, before the first turn")
	check(copied < lead.index_of("|-primal|p2a: Groudon"), "ditto imposter: as a lead it copies Groudon before Groudon reverts")
	check_eq(lead.count_of("|-primal|p1a"), 0, "ditto imposter: the copy does not revert, even holding the Red Orb")
	check(lead.index_of("|move|p1a: Ditto|Swords Dance") > copied, "ditto imposter: it uses the copied moves from the first turn")
	var later: Result = await _play(WALL + "]" + _mon("Ditto", "redorb", "imposter", "transform"), groudon, PackedStringArray(["switch 2", "move 1"]))
	var entered: int = later.index_of("|switch|p1a: Ditto")
	check(entered > later.index_of("|-primal|p2a: Groudon"), "ditto imposter later: Groudon is already primal when Ditto enters")
	check(later.index_of("|-transform|p1a: Ditto|p2a: Groudon|[from] ability: Imposter") == entered + 1, "ditto imposter later: it transforms as it enters")
	check_eq(later.count_of("|-primal|p1a"), 0, "ditto imposter later: the copy does not revert")
	var dragon: Result = await _play(_mon("Ditto", "lifeorb", "imposter", "transform"), _rayquaza("lifeorb", "dragondance,dragonascent"), PackedStringArray(["move 1"]))
	check(dragon.index_of("|-transform|p1a: Ditto|p2a: Rayquaza") >= 0, "ditto imposter: it copies Rayquaza and Dragon Ascent")
	check(not dragon.mega_flags.has(true), "ditto imposter: a copy of Rayquaza cannot Mega Evolve")
