extends TTest
## Wild encounters (`docs/dev/WILD_ENCOUNTERS.md`): B2W2's random numbers, the rate climb and roll
## step by step against vectors from an independent port of pokebw2's C (a seeded walk in grass and
## one on the water, with turns in place), the slot odds, level ranges, the generated Pokémon's
## fields, the lead's abilities and items, Repel, terrain detection, season tables, the importers,
## and then on the test map: the flag off, a walk into an encounter that calls `TBw2WildBattle.start`
## with the right context, the transition, nothing more while it runs, remote actors, and Surf.

const TEST_MAP: String = "res://tests/fixtures/pokebw2_maps/maps/test_map.tscn"
const SEED: int = 12345
const SURF_SEED: int = 777
const HISTOGRAM_SEED: int = 99
const RNG_VECTOR: Array[int] = [38, 858201122, 7, 32, 56]
## [step, rate after the climb, step counter] and, for an encounter, [slot, species, level, PID, nature].
const GRASS_VECTOR: Array = [[0, 1, 1], [1, 1, 2], [2, 4, 3], [3, 7, 4], [4, 10, 5], [5, 13, 6, 3, "Wurmple", 4, 3601455401, "Serious"], [6, 1, 1], [7, 1, 2], [8, 4, 3], [9, 7, 4], [10, 10, 5], [11, 13, 6], [12, 13, 7], [13, 13, 8], [14, 13, 9], [15, 13, 10], [16, 13, 11], [17, 13, 12], [18, 13, 13], [19, 13, 14], [20, 13, 15], [21, 13, 16, 6, "Zigzagoon", 3, 2279899609, "Serious"], [22, 1, 1], [23, 1, 2], [24, 4, 3], [25, 7, 4], [26, 10, 5], [27, 13, 6], [28, 13, 7], [29, 13, 8], [30, 13, 9], [31, 13, 10], [32, 13, 11], [33, 13, 12], [34, 13, 13], [35, 13, 14], [36, 13, 15, 5, "Lotad", 4, 1344476872, "Rash"], [37, 1, 1], [38, 1, 2], [39, 4, 3], [40, 7, 4], [41, 10, 5], [42, 13, 6], [43, 13, 7], [44, 13, 8], [45, 13, 9], [46, 13, 10], [47, 13, 11], [48, 13, 12], [49, 13, 13], [50, 13, 14], [51, 13, 15], [52, 13, 16], [53, 13, 17, 1, "Wurmple", 3, 3981298025, "Hardy"], [54, 1, 1], [55, 1, 2], [56, 4, 3], [57, 7, 4], [58, 10, 5], [59, 13, 6]]
const SURF_VECTOR: Array = [[0, 1, 1], [1, 1, 2], [2, 1, 3], [3, 1, 4], [4, 1, 5], [5, 1, 6], [6, 1, 7], [7, 1, 8], [8, 1, 9], [9, 1, 10], [10, 1, 11], [11, 1, 12], [12, 1, 13], [13, 1, 14], [14, 2, 15], [15, 2, 16], [16, 2, 17], [17, 2, 18], [18, 2, 19], [19, 2, 20], [20, 2, 21], [21, 2, 22], [22, 2, 23], [23, 2, 24], [24, 2, 25], [25, 2, 26], [26, 3, 27], [27, 3, 28], [28, 3, 29], [29, 3, 30], [30, 3, 31], [31, 3, 32], [32, 3, 33, 1, "Marill", 17, 1106482368, "Relaxed"], [33, 1, 1], [34, 1, 2], [35, 1, 3], [36, 1, 4], [37, 1, 5], [38, 1, 6], [39, 1, 7], [40, 1, 8], [41, 1, 9], [42, 1, 10], [43, 1, 11], [44, 1, 12], [45, 1, 13], [46, 1, 14], [47, 2, 15], [48, 2, 16], [49, 2, 17], [50, 2, 18], [51, 2, 19], [52, 2, 20], [53, 2, 21], [54, 2, 22], [55, 2, 23], [56, 2, 24], [57, 2, 25], [58, 2, 26], [59, 3, 27]]
const SURF_TURNS: Array[int] = [5, 6, 7]
const HISTOGRAM_12: Array[int] = [19997, 20161, 9834, 10009, 10054, 10040, 4946, 5051, 4005, 3898, 1018, 987]
const HISTOGRAM_5: Array[int] = [60001, 30091, 5022, 3899, 987]
const HISTOGRAM_ROLLS: int = 100000

var _battle_context: Dictionary = {}
var _battle_wild: Array[TPokemon] = []
var _locked_in_battle: bool = false


func run() -> void:
	time_limit = 240.0
	TSettings.user_path = OS.get_environment("HOME").path_join(".cache/tessera_tests/encounters/settings.cfg")
	TGameBoot.ensure()
	TSave.new_game()
	TLocale.load_once()
	TranslationServer.set_locale("en")
	_test_random()
	_test_vectors()
	_test_odds()
	_test_levels()
	_test_generation()
	_test_lead()
	_test_terrain()
	_test_seasons()
	_test_importers()
	await _test_on_map()


