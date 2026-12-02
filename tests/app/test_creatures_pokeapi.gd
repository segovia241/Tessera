extends TTest
## The Creatures module's PokéAPI actions with the species builder (`TCreaturesPanel.sync_from_api`,
## `import_from_api`; `TSpeciesFiles.sync_forms`, `create_from_builder`), from saved answers
## (tests/fixtures/pokeapi; no network): a sync of Charizard writes to the project only the form
## whose data differs (Mega Charizard X with its Attack changed in the answers); Charizard brought into
## a project that lacks it comes with its Megas and Gigantamax, listed under it, each built in the
## game from its Showdown entry, and Mega Evolves in the battle simulator with the project's data.

const FIXTURES: String = "res://tests/fixtures/pokeapi"
const GAME_DIR: String = "res://data/species"


func run() -> void:
	var cache: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/creatures_pokeapi_cache")
	TProjectService.delete_dir(cache)
	DirAccess.make_dir_recursive_absolute(cache)
	var fixtures: String = ProjectSettings.globalize_path(FIXTURES)
	for file: String in DirAccess.get_files_at(fixtures):
		DirAccess.copy_absolute(fixtures.path_join(file), cache.path_join(file))
	DirAccess.copy_absolute(fixtures.path_join("pokemon-species_6.json"), cache.path_join("pokemon-species_charizard.json"))
	DirAccess.copy_absolute(fixtures.path_join("pokemon-species_19.json"), cache.path_join("pokemon-species_rattata.json"))
	var mega_file: String = cache.path_join("pokemon_10034.json")
	var mega: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(mega_file)) as Dictionary
	for stat: Variant in mega["stats"]:
		if str(((stat as Dictionary)["stat"] as Dictionary)["name"]) == "attack":
			(stat as Dictionary)["base_stat"] = 131
	var out: FileAccess = FileAccess.open(mega_file, FileAccess.WRITE)
	out.store_string(JSON.stringify(mega))
	out.close()
	TPokeApi.cache_dir = cache
	TPokeApi.offline = true
	await _sync(cache)
	await _sections()
	await _import()
	TPokeApi.cache_dir = TPokeApi.CACHE_DIR
	TPokeApi.offline = false
	TProjectService.delete_dir(cache)


func _sync(_cache: String) -> void:
	var project: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/creatures_pokeapi_sync")
	TProjectService.delete_dir(project)
	DirAccess.make_dir_recursive_absolute(project)
	var panel: TCreaturesPanel = TCreaturesPanel.new(project)
	root.add_child(panel)
	await process_frame
	panel.show_species("Charizard")
	var result: Dictionary = await panel.sync_from_api()
	check(str(result.get("error", "")).is_empty(), "Charizard synced (%s)" % [result.get("error")])
	check(Array(result.get("forms_written", [])) == ["Charizard-Mega-X"] and Array(result.get("forms_added", [])).is_empty(),
		"only the form whose data differs is written (%s %s)" % [result.get("forms_written"), result.get("forms_added")])
	var saved: Dictionary = TSpeciesFiles.read(project, "Charizard-Mega-X")
	check(int((saved.get("base_stats", {}) as Dictionary).get("atk", 0)) == 131 and not saved.has("types"), "with only what differs: its stats (%s)" % [saved])
	check(TSpeciesFiles.read(project, "Charizard-Mega-Y").is_empty() and TSpeciesFiles.read(project, "Charizard-Gmax").is_empty(), "the others left to Tessera")
	panel.queue_free()
	await process_frame
	TProjectService.delete_dir(project)


func _import() -> void:
	var project: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/creatures_pokeapi_import")
	TProjectService.delete_dir(project)
	var dex: String = project.path_join(TSpeciesArt.PROJECT_DEX)
	DirAccess.make_dir_recursive_absolute(dex)
	var tessera_dex: String = ProjectSettings.globalize_path(BattleDex.DEX_DIR.path_join("species"))
	for kept: String in ["bulbasaur", "pikachu"]:
		DirAccess.copy_absolute(tessera_dex.path_join(kept + ".tres"), dex.path_join(kept + ".tres"))
	var panel: TCreaturesPanel = TCreaturesPanel.new(project)
	root.add_child(panel)
	await process_frame
	check(not TSpeciesFiles.in_project(project, "Charizard"), "a project without Charizard")
	var result: Dictionary = await panel.import_from_api("6")
	check(result.get("name") == "Charizard" and int(result.get("forms", 0)) == 3, "Charizard brought with its three forms (%s)" % [result])
	var listed: Array = []
	for entry: Variant in TSpeciesArt.species_index(project):
		if (entry as Dictionary)["name"] == "Charizard":
			for form: Variant in (entry as Dictionary)["forms"]:
				listed.append((form as Dictionary)["name"])
	check(listed.has("Charizard-Mega-X") and listed.has("Charizard-Gmax") and panel.species_name == "Charizard", "listed under Charizard (%s)" % [listed])
	check(TSpeciesFiles.value(project, "Charizard-Mega-X", "types") == ["Fire", "Dragon"] and int(TSpeciesFiles.value(project, "Charizard", "catch_rate")) == 45,
		"the sheet reads them: Mega X Fire/Dragon, Charizard's catch rate")
	var mega_data: Dictionary = TSpeciesFiles.read(project, "Charizard-Mega-X")
	var built: BattleSpecies = TSpeciesOverrides.resolve_with("charizardmegax", null, mega_data)
	check(built != null and built.required_item == "Charizardite X" and built.base_species == "Charizard", "the game builds the form from its Showdown entry")
	var game_dir: String = ProjectSettings.globalize_path(GAME_DIR)
	var made_dir: bool = not DirAccess.dir_exists_absolute(game_dir)
	DirAccess.make_dir_recursive_absolute(game_dir)
	var copied: PackedStringArray = PackedStringArray()
	for file: String in DirAccess.get_files_at(TSpeciesFiles.folder(project)):
		DirAccess.copy_absolute(TSpeciesFiles.folder(project).path_join(file), game_dir.path_join(file))
		copied.append(file)
	BattleDex.forget()
	var charizard: BattleSpecies = BattleDex.get_species("charizard")
	check(charizard != null and charizard.can_gigantamax == "G-Max Wildfire" and charizard.other_formes.has("Charizard-Mega-X"), "the game reads the project's Charizard")
	var log_text: String = _mega_battle()
	check(log_text.contains("|detailschange|p1a: Charizard|Charizard-Mega-X") and log_text.contains("|win|"),
		"and it Mega Evolves in the battle simulator")
	for file: String in copied:
		DirAccess.remove_absolute(game_dir.path_join(file))
	if made_dir:
		DirAccess.remove_absolute(game_dir)
		var parent: String = game_dir.get_base_dir()
		if DirAccess.get_files_at(parent).is_empty() and DirAccess.get_directories_at(parent).is_empty():
			DirAccess.remove_absolute(parent)
	BattleDex.forget()
	panel.queue_free()
	await process_frame
	TProjectService.delete_dir(project)


