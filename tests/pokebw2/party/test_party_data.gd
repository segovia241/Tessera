extends TTest


func run() -> void:
	_test_stats()
	_test_growth()
	_test_create()
	_test_moves()
	_test_packed()
	_test_party()
	_test_battle_request()
	_test_section()
	_test_save_file()
	_test_texts()


func _pikachu() -> TPokemon:
	var pokemon: TPokemon = TPokemon.new()
	pokemon.species = "Pikachu"
	pokemon.nickname = "Sparky"
	pokemon.level = 50
	pokemon.experience = pokemon.experience_at(50) + 100
	pokemon.nature = "Timid"
	pokemon.ability = "static"
	pokemon.item = "lightball"
	pokemon.moves = PackedStringArray(["thunderbolt", "quickattack"])
	pokemon.pp_ups = PackedInt32Array([1, 0])
	pokemon.evs = {"hp": 4, "atk": 0, "def": 0, "spa": 252, "spd": 0, "spe": 252}
	pokemon.ivs = {"hp": 31, "atk": 0, "def": 31, "spa": 31, "spd": 31, "spe": 31}
	pokemon.gender = "F"
	pokemon.shiny = true
	pokemon.friendship = 200
	pokemon.restore_pp()
	pokemon.hp = pokemon.max_hp()
	return pokemon


func _garchomp() -> TPokemon:
	var pokemon: TPokemon = TPokemon.new()
	pokemon.species = "Garchomp"
	pokemon.level = 78
	pokemon.nature = "Adamant"
	pokemon.ability = "roughskin"
	pokemon.gender = "M"
	pokemon.ivs = {"hp": 24, "atk": 12, "def": 30, "spa": 16, "spd": 23, "spe": 5}
	pokemon.evs = {"hp": 74, "atk": 190, "def": 91, "spa": 48, "spd": 84, "spe": 23}
	pokemon.moves = PackedStringArray(["earthquake", "dragonclaw", "swordsdance", "stoneedge"])
	pokemon.restore_pp()
	pokemon.hp = pokemon.max_hp()
	return pokemon


func _test_stats() -> void:
	var garchomp: TPokemon = _garchomp()
	var expected: Dictionary[String, int] = {"hp": 289, "atk": 278, "def": 193, "spa": 135, "spd": 171, "spe": 171}
	check_eq(garchomp.stats(), expected, "stats: Garchomp Lv78 Adamant with the reference IVs and EVs")
	check_eq(garchomp.max_hp(), 289, "stats: max HP is the HP stat")
	var plain: TPokemon = TPokemon.new()
	plain.species = "Pikachu"
	plain.level = 100
	var pikachu: Dictionary[String, int] = {"hp": 211, "atk": 146, "def": 116, "spa": 136, "spd": 136, "spe": 216}
	check_eq(plain.stats(), pikachu, "stats: Pikachu Lv100, 31 IVs, no EVs, neutral nature")
	plain.nature = "Timid"
	check_eq(plain.stat("spe"), 237, "stats: a nature raises its stat by 10%")
	check_eq(plain.stat("atk"), 131, "stats: and lowers the other by 10%")
	var shedinja: TPokemon = TPokemon.new()
	shedinja.species = "Shedinja"
	shedinja.level = 100
	check_eq(shedinja.max_hp(), 1, "stats: Shedinja always has 1 HP")
	check_eq(TPokemon.compute_stat("hp", 108, 24, 74, 78), 289, "stats: the HP formula")
	check_eq(TPokemon.compute_stat("atk", 130, 12, 190, 78, BattleDex.get_nature("Adamant")), 278, "stats: the stat formula with a nature")
	check_eq(garchomp.types(), PackedStringArray(["Dragon", "Ground"]), "dex: types")
	check_eq(garchomp.dex_number(), 445, "dex: number")
	check_eq(garchomp.ability_name(), "Rough Skin", "dex: ability name")
	var rotom: TPokemon = TPokemon.new()
	rotom.species = "Rotom-Wash"
	check_eq(rotom.base_species(), "Rotom", "dex: base species of a form")
	check_eq(rotom.form(), "Wash", "dex: form name")
	check_eq(rotom.types(), PackedStringArray(["Electric", "Water"]), "dex: a form has its own types")


