extends TTest
## Every species and lasting form of the battle Dex in a battle of its own: at level 50 with the moves
## it learns by then (`TPokemon.create`), against a level 50 Pikachu, played to the end by the random
## AI; none may stop the simulator or leave the battle without a winner. By default one in `SAMPLE`
## (a quick run); all of them with `TESSERA_SWEEP_FULL=1`.

const SAMPLE: int = 15
const FULL_ENV: String = "TESSERA_SWEEP_FULL"
const FOE: String = "Pikachu\nLevel: 50\n- Thunderbolt\n- Quick Attack"
## A form with any of these exists only in battle, or comes from its species with an item.
const NOT_ON_ITS_OWN: PackedStringArray = ["battleOnly", "placeholderFor", "isCosmeticForme", "requiredItem", "requiredItems", "requiredMove"]


func run() -> void:
	TGameBoot.ensure()
	var full: bool = OS.get_environment(FULL_ENV) == "1"
	var ids: Array = []
	for id: String in BattleDex.get_all_ids("species"):
		var species: BattleSpecies = BattleDex.get_species(id)
		if species == null or species.num <= 0:
			continue
		var raw: Dictionary = BattleDexSchema.to_showdown("species", species)
		var alone: bool = true
		for key: String in NOT_ON_ITS_OWN:
			alone = alone and not raw.has(key)
		if alone:
			ids.append(species.name)
	var played: int = 0
	var failed: PackedStringArray = PackedStringArray()
	var started: int = Time.get_ticks_msec()
	for i: int in ids.size():
		if not full and i % SAMPLE != 0:
			continue
		var shown: String = str(ids[i])
		var mon: TPokemon = TPokemon.create(shown, 50)
		if mon == null or mon.moves.is_empty():
			failed.append("%s (not made)" % shown)
			continue
		var result: String = _battle("%s\nLevel: 50\nAbility: %s\n- %s" % [shown, mon.ability, "\n- ".join(mon.moves)])
		played += 1
		if not result.is_empty():
			failed.append("%s (%s)" % [shown, result])
	print("[sweep] %d of %d species played in %d s" % [played, ids.size(), (Time.get_ticks_msec() - started) / 1000])
	check(played > (ids.size() / SAMPLE if not full else ids.size() - 5), "the species played (%d of %d)" % [played, ids.size()])
	check(failed.is_empty(), "every battle ends with a winner and no error (%s)" % [failed.slice(0, 10)])


func _battle(team: String) -> String:
	var engine: TShowdownEngine = TShowdownEngine.new()
	var winner: Array[String] = [""]
	var errors: PackedStringArray = PackedStringArray()
	engine.request.connect(func(side: String, request: TBattleRequest) -> void:
		var choice: String = TShowdownRandomAI.new("1,2,3,4").choose(request)
		if not choice.is_empty():
			engine.choose(side, choice))
	engine.ended.connect(func(side: String) -> void: winner[0] = side)
	engine.update.connect(func(events: Array[TBattleEvent]) -> void:
		for event: TBattleEvent in events:
			if event.line.begins_with("|error|"):
				errors.append(event.line))
	engine.choice_rejected.connect(func(side: String, message: String) -> void: errors.append("%s %s" % [side, message]))
	engine.start(TShowdownEngine.SINGLES, {"p1": team, "p2": FOE}, "")
	engine.close()
	if not errors.is_empty():
		return errors[0]
	return "" if not winner[0].is_empty() else "no winner"