func _mega_battle() -> String:
	var engine: TShowdownEngine = TShowdownEngine.new()
	var lines: PackedStringArray = PackedStringArray()
	var chosen: Array[bool] = [false]
	engine.request.connect(func(side: String, request: TBattleRequest) -> void:
		if request.is_wait():
			return
		var choice: String = TShowdownRandomAI.new("1,2,3,4").choose(request)
		if side == "p1" and not chosen[0] and request.kind == TBattleRequest.Kind.MOVE:
			choice = "move 1 mega"
			chosen[0] = true
		if not choice.is_empty():
			engine.choose(side, choice))
	engine.update.connect(func(events: Array[TBattleEvent]) -> void:
		for event: TBattleEvent in events:
			lines.append(event.line))
	engine.start(TShowdownEngine.SINGLES, {"p1": "Charizard @ Charizardite X\nLevel: 50\n- Flare Blitz", "p2": "Snorlax\nLevel: 50\n- Rest"}, "1,2,3,4")
	engine.close()
	return "\n".join(lines)


## Each part of the sheet brought on its own (`sync_section`): Rattata of Alola's types back to the
## newest (Tessera's, so the project's change goes), Rattata's TM list and its Pokédex entry in English
## and Spanish (the newest game's text in each).
func _sections() -> void:
	var project: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/creatures_pokeapi_sections")
	TProjectService.delete_dir(project)
	DirAccess.make_dir_recursive_absolute(project.path_join("i18n"))
	TGameTexts.set_texts(project, "GAME_HELLO", {"en": "Hello", "es": "Hola"} as Dictionary[String, String])
	var panel: TCreaturesPanel = TCreaturesPanel.new(project)
	root.add_child(panel)
	panel.show_species("Rattata-Alola")
	panel.set_field("types", ["Fire"])
	var result: Dictionary = await panel.sync_section("types")
	check(bool(result.get("variety_found", false)) and not TSpeciesFiles.read(project, "Rattata-Alola").has("types"),
		"types of Rattata of Alola from its own variety: the same as Tessera's, the project's change goes")
	panel.show_species("Rattata")
	result = await panel.sync_section("tm")
	check((result["written"] as PackedStringArray).is_empty(), "Rattata's TMs: PokéAPI's newest list is Tessera's, nothing written")
	panel.remove_move("tm", 0)
	check(((TSpeciesFiles.read(project, "Rattata").get("learnset", {}) as Dictionary).get("tm", []) as Array).size() == 28, "a TM taken out in the project")
	result = await panel.sync_section("tm")
	check(result["written"] == PackedStringArray(["tm"]) and not TSpeciesFiles.read(project, "Rattata").has("learnset"),
		"the TM button brings the whole list back; equal to Tessera's, the project's list goes")
	result = await panel.sync_section("dex")
	var art: TSpeciesArt = panel.art_of_shown()
	var entry: Dictionary = art.dex_entry()
	check(entry.get("source") == "project" and str((entry["category"] as Dictionary).get("es", "")) == "Pokémon Ratón", "the Pokédex category in Spanish")
	var text_es: String = str((entry["text"] as Dictionary).get("es", ""))
	check(text_es.begins_with("Su capacidad de adaptación") and not text_es.contains("\n"), "the newest Spanish text, on one line (%s)" % text_es.left(40))
	check(not str((entry["text"] as Dictionary).get("en", "")).is_empty() and entry.get("shape") == "Quadruped" and entry.get("color") == "Purple", "English too, its shape and color")
	panel.queue_free()
	await process_frame
	TProjectService.delete_dir(project)