func _lead_party(species: String = "Bulbasaur", level: int = 10) -> TParty:
	var party: TParty = TParty.new()
	var lead: TPokemon = TPokemon.create(species, level)
	lead.ability = "overgrow" if species == "Bulbasaur" else lead.ability
	party.add(lead)
	return party


func _test_random() -> void:
	var rng: TBw2EncounterRandom = TBw2EncounterRandom.new(SEED)
	var got: Array[int] = [rng.lc(100), rng.lc(0), rng.lc_alt(25), rng.lc(254), rng.lc(100)]
	check_eq(got, RNG_VECTOR, "random: GFL_RandomLC / LCAlt give pokebw2's numbers for a seed")


func _replay(table: TBw2EncounterTable, behavior: int, seed_value: int, vector: Array, turns: Array[int], label: String) -> void:
	var rng: TBw2EncounterRandom = TBw2EncounterRandom.new(seed_value)
	var party: TParty = _lead_party()
	TBw2Encounters.state.set_terrain(behavior)
	var mismatches: PackedStringArray = PackedStringArray()
	var encounters: int = 0
	for row: Array in vector:
		var step: int = int(row[0])
		TBw2Encounters.update(table, behavior, step not in turns)
		var rate: int = TBw2Encounters.state.rate
		var counter: int = TBw2Encounters.state.step_counter
		var result: Dictionary = TBw2Encounters.roll(table, behavior, party, TBw2WildPokemon.MODE_NORMAL, 0, false, false, rng)
		var expected: String = str(row)
		var got: Array = [step, rate, counter]
		if not result.is_empty():
			encounters += 1
			var wild: TPokemon = (result["wild"] as Array)[0]
			var slots: PackedInt32Array = result["slots"]
			got.append_array([slots[0], wild.species, wild.level, wild.personality, wild.nature])
		if str(got) != expected:
			mismatches.append("%s != %s" % [str(got), expected])
	check(mismatches.is_empty(), "%s: every step's rate, counter and encounter equal pokebw2's (%s)" % [label, "; ".join(mismatches.slice(0, 3))])
	check(encounters > 0, "%s: the walk meets wild Pokémon (%d)" % [label, encounters])


func _test_vectors() -> void:
	TBw2Encounters.clear_cache()
	var route: TBw2EncounterTable = TBw2Encounters.table(&"route_102")
	check(route != null and route.grass.size() == 12 and route.grass_rate == 1, "tables: Route 102's table loads from the template (12 grass slots, rate 1)")
	var pond: TBw2EncounterTable = TBw2Encounters.table(&"res://tests/fixtures/pokebw2_maps/encounters/test_map.tres")
	check(pond != null and pond.surf.size() == 5 and pond.surf_rate == 10, "tables: the test map's pond has 5 Surf slots at rate 10")
	if route == null or pond == null:
		return
	_replay(route, TBehavior.TALL_GRASS, SEED, GRASS_VECTOR, [], "grass")
	_replay(pond, TBehavior.WATER, SURF_SEED, SURF_VECTOR, SURF_TURNS, "surf")
	check_eq(TBw2EncounterTable.rate_config(1), PackedInt32Array([3, 1, 13, 2]), "rates: setting 1 climbs by 3 each step to 13 after 2 steps")
	check_eq(TBw2EncounterTable.rate_config(0), PackedInt32Array([3, 1, 13, 2]), "rates: an out of range setting uses the first, as B2W2")
	TBw2Encounters.state.set_terrain(TBehavior.TALL_GRASS)
	var rng: TBw2EncounterRandom = TBw2EncounterRandom.new(1)
	var party: TParty = _lead_party()
	var early: int = 0
	for i: int in 2:
		TBw2Encounters.update(route, TBehavior.TALL_GRASS, true)
		if not TBw2Encounters.roll(route, TBehavior.TALL_GRASS, party, TBw2WildPokemon.MODE_NORMAL, 0, false, false, rng).is_empty():
			early += 1
	check_eq(early, 0, "rates: no encounter in the first 2 steps on new grass")
	check(TBw2Encounters.roll(route, TBehavior.WATER, party, TBw2WildPokemon.MODE_NORMAL, 0, false, false, rng).is_empty(), "rates: a table without Surf has no water encounters")


func _test_odds() -> void:
	for pair: Array in [[TBw2EncounterTable.GRASS, HISTOGRAM_12], [TBw2EncounterTable.SURF, HISTOGRAM_5]]:
		var kind: StringName = pair[0]
		var odds: PackedInt32Array = TBw2EncounterTable.odds(kind)
		var rng: TBw2EncounterRandom = TBw2EncounterRandom.new(HISTOGRAM_SEED)
		var counts: Array[int] = []
		counts.resize(odds.size())
		counts.fill(0)
		for i: int in HISTOGRAM_ROLLS:
			counts[TBw2WildPokemon.slot_by_odds(odds, odds.size(), rng)] += 1
		check_eq(counts, pair[1], "odds: %s's slot histogram equals pokebw2's for the seed" % kind)
		var close: bool = true
		for i: int in odds.size():
			if absf(float(counts[i]) / float(HISTOGRAM_ROLLS) * 100.0 - float(odds[i])) > 1.0:
				close = false
		check(close, "odds: %s's slots appear within 1 %% of %s" % [kind, str(odds)])
	check_eq(TBw2EncounterTable.odds(TBw2EncounterTable.FISHING), PackedInt32Array([40, 40, 15, 4, 1]), "odds: fishing uses ENCOUNTRATE_RND5T2")


