extends TTest
## The species sheet's Mega and Fusion pages (`TCreaturesPanel`, `TSpeciesFiles`): Tessera's Megas and
## a Mega of the project's own (Kyurem-Mega with the Charizardite X), a stone changed and given back,
## Tessera's fusions (Kyurem, Necrozma, Calyrex), one added and removed, and a fused form's page.

var project: String = ""


func run() -> void:
	project = OS.get_environment("HOME").path_join(".cache/tessera_tests/creatures_forms")
	TProjectService.delete_dir(project)
	DirAccess.make_dir_recursive_absolute(project)
	var panel: TCreaturesPanel = TCreaturesPanel.new(project)
	root.add_child(panel)
	panel.show_species("Charizard")
	panel.show_page(TCreaturesPanel.PAGE_MEGA)
	await _frames(2)
	var megas: Array[Dictionary] = TSpeciesFiles.megas_of(project, "Charizard")
	check_eq(megas.size(), 2, "Charizard: Tessera's two Megas")
	check(megas[0]["item"] == "Charizardite X" and not bool(megas[0]["own"]), "with their stones")
	check(_has_text(panel, "Charizard-Mega-X") and _has_text(panel, "Charizardite X"), "the Mega page lists them")
	panel.set_mega_item("Charizard-Mega-X", "Venusaurite")
	check_eq(str(TSpeciesFiles.read(project, "Charizard-Mega-X").get("required_item", "")), "Venusaurite", "another stone written to the project")
	panel.set_mega_item("Charizard-Mega-X", "Charizardite X")
	check(not TSpeciesFiles.read(project, "Charizard-Mega-X").has("required_item"), "Tessera's stone again removes the change")
	panel.show_species("Kyurem")
	await _frames(2)
	check(TSpeciesFiles.megas_of(project, "Kyurem").is_empty() and _has_text(panel, "APP_CREATURES_NO_MEGAS"), "Kyurem has no Mega")
	check_eq(panel.add_mega("Mega", "Charizardite X"), "Kyurem-Mega", "Add Mega: Kyurem-Mega with the Charizardite X")
	check_eq(panel.add_mega("Mega", "Charizardite X"), "", "the same name again is refused")
	var made: Dictionary = TSpeciesFiles.read(project, "Kyurem-Mega")
	var raw: Dictionary = made.get("showdown", {}) as Dictionary
	check(bool(made.get("new", false)) and raw.get("baseSpecies") == "Kyurem" and raw.get("forme") == "Mega" and raw.get("requiredItem") == "Charizardite X",
		"its file: a form of Kyurem, Mega, with the stone")
	check(raw.get("types") == ["Dragon", "Ice"] and int((raw.get("baseStats", {}) as Dictionary).get("hp", 0)) == 125, "starting with Kyurem's types and stats")
	megas = TSpeciesFiles.megas_of(project, "Kyurem")
	check(megas.size() == 1 and bool(megas[0]["own"]) and megas[0]["item"] == "Charizardite X", "listed as the project's own")
	panel.show_page(TCreaturesPanel.PAGE_MEGA)
	await _frames(2)
	check(_has_text(panel, "Kyurem-Mega") and _has_text(panel, "APP_CREATURES_MARK_PROJECT"), "shown on Kyurem's Mega page")
	panel.show_species("Kyurem-Mega")
	await _frames(2)
	check(TSpeciesFiles.is_mega(project, "Kyurem-Mega") and _has_text(panel, "APP_CREATURES_MEGA_FORM"), "the form's own Mega page: its stone")
	panel.set_mega_item("Kyurem-Mega", "Abomasite")
	check_eq(TSpeciesFiles.mega_item(project, "Kyurem-Mega"), "Abomasite", "the project's Mega given another stone")
	panel.show_species("Kyurem")
	panel.show_page(TCreaturesPanel.PAGE_FUSION)
	await _frames(2)
	var fusions: Array[Dictionary] = panel.fusions()
	check_eq(fusions.size(), 2, "Kyurem: Tessera's two fusions")
	check(fusions[1]["partner"] == "Zekrom" and fusions[1]["item"] == "DNA Splicers" and fusions[1]["result"] == "Kyurem-Black", "with Zekrom by the DNA Splicers into Kyurem-Black")
	check(_has_text(panel, "Freeze Shock"), "and the moves that change shown")
	check_eq(TSpeciesFiles.fusions_of(project, "Necrozma").size(), 2, "Necrozma's two (Solgaleo, Lunala)")
	check_eq(TSpeciesFiles.fusions_of(project, "Calyrex").size(), 2, "Calyrex's two (Glastrier, Spectrier)")
	panel.add_fusion("Groudon", "DNA Splicers", "Kyurem-White")
	check_eq(panel.fusions().size(), 3, "a fusion added")
	check_eq((TSpeciesFiles.read(project, "Kyurem").get("fusions", []) as Array).size(), 3, "the whole list written to the project")
	panel.set_fusion_field(2, "partner", "Kyogre")
	check_eq(str(panel.fusions()[2]["partner"]), "Kyogre", "its partner changed")
	panel.remove_fusion(2)
	check_eq(panel.fusions().size(), 2, "and removed")
	var from: Dictionary = TSpeciesFiles.fused_from(project, "Kyurem-Black")
	check(from.get("base") == "Kyurem" and from.get("partner") == "Zekrom", "Kyurem-Black is the fusion of Kyurem and Zekrom")
	panel.show_species("Necrozma-Dusk-Mane")
	await _frames(2)
	check(_has_text(panel, "APP_CREATURES_FUSED_FORM"), "a fused form's Fusion page says what it comes from")
	panel.restore_original()
	panel.queue_free()
	await _frames(2)
	TProjectService.delete_dir(project)


func _has_text(under: Node, text: String) -> bool:
	for node: Node in under.find_children("*", "", true, false):
		if (node is Label and (node as Label).text.contains(text)) or (node is Button and (node as Button).text.contains(text)):
			return true
	return false


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame
