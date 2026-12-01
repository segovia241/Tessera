extends TTest
## PokéAPI in the Creatures module (`TPokeApi`, `TSpeciesFiles.sync`, `import_from_api`), from
## PokéAPI's saved answers for Sprigatito and Eevee's chain (tests/fixtures/pokeapi, no network):
## the fields as the files hold them, a sync that writes only what differs from Tessera, and a
## species the project removed made again from PokéAPI.

const FIXTURES: String = "res://tests/fixtures/pokeapi"


func run() -> void:
	TPokeApi.cache_dir = FIXTURES
	TPokeApi.offline = true
	var project: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/poke_api")
	TProjectService.delete_dir(project)
	DirAccess.make_dir_recursive_absolute(project)
	var panel: TCreaturesPanel = TCreaturesPanel.new(project)
	root.add_child(panel)
	await process_frame
	var api: TPokeApi = TPokeApi.new(panel)
	check_eq(TPokeApi.slug("Mr. Mime"), "mr-mime", "PokéAPI's name of a species")
	check_eq(TPokeApi.slug(" 906 "), "906", "or its number")
	var answers: Dictionary = await api.bundle("sprigatito")
	check(not answers.is_empty() and api.error.is_empty(), "Sprigatito's answers read from the cache")
	var names: Callable = func(api_name: String) -> String: return TSpeciesFiles.name_from_api(project, api_name)
	var data: Dictionary = TPokeApi.to_fields(answers, names)
	var fields: Dictionary = data["fields"] as Dictionary
	check(data["name"] == "Sprigatito" and int(data["num"]) == 906, "its name and number")
	check(fields["types"] == ["Grass"] and fields["abilities"] == {"0": "overgrow", "H": "protean"}, "types and abilities (%s %s)" % [fields["types"], fields["abilities"]])
	check(fields["base_stats"] == {"hp": 40, "atk": 61, "def": 54, "spa": 45, "spd": 45, "spe": 65}, "base stats")
	check(int(fields["catch_rate"]) == 45 and int(fields["base_exp"]) == 62 and int((fields["ev_yield"] as Dictionary)["spe"]) == 1, "catch rate, experience and EVs")
	check(fields["growth"] == "parabolic" and fields["egg_groups"] == ["Field", "Grass"] and is_equal_approx(float((fields["gender_ratio"] as Dictionary)["F"]), 0.125),
		"growth, egg groups and gender ratio")
	check(is_equal_approx(float(fields["height_m"]), 0.4) and is_equal_approx(float(fields["weight_kg"]), 4.1) and fields["color"] == "Green", "size and colour")
	var learnset: Dictionary = fields["learnset"] as Dictionary
	check(data["learnset_game"] == "scarlet-violet" and (learnset["levelup"] as Array).size() >= 10 and (learnset["tm"] as Array).size() > 20,
		"the learnset of Scarlet and Violet (%d by level, %d TMs)" % [(learnset["levelup"] as Array).size(), (learnset["tm"] as Array).size()])
	check(fields["evos"] == ["Floragato"] and str(fields["prevo"]).is_empty(), "its evolution from the chain")
	var chain: Dictionary = TPokeApi.from_cache("evolution-chain/67") as Dictionary
	var leafeon: Dictionary = TPokeApi.evolution_of("leafeon", chain, names)
	check(leafeon["prevo"] == "Eevee" and leafeon["evo_type"] == "useItem" and leafeon["evo_item"] == "leafstone", "Leafeon by Leaf Stone, the current way (%s)" % [leafeon])
	var umbreon: Dictionary = TPokeApi.evolution_of("umbreon", chain, names)
	check(umbreon["evo_type"] == "levelFriendship" and umbreon["evo_condition"] == "at night", "Umbreon by friendship at night")
	check_eq(TPokeApi.move_id("vice-grip"), "visegrip", "a move PokéAPI spells otherwise")
	var steps: Dictionary = TPokeApi.method_of({"trigger": {"name": "level-up"}, "min_steps": 1000})
	check(steps["evo_type"] == "other" and steps["evo_condition"] == "walk 1000 steps in Let's Go", "Pawmot's steps kept as Showdown writes them (%s)" % [steps])
	var rage: Dictionary = TPokeApi.method_of({"trigger": {"name": "use-move"}, "used_move": {"name": "rage-fist"}, "min_move_count": 20})
	check(rage["evo_type"] == "other" and str(rage["evo_condition"]).contains("Rage Fist 20 times"), "Annihilape's Rage Fist kept (%s)" % [rage])
	var written: PackedStringArray = TSpeciesFiles.sync(project, "Sprigatito", fields)
	var saved: Dictionary = TSpeciesFiles.read(project, "Sprigatito")
	check(written.has("base_exp") and written.has("ev_yield") and int(saved["base_exp"]) == 62,
		"a sync writes what Tessera lacks: B2W2 has no Sprigatito, so its experience and EVs (%s)" % [written])
	check(not written.has("types") and not written.has("base_stats") and not written.has("growth") and not saved.has("types"),
		"and leaves what equals Tessera's: types, stats, growth")
	check_eq(BattleDex.get_species("sprigatito").base_stats["hp"], 40, "Tessera's Sprigatito unchanged")
	var dex: String = project.path_join(TSpeciesArt.PROJECT_DEX)
	DirAccess.make_dir_recursive_absolute(dex)
	var tessera_dex: String = ProjectSettings.globalize_path(BattleDex.DEX_DIR.path_join("species"))
	for kept: String in ["floragato", "meowscarada", "pikachu"]:
		DirAccess.copy_absolute(tessera_dex.path_join(kept + ".tres"), dex.path_join(kept + ".tres"))
	check(not TSpeciesFiles.in_project(project, "Sprigatito") and TSpeciesFiles.in_project(project, "Floragato"), "a project without Sprigatito")
	check(TSpeciesFiles.name_problem(project, "Sprigatito").is_empty(), "the changes it had kept do not stop it being made again")
	var imported: Dictionary = await panel.import_from_api("sprigatito")
	var own: Dictionary = TSpeciesFiles.read(project, "Sprigatito")
	check(imported["name"] == "Sprigatito" and bool(own.get("new", false)) and int(own["num"]) == 906 and own.get("showdown") is Dictionary,
		"Sprigatito made again from PokéAPI, its number and its whole entry (%s)" % [imported])
	check(TSpeciesFiles.value(project, "Sprigatito", "types") == ["Grass"] and int(TSpeciesFiles.value(project, "Sprigatito", "catch_rate")) == 45
		and (TSpeciesFiles.value(project, "Sprigatito", "base_stats") as Dictionary)["spe"] == 65, "its sheet reads it: types, stats, catch rate")
	check(panel.species_name == "Sprigatito" and TSpeciesFiles.in_project(project, "Sprigatito"), "listed and shown")
	var again: Dictionary = await panel.import_from_api("sprigatito")
	check_eq(again["error"], "APP_CREATURES_NEW_NAME_TAKEN", "not twice")
	TPokeApi.cache_dir = TPokeApi.CACHE_DIR
	TPokeApi.offline = false
	panel.queue_free()
	await process_frame
	TProjectService.delete_dir(project)
