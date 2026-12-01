extends TTest
## The editor's Creatures module (`TCreaturesPanel`, `TSpeciesFiles`): a species' types, stats,
## abilities, B2W2 data, moves and evolutions changed are written only to the project's data/species/<id>.json, with
## only what differs; Tessera's own species stay as they were, and Restore original removes the file.


func run() -> void:
	var project: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/creatures_panel")
	TProjectService.delete_dir(project)
	DirAccess.make_dir_recursive_absolute(project)
	var tessera_dir: String = ProjectSettings.globalize_path(TSpeciesOverrides.DIR)
	var tessera_had: bool = DirAccess.dir_exists_absolute(tessera_dir)
	var original_hp: int = BattleDex.get_species("pikachu").base_stats["hp"]
	var panel: TCreaturesPanel = TCreaturesPanel.new(project)
	root.add_child(panel)
	await process_frame
	check(panel.list.item_count > 600 and panel.species_name == "Bulbasaur", "every species listed, the first shown (%d)" % panel.list.item_count)
	panel.search.text = "pikach"
	panel.refresh_list()
	check(panel.list.item_count >= 1, "searched by name")
	panel.show_species("Pikachu")
	check_eq(TSpeciesFiles.value(project, "Pikachu", "types"), ["Electric"], "Tessera's types before any change")
	panel.set_field("types", ["Electric", "Steel"])
	panel.set_field("base_stats", {"hp": 60, "atk": 55, "def": 40, "spa": 50, "spd": 50, "spe": 90})
	panel.set_field("catch_rate", 120)
	panel.set_field("abilities", {"0": "static", "H": "lightningrod"})
	var file: String = TSpeciesFiles.file(project, "Pikachu")
	var written: Dictionary = TSpeciesFiles.read(project, "Pikachu")
	check(FileAccess.file_exists(file) and file.begins_with(project), "written in the project's folder")
	check(written["types"] == ["Electric", "Steel"] and int((written["base_stats"] as Dictionary)["hp"]) == 60 and int(written["catch_rate"]) == 120,
		"the changed fields written")
	check(not written.has("growth") and not written.has("egg_groups"), "only what changed")
	check_eq(BattleDex.get_species("pikachu").base_stats["hp"], original_hp, "Tessera's Pikachu unchanged")
	check(DirAccess.dir_exists_absolute(tessera_dir) == tessera_had, "nothing written into Tessera's own data")
	panel.show_species("Pikachu")
	check(panel.list.get_item_text(panel.list.get_selected_items()[0]).ends_with("•"), "the changed species marked on the list")
	panel.restore_original()
	check(not FileAccess.file_exists(file), "Restore original removes the project's file")
	check_eq(TSpeciesFiles.value(project, "Pikachu", "catch_rate"), 190, "and the values are Tessera's again")
	_test_moves_and_evolution(project, panel)
	_test_new_species(project, panel)
	for i: int in 3:
		await process_frame
	panel.queue_free()
	TProjectService.delete_dir(project)