func _test_growth() -> void:
	check_eq(TPokemonGrowth.curve_of("Pikachu"), "medium", "growth: Pikachu is medium fast")
	check_eq(TPokemonGrowth.curve_of("Garchomp"), "slow", "growth: Garchomp is slow")
	check_eq(TPokemonGrowth.curve_of("Charizard"), "parabolic", "growth: Charizard is medium slow")
	check_eq(TPokemonGrowth.curve_of("Charizard-Mega-X"), "parabolic", "growth: a form uses its base species")
	check_eq(TPokemonGrowth.experience_for("medium", 100), 1000000, "growth: medium fast at 100")
	check_eq(TPokemonGrowth.experience_for("slow", 100), 1250000, "growth: slow at 100")
	check_eq(TPokemonGrowth.experience_for("fast", 100), 800000, "growth: fast at 100")
	check_eq(TPokemonGrowth.experience_for("parabolic", 100), 1059860, "growth: medium slow at 100")
	check_eq(TPokemonGrowth.experience_for("erratic", 100), 600000, "growth: erratic at 100")
	check_eq(TPokemonGrowth.experience_for("fluctuating", 100), 1640000, "growth: fluctuating at 100")
	check_eq(TPokemonGrowth.experience_for("parabolic", 16), 2535, "growth: medium slow at 16")
	check_eq(TPokemonGrowth.level_for("medium", 124999), 49, "growth: level from experience")
	var pokemon: TPokemon = TPokemon.create("Pikachu", 10, _rng())
	var top: int = pokemon.max_hp()
	pokemon.hp = top - 5
	var gained: int = pokemon.add_experience(pokemon.experience_at(12) - pokemon.experience)
	check_eq(gained, 2, "growth: experience raises the level")
	check_eq(pokemon.level, 12, "growth: the new level")
	check_eq(pokemon.max_hp() - pokemon.hp, 5, "growth: the damage taken stays the same")
	check(is_equal_approx(pokemon.experience_progress(), 0.0), "growth: progress starts at 0 on a new level")
	check_eq(pokemon.experience_to_next(), pokemon.experience_at(13) - pokemon.experience_at(12), "growth: experience to the next level")


func _rng() -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	return rng


func _test_create() -> void:
	var pokemon: TPokemon = TPokemon.create("charizard", 36, _rng())
	check(pokemon != null and pokemon.species == "Charizard", "create: the species name comes from the dex")
	check_eq(pokemon.level, 36, "create: level")
	check_eq(pokemon.experience, TPokemonGrowth.experience_for("parabolic", 36), "create: the experience of its level")
	check_eq(pokemon.moves.size(), 4, "create: four level-up moves")
	check(pokemon.ability == "blaze", "create: a regular ability (%s)" % pokemon.ability)
	check(pokemon.gender == "M" or pokemon.gender == "F", "create: a gender")
	check_eq(pokemon.hp, pokemon.max_hp(), "create: full HP")
	check_eq(pokemon.move_pp[0], pokemon.move_max_pp(0), "create: full PP")
	check(TPokemon.create("notapokemon", 5) == null, "create: an unknown species gives null")
	var again: TPokemon = TPokemon.create("charizard", 36, _rng())
	check_eq(again.to_dict(), pokemon.to_dict(), "create: the same seed gives the same Pokémon")
	check_eq(TPokemon.create("Magnemite", 5, _rng()).gender, "N", "create: genderless species")


