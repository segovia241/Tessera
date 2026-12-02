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
	panel.show_species("Zoroark")
	await _frames(2)
	var zoroark_forms: PackedStringArray = PackedStringArray()
	for form: Variant in panel.forms_of("Zoroark"):
		zoroark_forms.append(str((form as Dictionary)["name"]))
	check_eq(zoroark_forms, PackedStringArray(["Zoroark", "Zoroark-Hisui"]), "Zoroark's forms: itself and Zoroark of Hisui")
	var picker: OptionButton = panel.find_child("FormPicker", true, false) as OptionButton
	check(picker != null and picker.item_count == 2 and picker.selected == 0, "the header has a form picker on Normal")
	if picker != null:
		picker.select(1)
		picker.item_selected.emit(1)
	await _frames(2)
	check_eq(panel.species_name, "Zoroark-Hisui", "picking Hisui shows Zoroark of Hisui")
	check(panel.list.is_selected(panel._listed.find("Zoroark")), "the list keeps Zoroark selected")
	check_eq(TSpeciesFiles.value(project, "Zoroark-Hisui", "types"), ["Normal", "Ghost"], "its own types")
	check_eq(int((TSpeciesFiles.value(project, "Zoroark-Hisui", "base_stats") as Dictionary)["spa"]), 125, "its own stats")
	picker = panel.find_child("FormPicker", true, false) as OptionButton
	check(picker != null and picker.selected == 1, "the picker shows the form")
	panel.set_field("base_stats", {"spa": 130})
	check(TSpeciesFiles.read(project, "Zoroark-Hisui").has("base_stats") and TSpeciesFiles.read(project, "Zoroark").is_empty(), "a change is written to the form, not the species")
	panel.restore_original()
	check(not TSpeciesFiles.inherits_learnset(project, "Zoroark-Hisui") and not TSpeciesFiles.is_battle_only(project, "Zoroark-Hisui"), "Zoroark of Hisui learns its own moves, out of battle")
	check(TSpeciesFiles.is_battle_only(project, "Charizard-Mega-X") and TSpeciesFiles.is_battle_only(project, "Necrozma-Ultra") and TSpeciesFiles.is_battle_only(project, "Charizard-Gmax"), "Megas, Ultra Burst and Gigantamax only in battle")
	check(TSpeciesFiles.inherits_learnset(project, "Arceus-Bug") and not TSpeciesFiles.is_battle_only(project, "Arceus-Bug"), "Arceus' forms learn Arceus' moves")
	panel.show_species("Charizard-Mega-X")
	panel.show_page(TCreaturesPanel.PAGE_MOVES)
	await _frames(2)
	check(_has_text(panel, "APP_CREATURES_MOVES_BATTLE_FORM") or _has_text(panel, "only in battle") or _has_text(panel, "solo de combate"), "a Mega's Moves page sends to its species")
	panel.show_species("Arceus-Bug")
	await _frames(2)
	check(_has_text(panel, "Arceus"), "an inherited list says whose it is")
	panel.show_page(TCreaturesPanel.PAGE_BATTLE)
	panel.show_species("Kyurem")
	check_eq(panel.forms_of("Kyurem").size(), 3, "Kyurem's forms: Black and White")
	panel.show_species("Pikachu")
	panel.show_page(TCreaturesPanel.PAGE_EVOLUTION)
	await _frames(2)
	check_eq(str(TSpeciesFiles.value(project, "Raichu-Alola", "evo_region")), "Alola", "Raichu of Alola evolves only in Alola (Tessera)")
	check_eq(str(TSpeciesFiles.value(project, "Raichu", "evo_region")), "", "Raichu in any region")
	var pickers: Array[OptionButton] = _region_pickers(panel)
	check(pickers.size() == 2 and pickers[0].selected == 0
		and pickers[1].get_item_text(pickers[1].selected).contains("Alola"), "the Evolution page shows where each evolves")
	pickers[1].select(2)
	pickers[1].item_selected.emit(2)
	check_eq(str(TSpeciesFiles.read(project, "Raichu-Alola").get("evo_region", "")), "Galar", "choosing Galar writes it to the project")
	panel.show_page(TCreaturesPanel.PAGE_EVOLUTION)
	await _frames(2)
	pickers = _region_pickers(panel)
	check(pickers.size() == 2 and pickers[1].get_item_text(pickers[1].selected).contains("Galar"), "and the page shows it")
	TSpeciesFiles.restore(project, "Raichu-Alola", PackedStringArray(["evo_region"]))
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
	check(panel.forms_of("Kyurem").any(func(form: Dictionary) -> bool: return form["name"] == "Kyurem-Mega"), "the project's Kyurem-Mega is among Kyurem's forms")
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
	panel.show_species("Zoroark-Hisui")
	panel.show_page(TCreaturesPanel.PAGE_DEX)
	await _frames(2)
	check(panel.dex_language != null and panel.dex_language.codes.size() >= 1, "Pokédex page: the game's languages to write in")
	panel.dex_category.text = "Baneful Fox"
	panel.dex_text.text = "Hisui's Zoroark."
	panel.dex_height.value = 1.6
	panel.save_dex()
	var art: TSpeciesArt = panel.art_of_shown()
	var entry: Dictionary = art.dex_entry()
	check(entry.get("source") == "project" and (entry["category"] as Dictionary).get(panel.dex_shown_language) == "Baneful Fox"
		and (entry["text"] as Dictionary).get(panel.dex_shown_language) == "Hisui's Zoroark.", "the form's entry written in the language shown")
	panel.show_page(TCreaturesPanel.PAGE_MAP)
	await _frames(2)
	check_eq(panel.map_pickers.size(), 3, "On the map page: locomotion, behavior, sleeps")
	panel.set_profile("behavior", 2)
	check_eq(str(panel.art_of_shown().profile().get("behavior", "")), TBw2WildProfile.BEHAVIOR_NAMES[1], "a map choice written for the form")
	panel.set_profile("behavior", 0)
	check(panel.art_of_shown().profile().is_empty(), "Auto takes it out")
	panel.show_page(TCreaturesPanel.PAGE_GRAPHICS)
	await _frames(3)
	check(panel.graphics != null and not panel.graphics.page_tabs.visible, "Graphics has only the graphics now")
	panel.show_page(TCreaturesPanel.PAGE_BATTLE)
	panel.restore_original()
	panel.queue_free()
	await _frames(2)
	TProjectService.delete_dir(project)


func _region_pickers(under: Node) -> Array[OptionButton]:
	var out: Array[OptionButton] = []
	for node: Node in under.find_children("*", "OptionButton", true, false):
		if (node as OptionButton).tooltip_text == "APP_CREATURES_EVO_REGION_HINT":
			out.append(node as OptionButton)
	return out


func _has_text(under: Node, text: String) -> bool:
	for node: Node in under.find_children("*", "", true, false):
		if (node is Label and (node as Label).text.contains(text)) or (node is Button and (node as Button).text.contains(text)):
			return true
	return false


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame
