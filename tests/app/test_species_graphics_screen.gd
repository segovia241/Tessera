extends TTest

const FIXTURES: String = "res://tests/fixtures/species_art"

var base_dir: String = ""
var project_dir: String = ""
var app: TesseraApp = null


func run() -> void:
	base_dir = OS.get_environment("HOME").path_join(".cache/tessera_tests/species_graphics")
	project_dir = base_dir.path_join("project")
	TProjectService.delete_dir(base_dir)
	DirAccess.make_dir_recursive_absolute(project_dir)
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	root.add_child(viewport)
	app = (load("res://app/main.tscn") as PackedScene).instantiate() as TesseraApp
	app.registry_path = base_dir.path_join("projects.json")
	app.settings_path = base_dir.path_join("settings.cfg")
	app.locale_path = base_dir.path_join("locale.cfg")
	app.projects_dir = base_dir.path_join("projects")
	app.exports_dir = base_dir.path_join("exports")
	app.manage_window = false
	viewport.add_child(app)
	await _frames(3)
	await _test_tab()
	await _test_screen()
	viewport.queue_free()
	await _frames(2)
	TProjectService.delete_dir(base_dir)


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame


func _fixture(file: String) -> String:
	return ProjectSettings.globalize_path(FIXTURES.path_join(file))


func _test_tab() -> void:
	DirAccess.make_dir_recursive_absolute(project_dir.path_join("addons/tessera_pokebw2"))
	var editor: TEditorScreen = TEditorScreen.new(app, {"name": "Test", "path": project_dir})
	app.push_screen(editor)
	await _frames(3)
	check(not editor.show_tab_id(&"species_art"), "species graphics is no longer a tab of its own")
	check(editor.show_tab_id(&"creatures") and editor.shown_module == &"creatures", "the Creatures module opens")
	await _frames(2)
	var panels: Array[Node] = editor.find_children("*", "TCreaturesPanel", true, false)
	var panel: TCreaturesPanel = panels[0] as TCreaturesPanel if not panels.is_empty() else null
	check(panel != null, "with the species sheet")
	if panel != null:
		panel.show_species("Charizard")
		panel.show_page(TCreaturesPanel.PAGE_GRAPHICS)
		await _frames(3)
		var graphics: TSpeciesGraphicsScreen = panel.graphics
		check(graphics != null and graphics.visible and graphics.embedded, "the sheet's Graphics page is the species graphics editor")
		if graphics != null:
			check_eq(graphics.art.species, "Charizard", "on the species the sheet shows")
			check(not graphics.species_list.get_parent().get_parent().get_parent().visible and not graphics.title_label.visible, "without a list or a title of its own")
			check_eq(graphics.form_picker.item_count, 4, "with its forms")
			panel.show_species("Pikachu")
			await _frames(3)
			check(graphics.visible and graphics.art.species == "Pikachu", "choosing another species keeps the page and follows it")
			panel.show_page(TCreaturesPanel.PAGE_MOVES)
			await _frames(3)
			check(not graphics.visible, "another page hides it")
			panel.show_page(TCreaturesPanel.PAGE_GRAPHICS)
			await _frames(3)
			check_eq(graphics.choose_file(TSpeciesArt.Slot.ICON, _fixture("icon.png")), "", "a change on the page waits for Save")
			check(graphics.has_changes() and not FileAccess.file_exists(project_dir.path_join(TSpeciesArt.ICON_DIR).path_join("pikachu.png")), "nothing written yet")
	app.pop_screen()
	await _frames(3)
	check(FileAccess.file_exists(project_dir.path_join(TSpeciesArt.ICON_DIR).path_join("pikachu.png")), "closing the module saves what was pending")
	TProjectService.delete_dir(project_dir.path_join(TSpeciesArt.ICON_DIR))