func _test_levels() -> void:
	var rng: TBw2EncounterRandom = TBw2EncounterRandom.new(5)
	var table: TBw2EncounterTable = TBw2EncounterTable.new()
	table.grass_rate = 1
	for i: int in 12:
		table.grass.append(TBw2EncounterSlot.make("Patrat", 5, 10))
	var setup: TBw2WildPokemon.Setup = TBw2WildPokemon.make_setup(_lead_party(), TBw2EncounterTable.GRASS, TBw2WildPokemon.MODE_NORMAL, 0, false, false, rng)
	var seen: Dictionary[int, bool] = {}
	var inside: bool = true
	for i: int in 300:
		var params: Array[TBw2WildPokemon.Param] = TBw2WildPokemon.choose(table, setup, rng)
		var level: int = params[0].level
		seen[level] = true
		inside = inside and level >= 5 and level <= 10
	check(inside and seen.size() == 6, "levels: every level 5..10 and nothing else (%s)" % str(seen.keys()))
	table.grass[0] = TBw2EncounterSlot.make("Patrat", 9, 3)
	var fixed: TBw2WildPokemon.Param = TBw2WildPokemon._from_slot(table.grass[0], rng)
	check_eq(fixed.level, 9, "levels: a highest level below the lowest gives the lowest")


func _test_generation() -> void:
	var rng: TBw2EncounterRandom = TBw2EncounterRandom.new(42)
	var setup: TBw2WildPokemon.Setup = TBw2WildPokemon.make_setup(_lead_party(), TBw2EncounterTable.GRASS, TBw2WildPokemon.MODE_NORMAL, 0, false, false, rng)
	var param: TBw2WildPokemon.Param = TBw2WildPokemon.Param.new()
	param.species = "Ralts"
	param.level = 7
	var consistent: bool = true
	var genders: Dictionary[String, int] = {}
	var second_abilities: int = 0
	for i: int in 200:
		var pokemon: TPokemon = TBw2WildPokemon.make(setup, param, rng)
		var ratio: int = TBw2WildPokemon.gender_ratio("Ralts")
		consistent = consistent and pokemon.gender == TBw2WildPokemon.gender_of(ratio, pokemon.personality)
		consistent = consistent and pokemon.shiny == TBw2WildPokemon.is_shiny(0, pokemon.personality)
		consistent = consistent and pokemon.nature in TPokemon.NATURES and pokemon.level == 7 and pokemon.hp == pokemon.max_hp()
		var second: bool = (pokemon.personality & 0x10000) != 0
		var abilities: Dictionary[String, BattleAbility] = pokemon.dex_species().resolved().abilities
		consistent = consistent and pokemon.ability == String((abilities["1"] if second else abilities["0"]).get_id())
		second_abilities += 1 if second else 0
		genders[pokemon.gender] = genders.get(pokemon.gender, 0) + 1
	check(consistent, "generation: gender from the PID's low byte, ability from its bit 16, shiny from the ID, nature, level and full HP")
	check(genders.get("M", 0) > 60 and genders.get("F", 0) > 60, "generation: Ralts are male and female (%s)" % str(genders))
	check(second_abilities > 60 and second_abilities < 140, "generation: both abilities appear (%d of 200 the second)" % second_abilities)
	check_eq(TBw2WildPokemon.gender_ratio("Tauros"), TBw2WildPokemon.RATIO_MALE_ONLY, "generation: male-only species")
	check_eq(TBw2WildPokemon.gender_ratio("Magnemite"), TBw2WildPokemon.RATIO_GENDERLESS, "generation: genderless species")
	check_eq(TBw2WildPokemon.gender_ratio("Bulbasaur"), 31, "generation: 1 in 8 female is ratio 31")
	var forced: int = TBw2WildPokemon.make_pid(0x12345678, 127, TBw2WildPokemon.SEX_ANY, TBw2WildPokemon.SHINY_FORCED, rng)
	check(TBw2WildPokemon.is_shiny(0x12345678, forced), "generation: a forced shiny PID is shiny for the ID")
	var never: bool = true
	for i: int in 50:
		never = never and not TBw2WildPokemon.is_shiny(0, TBw2WildPokemon.make_pid(0, 127, TBw2WildPokemon.SEX_ANY, TBw2WildPokemon.SHINY_NEVER, rng))
	check(never, "generation: a never-shiny PID is never shiny")
	setup.cute_charm = true
	setup.lead_gender = "F"
	var males: bool = true
	for i: int in 50:
		males = males and TBw2WildPokemon.gender_of(127, TBw2WildPokemon.wild_pid(setup, 127, param, rng)) == "M"
	check(males, "generation: Cute Charm on a female lead makes them male")
	setup.cute_charm = false
	setup.synchronize = true
	setup.lead_nature = "Timid"
	check_eq(TBw2WildPokemon.make(setup, param, rng).nature, "Timid", "generation: Synchronize gives the lead's nature")
	setup.synchronize = false
	TBw2WildPokemon.held_items["patrat"] = PackedStringArray(["", "oranberry", ""])
	TBw2WildPokemon.held_items["lillipup"] = PackedStringArray(["oranberry", "oranberry", ""])
	var held: int = 0
	for i: int in 2000:
		if TBw2WildPokemon.held_item("Patrat", false, false, rng) == "oranberry":
			held += 1
	check(held > 60 and held < 140, "items: the rare item 5 %% of the time (%d of 2000)" % held)
	check_eq(TBw2WildPokemon.held_item("Lillipup", false, false, rng), "oranberry", "items: the same item twice is always held")
	check_eq(TBw2WildPokemon.held_item("Snivy", false, false, rng), "", "items: a species without data holds nothing")