func _test_moves() -> void:
	var pokemon: TPokemon = _pikachu()
	check_eq(pokemon.move_max_pp(0), 18, "moves: a PP Up adds a fifth (15 -> 18)")
	check_eq(pokemon.move_max_pp(1), 30, "moves: base PP")
	check_eq(pokemon.move_name(0), "Thunderbolt", "moves: name from the dex")
	check(pokemon.learn_move("Iron Tail"), "moves: learns while there is room")
	check(pokemon.learn_move("surf"), "moves: the fourth")
	check(not pokemon.learn_move("thunder"), "moves: a fifth needs a slot to replace")
	check(pokemon.learn_move("thunder", 1), "moves: replaces a slot")
	check_eq(pokemon.moves, PackedStringArray(["thunderbolt", "thunder", "irontail", "surf"]), "moves: the list")
	check_eq(pokemon.move_pp[1], 10, "moves: the new move has its full PP")
	pokemon.move_pp[0] = 3
	check(pokemon.swap_moves(0, 3), "moves: swap")
	check_eq(pokemon.moves[3], "thunderbolt", "moves: the move changed place")
	check_eq(pokemon.move_pp[3], 3, "moves: with its PP")
	check_eq(pokemon.pp_ups[3], 1, "moves: and its PP Ups")
	check(pokemon.knows_move("Thunder") and not pokemon.knows_move("Quick Attack"), "moves: knows_move")
	pokemon.hp = 0
	pokemon.status = "par"
	pokemon.heal()
	check(pokemon.hp == pokemon.max_hp() and pokemon.status.is_empty() and pokemon.move_pp[3] == 18, "moves: heal restores HP, status and PP")
	pokemon.set_marking(3, true)
	pokemon.set_marking(0, true)
	check_eq(pokemon.markings, 9, "markings: bits")
	pokemon.set_marking(0, false)
	check(pokemon.has_marking(3) and not pokemon.has_marking(0), "markings: read back")
	pokemon.pokerus = 0x32
	check(pokemon.has_pokerus() and pokemon.pokerus_strain() == 3 and pokemon.status_key() == "pkrs", "pokerus: active")
	pokemon.pokerus = 0x30
	check(pokemon.is_pokerus_cured() and pokemon.status_key().is_empty(), "pokerus: cured")
	pokemon.status = "tox"
	check_eq(pokemon.status_key(), "tox", "status key: the status")
	pokemon.hp = 0
	check_eq(pokemon.status_key(), "fnt", "status key: fainted first")


