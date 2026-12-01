extends TTest
## The editor's Creatures module (`TCreaturesPanel`, `TSpeciesFiles`): a species' types, stats,
## abilities and B2W2 data changed are written only to the project's data/species/<id>.json, with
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
	panel.restore_battle()
	check(not FileAccess.file_exists(file), "Restore original removes the project's file")
	check_eq(TSpeciesFiles.value(project, "Pikachu", "catch_rate"), 190, "and the values are Tessera's again")
	panel.queue_free()
	TProjectService.delete_dir(project)