func _test_lead() -> void:
	var setup: TBw2WildPokemon.Setup = TBw2WildPokemon.Setup.new()
	setup.rate_up = true
	check_eq(TBw2WildPokemon.encounter_rate(setup, 13), 26, "lead: Illuminate and friends double the rate")
	setup.rate_up = false
	setup.rate_down = true
	check_eq(TBw2WildPokemon.encounter_rate(setup, 13), 6, "lead: Stench and friends halve it")
	setup.rate_down = false
	setup.lead_item = "cleansetag"
	check_eq(TBw2WildPokemon.encounter_rate(setup, 13), 8, "lead: Cleanse Tag gives 2/3 of the base rate")
	setup.lead_item = ""
	check_eq(TBw2WildPokemon.encounter_rate(setup, 140), 100, "lead: the rate stops at 100")
	var party: TParty = _lead_party("Pikachu", 20)
	party.at(0).ability = "Illuminate"
	var rng: TBw2EncounterRandom = TBw2EncounterRandom.new(3)
	check(TBw2WildPokemon.make_setup(party, TBw2EncounterTable.GRASS, 0, 0, false, false, rng).rate_up, "lead: the party's first Pokémon's ability is read")
	party.at(0).ability = "sandveil"
	check(TBw2WildPokemon.make_setup(party, TBw2EncounterTable.GRASS, 0, TMapProperties.Weather.SANDSTORM, false, false, rng).rate_down, "lead: Sand Veil in a sandstorm")
	check(not TBw2WildPokemon.make_setup(party, TBw2EncounterTable.GRASS, 0, 0, false, false, rng).rate_down, "lead: Sand Veil without one does nothing")
	party.at(0).egg = true
	check(not TBw2WildPokemon.make_setup(party, TBw2EncounterTable.GRASS, 0, TMapProperties.Weather.SANDSTORM, false, false, rng).rate_down, "lead: an Egg first has no ability")
	party.at(0).egg = false
	party.at(0).ability = "intimidate"
	var weaker: int = 0
	for i: int in 200:
		if TBw2WildPokemon.make_setup(party, TBw2EncounterTable.GRASS, 0, 0, false, false, rng).repels_weaker:
			weaker += 1
	check(weaker > 70 and weaker < 130, "lead: Intimidate keeps weak Pokémon away half the time (%d of 200)" % weaker)
	var repel: TBw2WildPokemon.Setup = TBw2WildPokemon.make_setup(party, TBw2EncounterTable.GRASS, 0, 0, true, false, rng)
	check_eq(repel.lead_level, 20, "repel: the lead level is the first healthy Pokémon's")
	check(TBw2WildPokemon.is_repelled(repel, 19) and not TBw2WildPokemon.is_repelled(repel, 20), "repel: Pokémon below the lead's level stay away")
	repel.forced = true
	check(not TBw2WildPokemon.is_repelled(repel, 3), "repel: forced encounters ignore it")
	var table: TBw2EncounterTable = TBw2EncounterTable.new()
	table.grass_rate = 1
	for i: int in 12:
		table.grass.append(TBw2EncounterSlot.make("Patrat", 3, 3))
	TBw2Encounters.state.set_terrain(TBehavior.TALL_GRASS)
	var met: int = 0
	for i: int in 80:
		TBw2Encounters.update(table, TBehavior.TALL_GRASS, true)
		if not TBw2Encounters.roll(table, TBehavior.TALL_GRASS, party, 0, 0, true, false, rng).is_empty():
			met += 1
	check_eq(met, 0, "repel: no level 3 Pokémon with Repel and a level 20 lead")
	TBw2Flags.set_repel_steps(2)
	check_eq(TBw2Flags.repel_steps(), 2, "repel: the steps are the variable VAR_REPEL_STEP_COUNT")
	TBw2Flags.set_repel_steps(0)
	var pair_party: TParty = _lead_party()
	var paired: TBw2WildPokemon.Setup = TBw2WildPokemon.make_setup(pair_party, TBw2EncounterTable.GRASS, 0, 0, false, true, rng)
	check(paired.double_battle and paired.poke_count == 2, "companion: a paired companion makes it a double battle")
	var dark: TParty = _lead_party()
	dark.add(TPokemon.create("Oddish", 10))
	var doubles: int = 0
	for i: int in 300:
		if TBw2WildPokemon.make_setup(dark, TBw2EncounterTable.DARK_GRASS, 0, 0, false, false, rng).double_battle:
			doubles += 1
	check(doubles > 90 and doubles < 150, "dark grass: 40 %% doubles with two Pokémon able to fight (%d of 300)" % doubles)


