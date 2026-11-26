extends TTest
## A party starts a battle on the real simulator from its packed team, and what the battle
## changes comes back: the simulator's maximum HP is the party's, and HP, status and PP after a
## turn are written to the party.

var requests: Array[TBattleRequest] = []
var winners: Array[String] = []


func run() -> void:
	time_limit = 200.0
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 11
	var party: TParty = TParty.new()
	for species: String in ["Pikachu", "Charizard", "Lucario"]:
		var pokemon: TPokemon = TPokemon.create(species, 40, rng)
		pokemon.evs["hp"] = 100
		pokemon.hp = pokemon.max_hp()
		party.add(pokemon)
	party.at(0).nickname = "Sparky"
	var egg: TPokemon = TPokemon.create("Eevee", 1, rng)
	egg.egg = true
	party.add(egg)
	var foe: TPokemon = TPokemon.create("Eevee", 20, rng)
	var indices: PackedInt32Array = party.battle_indices()
	var setup: TBattleSetup = TBattleSetup.vs_ai(party.to_packed(), foe.to_packed(), TBattleBackend.SINGLES, "Nate", "Foe")
	setup.battle_seed = "sodium,00112233445566778899aabbccddeeff"
	check(setup.is_valid(), "battle: the setup made from the party is valid")
	var session: TBattleSession = TBattleSession.new(setup)
	session.side_request.connect(_on_request)
	session.ended.connect(func(winner: String, _reason: String) -> void: winners.append(winner))
	check_eq(session.start(), OK, "battle: starts with the party's packed team")
	check(await _wait(func() -> bool: return not requests.is_empty(), 60.0), "battle: the player gets a request")
	if requests.is_empty():
		session.close()
		return
	var first: TBattleRequest = requests[requests.size() - 1]
	check_eq(first.team.size(), 3, "battle: the three that can fight are in the battle, the egg is not")
	for member: TBattleRequest.TeamMember in first.team:
		var index: int = -1
		for i: int in indices:
			if party.at(i).display_name() == member.name:
				index = i
		check(index >= 0, "battle: %s is a party member" % member.name)
		if index >= 0:
			check_eq(member.max_hp, party.at(index).max_hp(), "battle: %s has the party's maximum HP in the simulator" % member.name)
			check_eq(member.level, 40, "battle: %s keeps its level" % member.name)
	check_eq(party.apply_battle_request(first, indices), 3, "battle: every member is matched to the request")
	var rejected: PackedStringArray = PackedStringArray()
	session.side_rejected.connect(func(_side: String, message: String) -> void: rejected.append(message))
	var pp_before: int = party.at(0).move_pp[0]
	var played: bool = false
	for step: int in 3:
		var current: TBattleRequest = requests[requests.size() - 1]
		var seen: int = requests.size()
		session.choose("p1", "default")
		await _wait(func() -> bool: return requests.size() > seen or not winners.is_empty() or not rejected.is_empty(), 60.0)
		if current.kind == TBattleRequest.Kind.MOVE:
			played = requests.size() > seen or not winners.is_empty()
			break
	check(played, "battle: a turn is played (rejected: %s)" % ", ".join(rejected))
	var last: TBattleRequest = requests[requests.size() - 1]
	check_eq(party.apply_battle_request(last, indices), 3, "battle: the next request is matched too")
	for member: TBattleRequest.TeamMember in last.team:
		for i: int in indices:
			if party.at(i).display_name() == member.name:
				check_eq(party.at(i).hp, 0 if member.fainted else member.hp, "battle: %s has the battle's HP" % member.name)
	if winners.is_empty() and last.kind == TBattleRequest.Kind.MOVE:
		check_eq(party.at(0).move_pp[0], pp_before - 1, "battle: the PP spent is written back")
	session.forfeit("p1")
	await _wait(func() -> bool: return not winners.is_empty(), 30.0)
	check_eq(winners.size(), 1, "battle: the battle ends")
	await _wait(func() -> bool: return not session.has_thread(), 5.0)
	session.close()
	for i: int in 10:
		await process_frame
	check_eq(TShowdownEngine.open_battles(), 0, "battle: no battle is left open")


func _on_request(side: String, request: TBattleRequest) -> void:
	if side == "p1" and not request.is_wait():
		requests.append(request)


func _wait(condition: Callable, seconds: float) -> bool:
	var waited: float = 0.0
	while not condition.call() and waited < seconds:
		await create_timer(0.05).timeout
		waited += 0.05
	return condition.call()