func _test_screen() -> void:
	var screen: TSpeciesGraphicsScreen = TSpeciesGraphicsScreen.new(app, project_dir)
	app.push_screen(screen)
	await _frames(3)
	check(screen.empty_state.visible and not screen.editor_column.visible, "before a species: the empty state")
	check(screen.species_list.item_count >= 1000, "every species is listed")
	var waited: int = 0
	while screen._icon_rows_left > 0 and waited < 200:
		await _frames(1)
		waited += 1
	var pikachu_row: int = -1
	for row: int in screen.species_list.item_count:
		if screen.species_list.get_item_text(row).contains("Pikachu") and pikachu_row < 0:
			pikachu_row = row
	check(screen._icon_rows_left == 0 and pikachu_row >= 0 and screen.species_list.get_item_icon(pikachu_row) != null, "the list fills its icons over a few frames")
	check_eq(screen.species_list.get_item_icon(pikachu_row).get_size() if pikachu_row >= 0 and screen.species_list.get_item_icon(pikachu_row) != null else Vector2.ZERO, Vector2(32, 32), "a list icon is the first frame at B2W2's 32 px")
	screen.search.text = "pika"
	screen._filter("pika")
	check(screen.species_list.item_count >= 1 and screen.species_list.get_item_text(0).contains("Pikachu"), "search by name")
	screen._filter("6")
	check(screen.species_list.get_item_text(0).contains("Charizard"), "search by number")
	screen._choose_row(0)
	await _frames(2)
	check_eq(screen.title_label.text, "Charizard", "choosing a row shows the species")
	check_eq(screen.form_picker.item_count, 4, "its four forms")
	check(screen.cards[0].preview.has_art(), "Tessera's front sprite is shown by default (its icon and footprint ship only for the test species)")
	check(screen.cards[0].preview.sheet != null and screen.cards[0].preview.sheet.animated, "the front sprite plays its timeline")
	screen.form_picker.select(1)
	screen._choose_form(1)
	check_eq(screen.art.species, "Charizard-Mega-X", "picking a form")
	check(screen.sex_tabs.visible, "a species with sexes shows male / female")
	check(screen.select_species("Magnemite") and not screen.sex_tabs.visible, "a genderless species hides it")
	check(screen.select_species("Pikachu"), "select by name")
	screen.shiny_toggle.button_pressed = true
	await _frames(1)
	check(screen.shiny, "the shiny toggle")
	check_eq(screen.choose_file(TSpeciesArt.Slot.FRONT, _fixture("anim.gif")), "", "a GIF for the front sprite")
	check(screen.cards[0].preview.sheet != null and screen.cards[0].preview.sheet.frames == 3, "the preview plays the GIF's frames")
	check(not screen.cards[0].sheet_box.visible, "a GIF needs no frame size")
	check_eq(screen.choose_file(TSpeciesArt.Slot.BACK, _fixture("sheet_3_of_4.png")), "", "a sprite sheet for the back sprite")
	check(screen.cards[1].sheet_box.visible and int(screen.cards[1].frame_width.value) == 32, "a sheet shows its frame size to adjust (square guess)")
	screen.cards[1].frame_width.value = 40
	screen.cards[1].frame_height.value = 32
	screen._reslice(TSpeciesArt.Slot.BACK)
	check(screen.cards[1].preview.sheet.frames == 3, "cutting again with 40x32 gives three frames")
	check_eq(screen.choose_file(TSpeciesArt.Slot.OVERWORLD, _fixture("single.png")), "APP_SPECIES_ART_ERROR_OVERWORLD", "a wrong overworld file is refused with a reason")
	check_eq(screen.choose_file(TSpeciesArt.Slot.OVERWORLD, _fixture("overworld_strip.png")), "", "an overworld strip")
	check_eq(screen.choose_file(TSpeciesArt.Slot.ICON, _fixture("icon.png")), "", "an icon")
	screen.shiny_toggle.button_pressed = false
	check_eq(screen.choose_file(TSpeciesArt.Slot.ICON, _fixture("icon.png")), "", "an icon for the normal Pikachu too")
	screen.shiny_toggle.button_pressed = true
	check_eq(screen.choose_cry(_fixture("cry.wav")), "", "a cry")
	check(screen.has_changes() and not screen.save_button.disabled, "changes wait for Save")
	check_eq(screen.save(), 0, "save")
	var art: TSpeciesArt = TSpeciesArt.new(project_dir, "Pikachu")
	for slot: TSpeciesArt.Slot in [TSpeciesArt.Slot.FRONT, TSpeciesArt.Slot.BACK, TSpeciesArt.Slot.ICON, TSpeciesArt.Slot.OVERWORLD]:
		check(FileAccess.file_exists(art.project_path(slot, true, false)), "saved where the game reads it: %s" % art.relative_path(slot, true, false))
	check(FileAccess.file_exists(art.meta_project_path(TSpeciesArt.Slot.FRONT)) and FileAccess.file_exists(art.meta_project_path(TSpeciesArt.Slot.BACK)), "front.json and back.json written")
	check(not FileAccess.file_exists(project_dir.path_join("assets/pokemon/overworld/pikachu/overworld.json")), "the overworld needs no timeline")
	check_eq(art.existing_cry().get_file(), "pikachu.wav", "the cry is in the project")
	check(not screen.has_changes() and screen.save_button.disabled, "nothing left to save")
	screen._filter("pikachu")
	waited = 0
	while screen._icon_rows_left > 0 and waited < 200:
		await _frames(1)
		waited += 1
	var shown_icon: Image = screen.species_list.get_item_icon(0).get_image()
	check(shown_icon.get_pixel(16, 16).is_equal_approx(Color8(250, 220, 0)), "the list shows the icon just saved")
	check(screen.cards[0].status.tooltip_text.contains("assets/bw2/pokemon/animated/pikachu/front_shiny.png"), "the card says where it is")
	screen._remove_slot(TSpeciesArt.Slot.ICON)
	check(screen.has_changes(), "removing waits for Save too")
	screen.discard()
	check(FileAccess.file_exists(art.project_path(TSpeciesArt.Slot.ICON, true, false)), "discard keeps the file")
	screen._remove_slot(TSpeciesArt.Slot.ICON)
	screen.save()
	check(not FileAccess.file_exists(art.project_path(TSpeciesArt.Slot.ICON, true, false)), "remove + save deletes it")
	check_eq(screen.cards[2].preview.has_art(), true, "and the card goes back to Tessera's icon")
	var footprint: int = -1
	for i: int in screen.cards.size():
		if screen.cards[i].slot == TSpeciesArt.Slot.FOOTPRINT:
			footprint = i
	check(screen.cards.size() == 7 and footprint >= 0 and screen.cards[footprint].preview.native_scale == 2, "the footprint card, at 2x")
	screen.select_species("Pikachu")
	check(screen.cards[footprint].preview.has_art(), "Pikachu's footprint from Tessera")
	screen.select_species("Charizard")
	screen.show_page(2)
	await _frames(2)
	check(screen.map_page.visible and screen.map_locomotion.get_item_text(0).contains(tr("APP_SPECIES_ART_MOVE_FLY")), "map page: Auto names what the data gives (Charizard flies)")
	screen.map_behavior.select(2)
	screen.map_behavior.item_selected.emit(2)
	screen.map_sleeps.select(2)
	screen.map_sleeps.item_selected.emit(2)
	check(screen.has_changes(), "map page: a choice waits to be saved")
	screen.save()
	var profiles: Variant = JSON.parse_string(FileAccess.get_file_as_string(project_dir.path_join("data/overworld_profiles.json")))
	check(profiles is Dictionary and (profiles as Dictionary).get("charizard", {}).get("behavior") == "flee" and (profiles as Dictionary).get("charizard", {}).get("sleeps") == false, "map page: written to data/overworld_profiles.json")
	screen.map_behavior.select(0)
	screen.map_behavior.item_selected.emit(0)
	screen.save()
	profiles = JSON.parse_string(FileAccess.get_file_as_string(project_dir.path_join("data/overworld_profiles.json")))
	check(not (profiles as Dictionary).get("charizard", {}).has("behavior"), "map page: Auto takes the choice out")
	screen.show_page(0)
	screen.show_page(1)
	check(screen.dex_page.visible and not screen.columns.visible, "the Pokédex page")
	screen.dex_language.selected = 1
	screen.language = "es"
	screen._refresh_dex()
	check_eq(screen.dex_category.text, "Pokémon Llama", "the official Spanish category")
	screen.dex_category.text = "Pokémon Dragón Llama"
	screen._dex_changed()
	check(screen.has_changes(), "a Pokédex change waits for Save")
	check_eq(screen.save(), 0, "save the Pokédex entry")
	var saved: Dictionary = TSpeciesArt.new(project_dir, "Charizard").dex_entry()
	check_eq((saved["category"] as Dictionary)["es"], "Pokémon Dragón Llama", "the entry is in the project")
	screen.show_page(0)
	app.pop_screen()
	await _frames(2)