func _test_terrain() -> void:
	check_eq(TBw2Encounters.kind_of(TBehavior.TALL_GRASS), TBw2EncounterTable.GRASS, "terrain: tall grass uses the grass slots")
	check_eq(TBw2Encounters.kind_of(TBehavior.WATER), TBw2EncounterTable.SURF, "terrain: water uses the Surf slots")
	check_eq(TBw2Encounters.kind_of(TBw2Encounters.DARK_GRASS), TBw2EncounterTable.DARK_GRASS, "terrain: dark grass uses its own")
	check_eq(TBw2Encounters.kind_of(TBw2Encounters.ENCOUNTER_FLOOR), TBw2EncounterTable.GRASS, "terrain: a cave floor with encounters uses the grass slots")
	check_eq(TBw2Encounters.kind_of(TBehavior.NORMAL), &"", "terrain: plain ground has none")
	check_eq(TBw2Encounters.kind_of(TBehavior.TALL_GRASS, TBw2WildPokemon.MODE_EFFECT), TBw2EncounterTable.SHAKING_GRASS, "terrain: shaking grass is the effect mode")
	check_eq(TBw2Encounters.terrain_of(TBehavior.WATER), TBw2WildBattle.TERRAIN_WATER, "terrain: water")
	check_eq(TBw2Encounters.terrain_of(TBehavior.TALL_GRASS), TBw2WildBattle.TERRAIN_GRASS, "terrain: grass")
	check_eq(TBw2Encounters.terrain_of(TBw2Encounters.DARK_GRASS), TBw2WildBattle.TERRAIN_DARK_GRASS, "terrain: dark grass")
	check_eq(TBw2Encounters.terrain_of(TBw2Encounters.ENCOUNTER_FLOOR), TBw2WildBattle.TERRAIN_CAVE, "terrain: cave")
	var state: TBw2Encounters.State = TBw2Encounters.state
	state.set_terrain(TBehavior.TALL_GRASS)
	state.rate = 10
	state.step_counter = 7
	TBw2Encounters.update_terrain(TBw2Encounters.DARK_GRASS)
	check(state.rate == 10 and state.terrain == TBw2Encounters.DARK_GRASS, "terrain: grass to dark grass (both grass) keeps the climb")
	TBw2Encounters.update_terrain(TBehavior.WATER)
	check(state.rate == 1 and state.step_counter == 0, "terrain: grass to water starts again")
	state.rate = 5
	TBw2Encounters.update_terrain(TBehavior.NORMAL)
	check(state.rate == 1 and state.terrain == TBehavior.NORMAL, "terrain: leaving the encounter ground starts again")
	state.rate = 5
	TBw2Encounters.update_terrain(TBehavior.ICE)
	check(state.rate == 5 and state.terrain == TBehavior.ICE, "terrain: plain ground to other plain ground keeps it")
	check_eq(TBw2Encounters.effect_for(TBehavior.WATER, false), TBw2EncounterTransition.Effect.WATER, "effect: water ripples")
	check_eq(TBw2Encounters.effect_for(TBehavior.TALL_GRASS, false), TBw2EncounterTransition.Effect.GRASS, "effect: grass")
	check_eq(TBw2Encounters.effect_for(TBw2Encounters.DARK_GRASS, true), TBw2EncounterTransition.Effect.DARK_GRASS, "effect: double battles in dark grass")
	check_eq(TBw2Encounters.effect_for(TBw2Encounters.ENCOUNTER_FLOOR, false), TBw2EncounterTransition.Effect.CAVE, "effect: anything else is the cave one")


func _test_seasons() -> void:
	var map: TesseraMap = TesseraMap.new()
	var props: TBw2MapProperties = TBw2MapProperties.new()
	props.encounter_table = &"route_102"
	props.season_encounter_tables = [&"", &"route_104", &"", &""]
	map.properties = props
	var before: TBw2MapProperties.Season = TBw2MapProperties.season
	TBw2MapProperties.season = TBw2MapProperties.Season.SPRING
	check_eq(TBw2Encounters.table_id(map), &"route_102", "seasons: spring falls back to the map's table")
	TBw2MapProperties.season = TBw2MapProperties.Season.SUMMER
	check_eq(TBw2Encounters.table_id(map), &"route_104", "seasons: summer uses its own table")
	check(TBw2Encounters.table_for(map) == TBw2Encounters.table(&"route_104"), "seasons: the season's table is loaded")
	TBw2MapProperties.season = before
	props.wild_encounters = false
	check(not TBw2Encounters.is_active(map), "map: Wild Encounters off has none")
	props.wild_encounters = true
	check(TBw2Encounters.is_active(map), "map: with a table and Wild Encounters on it has them")
	TGameFlags.set_value(TBw2Flags.NO_ENCOUNTERS, true)
	check(not TBw2Encounters.is_active(map), "flag: FLAG_NO_ENCOUNTERS on turns them off")
	TGameFlags.set_value(TBw2Flags.NO_ENCOUNTERS, false)
	var plain: TesseraMap = TesseraMap.new()
	plain.properties = TMapProperties.new()
	check(not TBw2Encounters.is_active(plain), "map: plain map properties have no encounters")
	plain.free()
	map.free()