func _test_packed() -> void:
	var pikachu: TPokemon = _pikachu()
	var packed: String = pikachu.to_packed()
	check_eq(packed, "Sparky|Pikachu|LightBall|Static|Thunderbolt,QuickAttack|Timid|4,,,252,,252|F|,0,,,,|S|50|200,,PokeBall,,0,", "packed: the Showdown entry")
	var back: TPokemon = TPokemon.from_packed(packed)
	check(back != null, "packed: reads its own entry")
	check_eq(back.to_packed(), packed, "packed: round trip")
	check_eq(back.nickname, "Sparky", "packed: nickname")
	check_eq(back.species, "Pikachu", "packed: species")
	check_eq(back.item, "lightball", "packed: item id")
	check_eq(back.ability, "static", "packed: ability id")
	check_eq(back.moves, PackedStringArray(["thunderbolt", "quickattack"]), "packed: move ids")
	check_eq(back.evs, pikachu.evs, "packed: EVs")
	check_eq(back.ivs, pikachu.ivs, "packed: IVs")
	check(back.shiny and back.gender == "F" and back.level == 50 and back.friendship == 200, "packed: shiny, gender, level, friendship")
	check_eq(back.stats(), pikachu.stats(), "packed: the same stats")
	check_eq(back.hp, back.max_hp(), "packed: full HP, the format carries none")
	var garchomp: TPokemon = _garchomp()
	garchomp.ball = "ultraball"
	garchomp.tera_type = "Steel"
	garchomp.dynamax_level = 10
	garchomp.friendship = 255
	var entry: String = garchomp.to_packed()
	check_eq(entry, "Garchomp|||RoughSkin|Earthquake,DragonClaw,SwordsDance,StoneEdge|Adamant|74,190,91,48,84,23|M|24,12,30,16,23,5||78|,,UltraBall,,,Steel", "packed: no nickname, no item, every EV and IV")
	var read: TPokemon = TPokemon.from_packed(entry)
	check(read.nickname.is_empty() and read.ball == "ultraball" and read.tera_type == "Steel" and read.dynamax_level == 10 and read.friendship == 255, "packed: ball, Tera type, Dynamax level and friendship defaults")
	var foreign: TPokemon = TPokemon.from_packed("Charizard||charizarditex|H|flareblitz,dragondance|Jolly|,252,,,4,252|M||||")
	check(foreign != null and foreign.level == 100 and foreign.ability == "solarpower", "packed: a Showdown entry with defaults (level 100, hidden ability slot)")
	check_eq(foreign.item, "charizarditex", "packed: item from an id")
	check_eq(foreign.ivs["spa"], 31, "packed: empty IVs are 31")
	check(TPokemon.from_packed("garbage") == null, "packed: an invalid entry gives null")
	var party: TParty = TParty.from_list([pikachu, garchomp] as Array[TPokemon])
	var team: String = party.to_packed()
	check_eq(team, packed + "]" + entry, "packed: the team joins the entries")
	check_eq(TBattleSetup.team_members(team).size(), 2, "packed: the battle setup sees two members")
	var team_back: TParty = TParty.from_packed(team)
	check_eq(team_back.size(), 2, "packed: the team reads back")
	check_eq(team_back.to_packed(), team, "packed: team round trip")
	var egg: TPokemon = TPokemon.create("Eevee", 1, _rng())
	egg.egg = true
	party.add(egg)
	garchomp.hp = 0
	check_eq(party.battle_indices(), PackedInt32Array([0, 1]), "packed: eggs do not go to battle")
	check_eq(party.battle_indices(true), PackedInt32Array([0]), "packed: only the able when asked")
	check_eq(party.to_packed(true), packed, "packed: the able team")


func _test_party() -> void:
	var party: TParty = TParty.new()
	var changes: Array[int] = []
	party.changed.connect(func() -> void: changes.append(party.size()))
	var names: PackedStringArray = ["Pikachu", "Charizard", "Eevee", "Lucario", "Ditto", "Kyogre", "Groudon"]
	var made: Array[TPokemon] = []
	for species: String in names:
		made.append(TPokemon.create(species, 20, _rng()))
	for i: int in 6:
		check(party.add(made[i]), "party: adds member %d" % i)
	check(party.is_full() and not party.add(made[6]), "party: holds six")
	check(not party.add(null), "party: null is refused")
	check_eq(changes.size(), 6, "party: changed is emitted on each add")
	check(party.at(1) == made[1] and party.at(9) == null and party.at(-1) == null, "party: at")
	check(party.swap(0, 5) and party.at(0) == made[5] and party.at(5) == made[0], "party: swap")
	check(not party.swap(2, 2) and not party.swap(0, 8), "party: swap refuses the same or a missing slot")
	check(party.move(5, 0) and party.at(0) == made[0] and party.at(1) == made[5], "party: move shifts the ones between")
	check(party.remove(1) == made[5] and party.size() == 5 and party.at(1) == made[1], "party: remove")
	check(party.remove(7) == null, "party: remove of a missing slot")
	check(party.add(made[6]) and not party.add(made[6]), "party: the same Pokémon is not added twice")
	check_eq(party.index_of(made[6]), 5, "party: index_of")
	made[0].hp = 0
	made[1].egg = true
	check_eq(party.first_able(), 2, "party: first able skips the fainted and the eggs")
	check_eq(party.able_count(), 4, "party: able count")
	party.heal_all()
	check_eq(party.first_able(), 0, "party: healed")
	for i: int in party.size():
		party.at(i).hp = 0
	check_eq(party.first_able(), -1, "party: none able")
	party.clear()
	check(party.is_empty(), "party: clear")