func _test_moves_and_evolution(project: String, panel: TCreaturesPanel) -> void:
	panel.show_species("Bulbasaur")
	panel.show_page(TCreaturesPanel.PAGE_MOVES)
	var original: Dictionary = panel.learnset()
	var levelup: Array = original["levelup"] as Array
	check(levelup.size() > 5 and (original["tm"] as Array).size() > 10, "Tessera's learnset shown (%d by level, %d TMs)" % [levelup.size(), (original["tm"] as Array).size()])
	check(not FileAccess.file_exists(TSpeciesFiles.file(project, "Bulbasaur")), "reading the learnset writes nothing")
	panel.add_move("levelup", "thunderbolt", 7)
	panel.set_levelup(levelup.size(), 60, "thunderbolt")
	panel.set_levelup(levelup.size(), 61, "thunderbolt")
	panel.add_move("tm", "icebeam")
	panel.remove_move("egg", 0)
	var written: Dictionary = TSpeciesFiles.read(project, "Bulbasaur")["learnset"] as Dictionary
	var last: Array = (written["levelup"] as Array)[levelup.size()] as Array
	check(int(last[0]) == 61 and str(last[1]) == "thunderbolt" and (written["levelup"] as Array).size() == levelup.size() + 1,
		"a level-up move added and its level changed twice, the same entry")
	check((written["tm"] as Array).has("icebeam") and (written["egg"] as Array).size() == (original["egg"] as Array).size() - 1, "a TM added, an egg move removed")
	var lists: Dictionary = TSpeciesOverrides.learnset_of(written)
	check(lists.has(&"thunderbolt") and Array(lists[&"thunderbolt"]).has("9L61"), "in the form the game reads (%s)" % [lists.get(&"thunderbolt")])
	panel.show_page(TCreaturesPanel.PAGE_EVOLUTION)
	check_eq(Array(panel.evolutions()), ["Ivysaur"], "Tessera's evolution shown")
	panel.add_evolution("Pikachu")
	check(TSpeciesFiles.read(project, "Bulbasaur")["evos"] == ["Ivysaur", "Pikachu"] and TSpeciesFiles.read(project, "Pikachu")["prevo"] == "Bulbasaur",
		"an evolution added: written on both species")
	panel.set_evolution_field("Pikachu", "evo_type", "useItem")
	panel.set_evolution_field("Pikachu", "evo_item", "thunderstone")
	var pikachu: Dictionary = TSpeciesFiles.read(project, "Pikachu")
	check(pikachu["evo_type"] == "useItem" and pikachu["evo_item"] == "thunderstone", "how it evolves written on the evolved one")
	panel.remove_evolution("Pikachu")
	check(TSpeciesFiles.read(project, "Bulbasaur")["evos"] == ["Ivysaur"] and TSpeciesFiles.value(project, "Pikachu", "prevo") == "Pichu"
		and TSpeciesFiles.value(project, "Pikachu", "evo_type") == "levelFriendship", "an added evolution removed: Pikachu evolves from Pichu again, as in Tessera")
	panel.remove_evolution("Ivysaur")
	check(TSpeciesFiles.read(project, "Bulbasaur")["evos"] == [] and str(TSpeciesFiles.read(project, "Ivysaur")["prevo"]).is_empty(), "Tessera's evolution removed: Ivysaur evolves from nothing")
	panel.show_species("Ivysaur")
	panel.restore_original()
	check_eq(Array(BattleDex.get_species("bulbasaur").evos), ["Ivysaur"], "Tessera's Bulbasaur unchanged")
	panel.show_species("Bulbasaur")
	panel.restore_original()
	panel.show_species("Pikachu")
	panel.restore_original()
	check(not FileAccess.file_exists(TSpeciesFiles.file(project, "Bulbasaur")) and not FileAccess.file_exists(TSpeciesFiles.file(project, "Pikachu"))
		and not FileAccess.file_exists(TSpeciesFiles.file(project, "Ivysaur")), "Restore original removes moves and evolutions too")


func _test_new_species(project: String, panel: TCreaturesPanel) -> void:
	var next: int = TSpeciesFiles.next_number(project)
	check(next > 1000, "the next free number is after Tessera's (%d)" % next)
	check_eq(TSpeciesFiles.name_problem(project, "Pikachu"), "APP_CREATURES_NEW_NAME_TAKEN", "a name Tessera has is refused")
	check_eq(panel.new_species("  ", next), "", "an empty name is refused")
	var made: String = panel.new_species("Voltmouse", next, "Pikachu")
	check(made == "Voltmouse" and panel.species_name == "Voltmouse" and TSpeciesFiles.is_new(project, "Voltmouse"), "a new species made and shown")
	var data: Dictionary = TSpeciesFiles.read(project, "Voltmouse")
	check(data["types"] == ["Electric"] and int((data["base_stats"] as Dictionary)["spe"]) == 90 and int(data["num"]) == next
		and not ((data["learnset"] as Dictionary)["levelup"] as Array).is_empty(), "with Pikachu's data, its name and number")
	check(data["evos"] == [] and str(data["prevo"]).is_empty(), "but not how Pikachu evolves")
	check(panel.list.get_item_text(panel.list.item_count - 1).contains("Voltmouse"), "listed after Tessera's species")
	var in_pickers: bool = false
	for entry: Variant in TSpeciesArt.species_index(project):
		in_pickers = in_pickers or (entry as Dictionary)["name"] == "Voltmouse"
	check(in_pickers, "in the species index the editor's pickers use")
	check_eq(panel.new_species("Voltmouse", next + 1), "", "a name the project has is refused")
	var empty: String = panel.new_species("Blankling", next + 1)
	check(TSpeciesFiles.value(project, empty, "types") == ["Normal"] and int((TSpeciesFiles.value(project, empty, "base_stats") as Dictionary)["hp"]) == 50,
		"one made from nothing: Normal, 50 in every stat")
	panel.set_field("base_stats", {"hp": 99, "atk": 50, "def": 50, "spa": 50, "spd": 50, "spe": 50})
	panel.show_page(TCreaturesPanel.PAGE_EVOLUTION)
	panel.add_evolution("Voltmouse")
	check(TSpeciesFiles.value(project, "Voltmouse", "prevo") == "Blankling", "one new species evolves into another")
	panel.show_species("Voltmouse")
	panel.delete_species()
	check(not FileAccess.file_exists(TSpeciesFiles.file(project, "Voltmouse")) and TSpeciesFiles.value(project, "Blankling", "evos") == [],
		"a species of the project deleted, and taken out of the evolutions")
	check(panel.number_of("Blankling") == next + 1 and int((TSpeciesFiles.value(project, "Blankling", "base_stats") as Dictionary)["hp"]) == 99, "the other kept")
	panel.show_species("Blankling")
	panel.delete_species()