func _test_importers() -> void:
	var bw2: Dictionary = {
		"spring": {"rates": {"grass": 1, "dark_grass": 3, "shaking_grass": 1, "surf": 10, "rippling_surf": 1, "fishing": 50, "rippling_fishing": 1, "flags": 0},
			"grass": [["SPECIES_PATRAT", 2, 3], ["SPECIES_MR_MIME", 4, 4]], "dark_grass": [], "shaking_grass": [],
			"surf": {"black2": [["SPECIES_BASCULIN", 5, 15]], "white2": [["SPECIES_BASCULIN", 5, 15, 1]]},
			"rippling_surf": [], "fishing": [], "rippling_fishing": []},
		"summer": {"rates": {"black2": {"grass": 7, "dark_grass": 0, "shaking_grass": 0, "surf": 0, "rippling_surf": 0, "fishing": 0, "rippling_fishing": 0, "flags": 0},
			"white2": {"grass": 2, "dark_grass": 0, "shaking_grass": 0, "surf": 0, "rippling_surf": 0, "fishing": 0, "rippling_fishing": 0, "flags": 0}},
			"grass": [["SPECIES_NONE", 0, 0], ["SPECIES_LILLIPUP", 3, 3]], "dark_grass": [], "shaking_grass": [], "surf": [], "rippling_surf": [], "fishing": [], "rippling_fishing": []},
	}
	check_eq(TBw2EncounterImport.pokebw2_seasons(bw2), PackedStringArray(["spring", "summer"]), "import pokebw2: the seasons of a file")
	var spring: TBw2EncounterTable = TBw2EncounterImport.from_pokebw2(bw2, "spring")
	check(spring.grass_rate == 1 and spring.dark_grass_rate == 3 and spring.fishing_rate == 50, "import pokebw2: the rates")
	check(spring.grass.size() == 2 and spring.grass[0].species == "Patrat" and spring.grass[0].min_level == 2 and spring.grass[0].max_level == 3, "import pokebw2: slots with their levels")
	check_eq(spring.grass[1].species, "Mr. Mime", "import pokebw2: SPECIES_MR_MIME is Mr. Mime")
	check_eq(spring.surf[0].species, "Basculin", "import pokebw2: Black 2's Surf")
	var white: TBw2EncounterTable = TBw2EncounterImport.from_pokebw2(bw2, "spring", TBw2EncounterImport.WHITE2)
	check_eq(white.surf[0].species, "Basculin-Blue-Striped", "import pokebw2: White 2's form 1 is Blue-Striped")
	var summer: TBw2EncounterTable = TBw2EncounterImport.from_pokebw2(bw2, "summer", TBw2EncounterImport.WHITE2)
	check(summer.grass_rate == 2 and summer.grass[0].is_empty() and summer.grass[1].species == "Lillipup", "import pokebw2: version rates and an empty slot kept in place")
	var emerald: Dictionary = {"wild_encounter_groups": [{"label": "gWildMonHeaders", "encounters": [
		{"map": "MAP_ROUTE102", "land_mons": {"encounter_rate": 20, "mons": [{"min_level": 3, "max_level": 3, "species": "SPECIES_POOCHYENA"}]}},
		{"map": "MAP_PETALBURG_CITY", "water_mons": {"encounter_rate": 1, "mons": [{"min_level": 20, "max_level": 30, "species": "SPECIES_MARILL"}]},
			"fishing_mons": {"encounter_rate": 10, "mons": [
				{"min_level": 5, "max_level": 10, "species": "SPECIES_MAGIKARP"}, {"min_level": 5, "max_level": 10, "species": "SPECIES_GOLDEEN"},
				{"min_level": 10, "max_level": 30, "species": "SPECIES_MAGIKARP"}, {"min_level": 10, "max_level": 30, "species": "SPECIES_GOLDEEN"},
				{"min_level": 10, "max_level": 30, "species": "SPECIES_CORPHISH"}, {"min_level": 25, "max_level": 30, "species": "SPECIES_CORPHISH"},
				{"min_level": 30, "max_level": 35, "species": "SPECIES_CORPHISH"}, {"min_level": 20, "max_level": 25, "species": "SPECIES_CORPHISH"},
				{"min_level": 35, "max_level": 40, "species": "SPECIES_CORPHISH"}, {"min_level": 40, "max_level": 45, "species": "SPECIES_CORPHISH"}]}}]}]}
	var mixed: TBw2EncounterTable = TBw2EncounterImport.from_emerald(emerald, "MAP_ROUTE102", "MAP_PETALBURG_CITY")
	check(mixed.grass.size() == 1 and mixed.grass[0].species == "Poochyena" and mixed.grass_rate == TBw2EncounterImport.EMERALD_GRASS_RATE, "import emerald: land Pokémon of one map")
	check(mixed.surf.size() == 1 and mixed.surf[0].species == "Marill" and mixed.surf_rate == TBw2EncounterImport.EMERALD_SURF_RATE, "import emerald: water of another")
	check(mixed.old_rod.size() == 2 and mixed.good_rod.size() == 3 and mixed.super_rod.size() == 5 and mixed.fishing.size() == 5, "import emerald: the three rods kept, the Super Rod as B2W2's fishing")
	check(TBw2EncounterImport.from_emerald(emerald, "MAP_NOWHERE") == null, "import emerald: an unknown map gives nothing")
	check_eq(TBw2EncounterImport.item_id("ITEM_LIGHT_BALL"), "lightball", "import: item constants")