func _test_battle_request() -> void:
	var pikachu: TPokemon = _pikachu()
	var garchomp: TPokemon = _garchomp()
	var twin: TPokemon = _garchomp()
	var party: TParty = TParty.from_list([pikachu, garchomp, twin] as Array[TPokemon])
	var data: Dictionary = {
		"active": [{"moves": [{"move": "Earthquake", "id": "earthquake", "pp": 13, "maxpp": 16}, {"move": "Dragon Claw", "id": "dragonclaw", "pp": 24, "maxpp": 24}]}],
		"side": {"id": "p1", "pokemon": [
			{"ident": "p1: Garchomp", "details": "Garchomp, L78, M", "condition": "120/289 par", "active": true, "moves": ["earthquake", "dragonclaw", "swordsdance", "stoneedge"]},
			{"ident": "p1: Sparky", "details": "Pikachu, L50, F, shiny", "condition": "0 fnt", "active": false, "moves": ["thunderbolt", "quickattack"]},
			{"ident": "p1: Garchomp", "details": "Garchomp, L78, M", "condition": "289/289", "active": false, "moves": ["earthquake", "dragonclaw", "swordsdance", "stoneedge"]},
		]},
	}
	var request: TBattleRequest = TBattleRequest.from_dict("p1", data)
	check_eq(party.apply_battle_request(request), 3, "battle: every member is matched")
	check_eq(pikachu.hp, 0, "battle: the fainted one has no HP")
	check(pikachu.status.is_empty(), "battle: and no status")
	check_eq(garchomp.hp, 120, "battle: HP is written back")
	check_eq(garchomp.status, "par", "battle: status is written back")
	check_eq(garchomp.move_pp[0], garchomp.move_max_pp(0) - 3, "battle: the PP spent by the active Pokémon (the battle counts with 3 PP Ups)")
	check_eq(garchomp.move_pp[1], garchomp.move_max_pp(1), "battle: untouched PP stays full")
	check_eq(twin.hp, 289, "battle: its twin keeps its own HP")
	check_eq(party.first_able(), 1, "battle: the party answers with the new state")
	check_eq(party.apply_battle_request(null), 0, "battle: no request, nothing matched")


