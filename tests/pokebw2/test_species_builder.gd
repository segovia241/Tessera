extends TTest
## `TSpeciesBuilder` from PokéAPI's saved answers (tests/fixtures/pokeapi, made by
## tools/pokebw2/species/make_pokeapi_fixtures.py; no network) with the Showdown layer: Charizard
## (its Megas, Gigantamax and chain), Rattata and Raticate (their Alolan forms evolve apart, at night)
## and Aegislash (a form its ability brings on in battle). Each entry built must be the battle Dex's
## installed species, learnset included, and hold what Showdown has.

const FIXTURES: String = "res://tests/fixtures/pokeapi"


func run() -> void:
	TPokeApi.cache_dir = FIXTURES
	TPokeApi.offline = true
	var host: Node = Node.new()
	root.add_child(host)
	var builder: TSpeciesBuilder = TSpeciesBuilder.new(host)
	var built: Dictionary = {}
	for number: int in [6, 19, 20, 681]:
		var entries: Dictionary = await builder.build(number)
		check(not entries.is_empty(), "species %d built from the saved answers (%s)" % [number, builder.api.error])
		built.merge(entries)
	check(built.has_all(["charizard", "charizardmegax", "charizardmegay", "charizardgmax", "rattata", "rattataalola", "raticate",
		"raticatealola", "raticatealolatotem", "aegislash", "aegislashblade"]), "every form (%s)" % [built.keys()])
	var ref: Callable = func(table: String, value: Variant) -> Variant:
		if table == "types":
			return BattleDex.get_type(str(value))
		return BattleDex.get_ability(str(value))
	var differ: PackedStringArray = PackedStringArray()
	for id: String in built:
		var raw: Dictionary = (built[id] as Dictionary).duplicate(true)
		var learnset: Dictionary = raw.get("learnset", {}) as Dictionary
		raw.erase("learnset")
		var species: BattleSpecies = BattleSpecies.new()
		BattleDexSchema.to_resource("species", id, raw, species, {}, ref)
		var installed: BattleSpecies = BattleDex.get_species(id)
		if installed == null or JSON.stringify(BattleDexSchema.to_showdown("species", species), "", true) != JSON.stringify(BattleDexSchema.to_showdown("species", installed), "", true):
			differ.append(id)
			continue
		var installed_learnset: Dictionary = {}
		for move: StringName in installed.learnset:
			installed_learnset[String(move)] = Array(installed.learnset[move])
		if JSON.stringify(learnset, "", true) != JSON.stringify(installed_learnset, "", true):
			differ.append(id + " (learnset)")
	check(differ.is_empty(), "each entry is the installed species, learnset included (differ: %s)" % [differ])
	var mega: Dictionary = built.get("charizardmegax", {}) as Dictionary
	check(mega.get("requiredItem") == "Charizardite X" and mega.get("types") == ["Fire", "Dragon"] and not mega.has("learnset"),
		"Mega Charizard X: its stone, Fire/Dragon, its species' moves")
	var gmax: Dictionary = built.get("charizardgmax", {}) as Dictionary
	check(gmax.get("changesFrom") == "Charizard" and gmax.get("placeholderFor") == "Charizard" and is_zero_approx(float(gmax.get("weightkg", 1))),
		"Gigantamax Charizard: a placeholder of its species, weight 0")
	var charizard: Dictionary = built.get("charizard", {}) as Dictionary
	check(charizard.get("canGigantamax") == "G-Max Wildfire" and charizard.get("otherFormes") == ["Charizard-Mega-X", "Charizard-Mega-Y"],
		"Charizard: its G-Max move from the layer, its other forms")
	check((built.get("rattata", {}) as Dictionary).get("evos") == ["Raticate"] and (built.get("rattataalola", {}) as Dictionary).get("evos") == ["Raticate-Alola"],
		"Rattata and Alolan Rattata evolve apart")
	var raticate: Dictionary = built.get("raticatealola", {}) as Dictionary
	check(raticate.get("prevo") == "Rattata-Alola" and int(raticate.get("evoLevel", 0)) == 20 and raticate.get("evoCondition") == "at night",
		"Alolan Raticate: from Alolan Rattata, at level 20, at night (%s)" % [raticate])
	var blade: Dictionary = built.get("aegislashblade", {}) as Dictionary
	check(blade.get("requiredAbility") == "Stance Change" and blade.get("battleOnly") == "Aegislash", "Aegislash's Blade Forme: by Stance Change, only in battle")
	TPokeApi.cache_dir = TPokeApi.CACHE_DIR
	TPokeApi.offline = false
	host.queue_free()