func _frames(n: int) -> void:
	for i: int in n:
		await physics_frame


func _step(map: TesseraMap, actor: TActor, dir: int) -> void:
	var waited: int = 0
	while (actor.is_moving() or TBw2Encounters.is_busy()) and waited < 600:
		await physics_frame
		waited += 1
	map.world.force_step(actor, dir, TMotion.WALK)
	await physics_frame
	waited = 0
	while actor.is_moving() and waited < 60:
		await physics_frame
		waited += 1


func _grass_row(map: TesseraMap) -> Vector2i:
	for y: int in range(map.grid.rect.position.y, map.grid.rect.end.y):
		for x: int in range(map.grid.rect.position.x, map.grid.rect.end.x - 3):
			var ok: bool = true
			for dx: int in 4:
				var cell: Vector2i = Vector2i(x + dx, y)
				ok = ok and map.grid.is_tall_grass(cell) and not map.grid.is_blocked(cell) and map.world.actor_at(cell) == null
			if ok:
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _water_row(map: TesseraMap) -> Vector2i:
	for y: int in range(map.grid.rect.position.y, map.grid.rect.end.y):
		for x: int in range(map.grid.rect.position.x, map.grid.rect.end.x - 3):
			var ok: bool = true
			for dx: int in 3:
				var cell: Vector2i = Vector2i(x + dx, y)
				ok = ok and map.grid.is_water(cell) and not map.grid.is_blocked(cell)
			if ok:
				return Vector2i(x, y)
	return Vector2i(-1, -1)


## Waits for the encounter to end, running from the wild battle it starts (the lead is faster).
func _finish_encounter(limit: int = 3600) -> int:
	var waited: int = 0
	while TBw2Encounters.is_busy() and waited < limit:
		var battle: TBw2WildBattle = TBw2WildBattle.active
		if battle != null and battle.scene != null:
			battle.interactive = false
			battle.scene.presenter.speed = 0.0
			if battle.scene.command_menu.visible:
				battle.scene.command_menu.run_button.pressed.emit()
		await physics_frame
		waited += 1
	return waited


func _on_covered(player: TesseraPlayer) -> void:
	var battle: TBw2WildBattle = TBw2WildBattle.active
	if battle != null:
		_battle_context = battle.context
		_battle_wild = battle.wild
	_locked_in_battle = player.player_controller.is_locked()


func _walk_until_encounter(map: TesseraMap, actor: TActor, start: Vector2i, limit: int) -> int:
	var before: Dictionary = TBw2Encounters.last
	for i: int in limit:
		await _step(map, actor, TDir.RIGHT if actor.cell.x == start.x else TDir.LEFT)
		if TBw2Encounters.last != before:
			return i + 1
	return -1


