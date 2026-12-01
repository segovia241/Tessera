extends TTest
## A project's own species data (`TSpeciesOverrides`, `data/species/<id>.json`): a changed species
## (types, stats, abilities, learnset, B2W2's catch rate, experience and EVs, growth) and a new one
## of its own, as the Dex, the Pokémon made from them and the battle simulator see them.

const DIR: String = "res://data/species"


func run() -> void:
	TGameBoot.ensure()
	var dir: String = ProjectSettings.globalize_path(DIR)
	var made_dir: bool = not DirAccess.dir_exists_absolute(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	_write(dir.path_join("pikachu.json"), {"types": ["Water"], "base_stats": {"hp": 200}, "abilities": {"0": "torrent"},
		"catch_rate": 3, "base_exp": 999, "ev_yield": {"spe": 3}, "growth": "fast", "evos": ["Raichu", "Zzmon"],
		"learnset": {"levelup": [[1, "watergun"], [5, "surf"]], "tm": ["icebeam"]}})
	_write(dir.path_join("zzmon.json"), {"new": true, "name": "Zzmon", "num": 9001, "types": ["Fire", "Flying"],
		"base_stats": {"hp": 80, "atk": 90, "def": 70, "spa": 100, "spd": 70, "spe": 95}, "abilities": {"0": "blaze"},
		"gender_ratio": {"M": 0.875, "F": 0.125}, "height_m": 1.5, "weight_kg": 40.0, "growth": "slow", "catch_rate": 45, "prevo": "Pikachu", "evo_level": 20,
		"learnset": {"levelup": [[1, "ember"], [1, "tackle"], [20, "flamethrower"]]}})
	BattleDex.forget()
	var pikachu: BattleSpecies = BattleDex.get_species("pikachu")
	check(pikachu != null and pikachu.get_type_names() == ["Water"] and pikachu.base_stats["hp"] == 200 and pikachu.base_stats["spe"] == 90,
		"a changed species: its types and the stats it changes, the rest kept")
	check(pikachu != null and pikachu.abilities.size() == 1 and pikachu.abilities["0"].get_id() == &"torrent", "its abilities replaced")
	check(TBw2SpeciesData.catch_rate("Pikachu") == 3 and TBw2SpeciesData.base_exp("Pikachu") == 999 and TBw2SpeciesData.ev_yield("Pikachu")["spe"] == 3,
		"B2W2's catch rate, base experience and EVs from the project")
	check_eq(TPokemonGrowth.curve_of("Pikachu"), "fast", "its growth curve from the project")
	var made: TPokemon = TPokemon.create("Pikachu", 10)
	check(made != null and made.moves == PackedStringArray(["watergun", "surf"]), "a Pokémon of it learns the project's level-up moves (%s)" % [made.moves if made != null else ""])
	check(pikachu.can_learn("icebeam") and not pikachu.get_learnset().has(&"thunderbolt"), "the learnset replaced whole: its TMs, none of the old ones")
	check(BattleDex.get_species("raichu").get_type_names() == ["Electric"], "species the project does not change stay")
	var zzmon: BattleSpecies = BattleDex.get_species("zzmon")
	check(zzmon != null and zzmon.name == "Zzmon" and zzmon.num == 9001 and zzmon.get_type_names() == ["Fire", "Flying"], "a new species built from its file")
	check(BattleDex.get_all_ids("species").has("zzmon"), "and listed with the others")
	var mon: TPokemon = TPokemon.create("Zzmon", 25)
	check(mon != null and mon.moves == PackedStringArray(["ember", "tackle", "flamethrower"]) and mon.growth_curve() == "slow" and mon.max_hp() > 0,
		"a Pokémon of it: its moves, curve and stats")
	var grown: TPokemon = TPokemon.create("Pikachu", 20)
	check_eq(TBw2Evolution.by_level(grown), "Zzmon", "an evolution the project adds: Pikachu at level 20 into the new species")
	var engine: TShowdownEngine = TShowdownEngine.new()
	var lines: PackedStringArray = PackedStringArray()
	var winner: Array[String] = [""]
	var answer: Callable = func(side: String, battle_request: TBattleRequest) -> void:
		var choice: String = TShowdownRandomAI.new("1,2,3,4").choose(battle_request)
		if not choice.is_empty():
			engine.choose(side, choice)
	engine.request.connect(answer)
	engine.update.connect(func(events: Array[TBattleEvent]) -> void:
		for event: TBattleEvent in events:
			lines.append(event.line))
	engine.ended.connect(func(side: String) -> void: winner[0] = side)
	engine.start(TShowdownEngine.SINGLES, {"p1": "Zzmon\nLevel: 50\n- Flamethrower", "p2": "Pikachu\nLevel: 50\n- Water Gun"}, "1,1,1,1")
	engine.close()
	var joined: String = "\n".join(lines)
	check(joined.contains("Zzmon") and not winner[0].is_empty(), "the simulator battles with the new species to the end")
	check(joined.contains("Pikachu, L50") and _max_hp_seen(lines, "p2a: Pikachu") > 250, "and with the changed one's stats (its HP %d)" % _max_hp_seen(lines, "p2a: Pikachu"))
	DirAccess.remove_absolute(dir.path_join("pikachu.json"))
	DirAccess.remove_absolute(dir.path_join("zzmon.json"))
	if made_dir:
		DirAccess.remove_absolute(dir)
		var parent: String = dir.get_base_dir()
		if DirAccess.get_files_at(parent).is_empty() and DirAccess.get_directories_at(parent).is_empty():
			DirAccess.remove_absolute(parent)
	BattleDex.forget()


func _write(file: String, value: Dictionary) -> void:
	var out: FileAccess = FileAccess.open(file, FileAccess.WRITE)
	out.store_string(JSON.stringify(value))
	out.close()


## The largest maximum HP shown for `who` in the battle's lines ("…|p2a: Pikachu|210/210").
func _max_hp_seen(lines: PackedStringArray, who: String) -> int:
	var best: int = 0
	for line: String in lines:
		if not line.contains(who):
			continue
		for part: String in line.split("|"):
			var hp: PackedStringArray = part.get_slice(" ", 0).split("/")
			if hp.size() == 2 and hp[1].is_valid_int():
				best = maxi(best, hp[1].to_int())
	return best