func _test_section() -> void:
	TSave.unregister_section(TPartySection.ID)
	var section: TPartySection = TPartySection.shared()
	check(TSave.get_section(TPartySection.ID) == section, "section: shared() registers it")
	check(TParty.current() == section.party, "section: TParty.current() is its party")
	check_eq(section.id, &"pokebw2.party", "section: id")
	var party: TParty = TParty.current()
	var pikachu: TPokemon = _pikachu()
	pikachu.ot_name = "Nate"
	pikachu.ot_id = 12345
	pikachu.met_location = "Route 19"
	pikachu.met_date = "2026-11-26"
	pikachu.met_level = 4
	pikachu.markings = 5
	pikachu.status = "psn"
	pikachu.hp = 17
	pikachu.move_pp[0] = 2
	party.add(pikachu)
	var charizard: TPokemon = TPokemon.create("Charizard-Mega-X", 60, _rng())
	party.add(charizard)
	var written: Dictionary = section.write()
	check_eq((written["members"] as Array).size(), 2, "section: write lists the members")
	check(bytes_to_var(var_to_bytes(written)) == written, "section: the data is plain (survives var_to_bytes)")
	var summary: Dictionary = section.summary()
	var first: Dictionary = (summary["members"] as Array)[0]
	check_eq(first, {"species": "pikachu", "form": "", "shiny": true, "level": 50, "female": true, "egg": false}, "section: the summary of a member")
	var second: Dictionary = (summary["members"] as Array)[1]
	check(second["species"] == "charizard" and second["form"] == "Mega-X", "section: the summary keeps species and form apart")
	check(var_to_bytes(summary).size() < 600, "section: the summary is small (%d bytes)" % var_to_bytes(summary).size())
	section.reset()
	check(party.is_empty() and TParty.current() == party, "section: reset empties the same party object")
	section.read(written)
	check_eq(party.size(), 2, "section: read brings the members back")
	check_eq(party.at(0).to_dict(), pikachu.to_dict(), "section: every field of a member survives")
	check_eq(party.at(0).hp, 17, "section: current HP")
	check_eq(party.at(0).move_pp[0], 2, "section: current PP")
	section.read({})
	check(party.is_empty(), "section: read without keys gives an empty party")
	section.read({"members": "nonsense"})
	check(party.is_empty(), "section: read with a wrong type gives an empty party")
	section.read({"members": [{"species": "Eevee"}, 7, {"level": 3}, {"species": "Ditto", "level": "x", "moves": [1, "transform"], "ivs": [40, -3], "hp": 99999, "status": "zzz"}]})
	check_eq(party.size(), 2, "section: entries that are not a Pokémon are skipped")
	check_eq(party.at(0).level, 5, "section: a missing level takes its default")
	check_eq(party.at(0).hp, party.at(0).max_hp(), "section: missing HP means full")
	var ditto: TPokemon = party.at(1)
	check(ditto.level == 5 and ditto.moves == PackedStringArray(["transform"]) and ditto.ivs["hp"] == 31 and ditto.ivs["atk"] == 0, "section: wrong values are clamped or dropped")
	check(ditto.hp == ditto.max_hp() and ditto.status.is_empty(), "section: HP and status are made valid")
	var old: Dictionary = {"party": [{"species": "Pikachu", "level": 12, "happiness": 180, "poke_ball": "greatball", "ivs": {"hp": 3, "atk": 4, "def": 5, "spa": 6, "spd": 7, "spe": 8}}]}
	var migrated: Dictionary = section.migrate(old.duplicate(true), 1)
	check(migrated.has("members") and not migrated.has("party"), "section: version 1 is migrated to the current shape")
	section.read(migrated)
	check_eq(party.size(), 1, "section: the migrated party loads")
	check(party.at(0).friendship == 180 and party.at(0).ball == "greatball", "section: renamed fields are carried over")
	check_eq(party.at(0).ivs["spe"], 8, "section: IVs stored by name are still read")
	check_eq(section.migrate(written, TPartySection.VERSION), written, "section: current data is left as it is")
	section.reset()


func _test_save_file() -> void:
	TSave.directory = OS.get_environment("HOME").path_join(".cache/tessera_tests/party/saves")
	TSave.delete_slot(0)
	TSave.new_game()
	var party: TParty = TParty.current()
	check(party.is_empty(), "save: a new game has no Pokémon")
	party.add(_pikachu())
	party.add(_garchomp())
	party.at(1).hp = 44
	check_eq(TSave.save_slot(0), OK, "save: the slot is written")
	var info: Dictionary = TSave.slot_info(0)
	var members: Array[Dictionary] = TPartySavePreview.members_of(info)
	check_eq(members.size(), 2, "save: slot_info carries the party summary")
	check_eq(TPartySavePreview.species_name_of(members[1]), "garchomp", "save: species of a summary entry")
	TSave.new_game()
	check(TParty.current().is_empty(), "save: new game clears the party")
	check_eq(TSave.load_slot(0), OK, "save: the slot loads")
	check(TParty.current() == party, "save: the party object is the same after loading")
	check_eq(party.size(), 2, "save: the party is back")
	check_eq(party.at(0).nickname, "Sparky", "save: first member")
	check_eq(party.at(1).hp, 44, "save: HP of the second")
	TSave.unregister_section(TPartySection.ID)
	check_eq(TSave.load_slot(0), OK, "save: loads without the party section")
	check(TSave.kept_section_ids().has(TPartySection.ID), "save: the party data is kept for when the module is back")
	var again: TParty = TParty.current()
	check_eq(again.size(), 2, "save: registering again reads the kept data")
	TSave.delete_slot(0)
	TSave.new_game()