func _test_on_map() -> void:
	change_scene_to_file(TEST_MAP)
	await _frames(20)
	var map: TesseraMap = current_scene as TesseraMap
	check(map != null and TBw2Encounters.table_id(map) == &"res://tests/fixtures/pokebw2_maps/encounters/test_map.tres", "map: the test map names its table")
	if map == null:
		return
	TGameScreens.close_all()
	await _frames(5)
	TParty.current().clear()
	var lead: TPokemon = TPokemon.create("Bulbasaur", 30)
	lead.learn_move("surf", 0)
	TParty.current().add(lead)
	var player: TesseraPlayer = TBw2Encounters.local_player(map)
	var actor: TActor = player.actor
	var start: Vector2i = _grass_row(map)
	check(start.x >= 0, "map: the test map has a row of tall grass (%s)" % str(start))
	map.world.place_actor(actor, start, TDir.RIGHT)
	TBw2Encounters.reset(map)
	TGameFlags.set_value(TBw2Flags.NO_ENCOUNTERS, true)
	var none: int = await _walk_until_encounter(map, actor, start, 40)
	check_eq(none, -1, "flag: 40 steps in the grass with FLAG_NO_ENCOUNTERS meet nobody")
	TGameFlags.set_value(TBw2Flags.NO_ENCOUNTERS, false)
	var remote: TActor = TActor.new()
	remote.is_player = true
	map.world.add_actor(remote)
	map.world.place_actor(remote, start + Vector2i(0, 1) if map.grid.is_tall_grass(start + Vector2i(0, 1)) else start + Vector2i(1, 0), TDir.RIGHT)
	var rate_before: int = TBw2Encounters.state.step_counter
	var before: Dictionary = TBw2Encounters.last
	for i: int in 30:
		await _step(map, remote, TDir.RIGHT if i % 2 == 0 else TDir.LEFT)
	check(TBw2Encounters.last == before and TBw2Encounters.state.step_counter == rate_before, "multiplayer: a remote player's steps never climb the rate nor start one")
	map.world.remove_actor(remote.id)
	TBw2EncounterRandom.reseed(SEED)
	var transition_seen: Array[TBw2EncounterTransition] = []
	var steps: int = 0
	for i: int in 120:
		await _step(map, actor, TDir.RIGHT if actor.cell.x == start.x else TDir.LEFT)
		steps += 1
		var transition: TBw2EncounterTransition = TBw2EncounterTransition.current()
		if transition != null:
			transition_seen.append(transition)
			transition.covered.connect(_on_covered.bind(player))
			break
	check(not transition_seen.is_empty(), "grass: walking in the test map's grass meets a wild Pokémon (%d steps)" % steps)
	if transition_seen.is_empty():
		return
	check(player.player_controller.is_locked(), "grass: the player is locked during the transition")
	check_eq(transition_seen[0].effect, TBw2EncounterTransition.Effect.GRASS, "grass: the grass transition")
	check(not TBw2Encounters.on_motion_ended(map, player, true), "busy: no other encounter while one runs")
	var waited: int = await _finish_encounter()
	check(not TBw2Encounters.is_busy(), "grass: the encounter ends (%d ticks)" % waited)
	check(waited > 40, "grass: the transition takes its time (%d ticks)" % waited)
	check_eq(_battle_context.get("terrain"), TBw2WildBattle.TERRAIN_GRASS, "battle: TBw2WildBattle.start gets the grass terrain")
	check_eq(_battle_context.get("table"), &"res://tests/fixtures/pokebw2_maps/encounters/test_map.tres", "battle: and the table id")
	check_eq(_battle_context.get("double"), false, "battle: a single battle")
	check(_battle_context.has("environment"), "battle: and the environment (%s)" % str(_battle_context.get("environment")))
	check(_battle_wild.size() == 1 and _battle_wild[0].species in ["Poochyena", "Wurmple", "Lotad", "Zigzagoon", "Ralts", "Seedot"], "battle: one of Route 102's Pokémon (%s)" % (_battle_wild[0].species if not _battle_wild.is_empty() else "none"))
	check(_locked_in_battle, "battle: the player is locked while it runs")
	await _frames(3)
	check(not player.player_controller.is_locked(), "battle: the player is free again after it")
	check(TBw2EncounterTransition.current() == null, "battle: the transition is gone")
	check_eq(TBw2Encounters.state.rate, 1, "battle: the rate starts again after a battle")
	var water: Vector2i = _water_row(map)
	check(water.x >= 0, "surf: the test map's pond (%s)" % str(water))
	if water.x < 0:
		return
	map.world.place_actor(actor, water, TDir.RIGHT)
	actor.swimming = true
	player.set_surfing(true)
	TBw2Encounters.reset(map)
	TBw2EncounterRandom.reseed(SURF_SEED)
	var surf_seen: TBw2EncounterTransition = null
	for i: int in 200:
		await _step(map, actor, TDir.RIGHT if actor.cell.x == water.x else TDir.LEFT)
		surf_seen = TBw2EncounterTransition.current()
		if surf_seen != null:
			surf_seen.covered.connect(_on_covered.bind(player))
			break
	check(surf_seen != null, "surf: surfing on the pond meets a wild Pokémon")
	if surf_seen == null:
		return
	check_eq(surf_seen.effect, TBw2EncounterTransition.Effect.WATER, "surf: the water transition")
	waited = await _finish_encounter()
	check_eq(_battle_context.get("terrain"), TBw2WildBattle.TERRAIN_WATER, "surf: the battle's terrain is water")
	check(not _battle_wild.is_empty() and _battle_wild[0].species in ["Marill"], "surf: a Pokémon of the pond")
	check(TBw2Encounters.force(map), "debug: an encounter now, whatever the rate")
	waited = await _finish_encounter()
	check(TDebugMenu.entry(TBw2EncounterDebug.ENTRY) != null, "debug: the menu has Wild encounters")
	var rows: Array[TDebugMenu.Entry] = TBw2EncounterDebug.table_entries()
	check_eq(rows.size(), 12 + 5 + 5 + 2 + 3 + 5, "debug: the table lists grass, Surf, fishing and the three rods")
	check(rows[0].text().begins_with("Poochyena") and rows[0].status_text() == "20 %", "debug: a slot with its chance (%s, %s)" % [rows[0].text(), rows[0].status_text()])
	TBw2EncounterDebug.toggle_encounters()
	check(TBw2Flags.no_encounters(), "debug: the switch turns them off")
	TBw2EncounterDebug.toggle_encounters()
	check(not TBw2Flags.no_encounters(), "debug: and on again")
	actor.swimming = false
	player.set_surfing(false)
	TParty.current().clear()