func _test_texts() -> void:
	check_eq(TPokemonText.nature_name("Adamant"), "Adamant", "texts: nature in English")
	check_eq(TPokemonText.stat_name("hp"), "HP", "texts: stat name")
	check_eq(TPokemonText.type_name("Fire"), "Fire", "texts: type name")
	check_eq(TPokemonText.judge(31), "Best", "texts: the Judge on 31")
	check_eq(TPokemonText.judge(0), "No good", "texts: the Judge on 0")
	check_eq(TPokemonText.judge(20), "Pretty good", "texts: the Judge on 20")
	check_eq(TPokemonText.date("2026-11-26"), "11/26/2026", "texts: date in English order")
	check_eq(TPokemonText.thousands(1059860), "1,059,860", "texts: thousands")
	var pokemon: TPokemon = _garchomp()
	pokemon.personality = 0
	check_eq(pokemon.characteristic(), ["def", 0] as Array, "texts: the characteristic comes from the highest IV")
	check_eq(TPokemonText.characteristic(pokemon), "Sturdy body.", "texts: characteristic")
	check(TPokemonText.move_description("thunderbolt").contains("paralysis"), "texts: move description")
	check(not TPokemonText.ability_description("static").is_empty(), "texts: ability description")
	TLocale.set_locale("es")
	check_eq(TPokemonText.nature_name("Adamant"), "Firme", "texts: nature in Spanish")
	check_eq(TPokemonText.date("2026-11-26"), "26/11/2026", "texts: date in Spanish order")
	check_eq(TPokemonText.thousands(1059860), "1.059.860", "texts: thousands in Spanish")
	check_eq(TPokemonText.characteristic(pokemon), "Cuerpo resistente.", "texts: characteristic in Spanish")
	check_eq(TPokemonText.move_name("rocksmash"), "Golpe Roca", "texts: a move's name in Spanish")
	check_eq(TPokemonText.move_label("Rock Smash"), "Golpe Roca", "texts: a move named by the battle log, in Spanish")
	check_eq(TPokemonText.move_label("Recharge"), "Recharge", "texts: a battle log name that is not a move stays")
	check_eq(TPokemonText.move_name("hiddenpowerfire"), "Poder Oculto", "texts: Hidden Power of a type in Spanish")
	check_eq(TPokemonText.with_move({"move": "Thunderbolt", "pokemon": "Pikachu"}), {"move": "Rayo", "pokemon": "Pikachu"},
		"texts: a battle message's move in Spanish")
	var mover: TPokemon = _pikachu()
	mover.moves = PackedStringArray(["thunderbolt"])
	check_eq(mover.move_name(0), "Rayo", "texts: a Pokémon's move in Spanish")
	check(mover.to_packed().contains("|Thunderbolt|"), "texts: the packed team names moves as the Dex does in any language")
	check_eq(TBw2MoveLearning.move_name("surf"), "Surf", "texts: the move learning's name goes through the same table")
	check_eq(TBw2FieldMoves.move_name("strength"), "Fuerza", "texts: a field move's name in Spanish")
	TLocale.set_locale("en")
	check_eq(TPokemonText.move_name("rocksmash"), "Rock Smash", "texts: a move's name in English")
	check_eq(TPokemonText.move_name("notamove"), "notamove", "texts: an unknown move keeps its id")
	check_eq(TPokemonText.move_label("Rock Smash"), "Rock Smash", "texts: the battle log's name in English")
