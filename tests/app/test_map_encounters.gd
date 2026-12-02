extends TTest

const CHECK_MAP: String = "res://tests/fixtures/pokebw2_maps/maps/zz_encounters_check.tscn"
const CHECK_TABLE_DIR: String = "res://assets/encounters"


func run() -> void:
	var project: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/map_encounters")
	TProjectService.delete_dir(project)
	for folder: String in ["maps", "assets/encounters"]:
		var source: String = ProjectSettings.globalize_path("res://templates/pokebw2").path_join(folder)
		DirAccess.make_dir_recursive_absolute(project.path_join(folder))
		for file: String in DirAccess.get_files_at(source):
			if not file.ends_with(".import"):
				DirAccess.copy_absolute(source.path_join(file), project.path_join(folder).path_join(file))
	_test_existing_table(project)
	_test_plain_properties(project)
	await _test_panel(project)
	TProjectService.delete_dir(project)


func _test_existing_table(project: String) -> void:
	var map: TEditorMap = TEditorMap.load_from(project, "res://maps/route_102.tscn")
	var data: TMapEncounters = TMapEncounters.new(project, map)
	check_eq(data.table_id(), "route_102", "table: the map names its table")
	var table: TBw2EncounterTable = data.load_table("route_102")
	check(table != null and table.grass.size() == 12 and table.grass[0].species == "Poochyena", "table: read from the project")
	table.grass[0].species = "Pikachu"
	table.grass[0].min_level = 4
	check_eq(data.save_table("route_102", table), OK, "table: written")
	var again: TBw2EncounterTable = data.load_table("route_102")
	check(again.grass[0].species == "Pikachu" and again.grass[0].min_level == 4 and again.surf.size() == table.surf.size(), "table: read back with the change and the rest")
	var summer: TBw2EncounterTable = data.create_table(1, again)
	check(summer != null and data.table_id(1) == "route_102_summer" and FileAccess.file_exists(data.table_file("route_102_summer")), "seasons: a season gets its own table, a copy")
	check(data.used_table_id(0) == "route_102" and data.used_table_id(1) == "route_102_summer", "seasons: the others still use the whole year's")
	var reloaded: TEditorMap = TEditorMap.load_from(project, "res://maps/route_102.tscn")
	var reread: TMapEncounters = TMapEncounters.new(project, reloaded)
	check(reread.table_id() == "route_102" and reread.table_id(1) == "route_102_summer" and reread.table_id(2).is_empty(), "seasons: written to the map file")
	_check_godot_loads(project, "res://maps/route_102.tscn", "route_102", "route_102_summer")


func _test_plain_properties(project: String) -> void:
	var map: TEditorMap = TEditorMap.load_from(project, "res://maps/petalburg_city.tscn")
	var data: TMapEncounters = TMapEncounters.new(project, map)
	check(data.properties() != null and data.table_id().is_empty(), "plain: a town with rpg properties and no table")
	var table: TBw2EncounterTable = data.create_table(TMapEncounters.ALL_YEAR)
	table.grass_rate = 5
	table.grass.append(TBw2EncounterSlot.make("Marill", 3, 5))
	data.save_table(data.table_id(), table)
	check_eq(data.table_id(), "petalburg_city", "plain: the new table is named after the map")
	var text: String = FileAccess.get_file_as_string(project.path_join("maps/petalburg_city.tscn"))
	check(text.contains("t_bw2_map_properties.gd") and text.contains("encounter_table = &\"petalburg_city\""), "plain: the properties become the Pokémon ones")
	_check_godot_loads(project, "res://maps/petalburg_city.tscn", "petalburg_city", "")


## Godot loads a copy of the saved map (inside Tessera, where its script paths resolve) with the
## table names, and the saved tables.
func _check_godot_loads(project: String, map_path: String, year: String, summer: String) -> void:
	var copy: String = ProjectSettings.globalize_path(CHECK_MAP)
	var text: String = FileAccess.get_file_as_string(TGodotText.project_file(project, map_path))
	text = text.replace("\"res://tilesets/", "\"res://tests/fixtures/pokebw2_maps/tilesets/").replace("\"res://maps/", "\"res://tests/fixtures/pokebw2_maps/maps/").replace("\"res://assets/", "\"res://templates/pokebw2/assets/")
	var out: FileAccess = FileAccess.open(copy, FileAccess.WRITE)
	out.store_string(text)
	out.close()
	var scene: PackedScene = ResourceLoader.load(CHECK_MAP, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var map: TesseraMap = scene.instantiate() as TesseraMap if scene != null else null
	var properties: TBw2MapProperties = map.properties as TBw2MapProperties if map != null else null
	check(properties != null and String(properties.encounter_table) == year, "godot: %s loads with its table" % map_path.get_file())
	if properties != null and not summer.is_empty():
		check(properties.season_encounter_tables.size() == 4 and String(properties.season_encounter_tables[1]) == summer, "godot: and its summer table")
	var table: TBw2EncounterTable = ResourceLoader.load(project.path_join("assets/encounters/%s.tres" % year), "", ResourceLoader.CACHE_MODE_IGNORE) as TBw2EncounterTable
	check(table != null and not table.grass.is_empty(), "godot: the table loads")
	if map != null:
		map.free()
	DirAccess.remove_absolute(copy)


func _test_panel(project: String) -> void:
	var map: TEditorMap = TEditorMap.load_from(project, "res://maps/route_104.tscn")
	var panel: TEncountersPanel = TEncountersPanel.new(project, map)
	root.add_child(panel)
	await _frames(2)
	check_eq(panel.table_id, "route_104", "panel: shows the map's table")
	check(panel.kinds != null and panel.kinds.item_count == 10, "panel: every kind of encounter to pick")
	panel.show_kind(TBw2EncounterTable.SURF)
	await _frames(1)
	var rows: int = 0
	for label: Node in panel.find_children("*", "Label", true, false):
		if label.is_in_group(TEncountersPanel.ODDS_GROUP):
			rows += 1
	check_eq(rows, 5, "panel: Surf has 5 slots with their chance")
	panel.set_species(4, "Wingull")
	panel.set_levels(4, 10, 20)
	var saved: TBw2EncounterTable = TMapEncounters.new(project, map).load_table("route_104")
	check(saved.surf.size() == 5 and saved.surf[4].species == "Wingull" and saved.surf[4].max_level == 20, "panel: a species and its levels are written")
	check(panel.species_names().has("Zorua") and not panel.species_names().has("Zorua-Hisui") and not panel.species_names().has("Charizard-Mega-X"),
		"panel: the species picker lists each species once")
	panel.set_species(3, "Zorua")
	await _frames(1)
	var form_picker: OptionButton = panel.find_child("FormPicker", true, false) as OptionButton
	check(form_picker != null and form_picker.item_count == 3 and form_picker.selected == 0, "panel: Zorua's slot picks a form: Normal, Hisui, Random")
	panel.set_form(3, "Zorua-Hisui")
	await _frames(1)
	saved = TMapEncounters.new(project, map).load_table("route_104")
	check(saved.surf[3].species == "Zorua-Hisui" and saved.surf[3].form == 0, "panel: Zorua of Hisui written to the slot")
	var shown_texts: PackedStringArray = PackedStringArray()
	for button: Node in panel.find_children("*", "Button", true, false):
		shown_texts.append((button as Button).text)
	check(shown_texts.has("Zorua") and not shown_texts.has("Zorua-Hisui"), "panel: the slot's button shows the species, the form its own picker")
	form_picker = panel.find_child("FormPicker", true, false) as OptionButton
	check(form_picker != null and form_picker.selected == 1, "panel: the picker shows Hisui")
	panel.set_form(3, TEncountersPanel.RANDOM_FORM)
	saved = TMapEncounters.new(project, map).load_table("route_104")
	check(saved.surf[3].species == "Zorua" and saved.surf[3].form == TBw2EncounterSlot.FORM_RANDOM, "panel: a random form")
	var charizard: PackedStringArray = PackedStringArray()
	for form: Dictionary in panel.wild_forms("Charizard"):
		charizard.append(str(form["name"]))
	check_eq(charizard, PackedStringArray(["Charizard"]), "panel: Charizard's Megas and Gigantamax are not wild forms")
	var basculin: int = panel.wild_forms("Basculin").size()
	check(basculin == 3 and panel.wild_forms("Deerling").size() == 4, "panel: Basculin's three stripes, Deerling's four seasons (%d)" % basculin)
	panel.set_rate(7)
	check_eq(TMapEncounters.new(project, map).load_table("route_104").surf_rate, 7, "panel: the rate is written")
	check(panel.project_tables().has("route_104") and panel.project_tables().size() > 1, "panel: the project's tables for Import and Preset")
	var labels: PackedStringArray = PackedStringArray()
	for item: int in panel.kinds.item_count:
		labels.append(panel.kinds.get_item_text(item))
	check(labels[3].ends_with("(5)") and labels[0].ends_with(")"), "panel: the method picker shows every kind with its filled slots (%s)" % ", ".join(labels))
	panel.show_kind(TBw2EncounterTable.OLD_ROD)
	await _frames(1)
	check(panel.rate == null or not is_instance_valid(panel.rate) or not panel.rate.is_inside_tree(), "panel: Emerald's rods have no rate")
	var picker: TSpeciesPicker = TSpeciesPicker.new(project)
	root.add_child(picker)
	picker.search.text = "pika"
	picker.refresh()
	check(picker.shown.has("Pikachu") and not picker.shown.has("Bulbasaur") and picker.shown[0].is_empty(), "picker: finds species, the first row empties")
	var picked: PackedStringArray = PackedStringArray()
	picker.chosen.connect(func(species_name: String) -> void: picked.append(species_name))
	picker.popup()
	for wheel: int in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
		picker.list.item_clicked.emit(1, Vector2.ZERO, wheel)
	check(picked.is_empty() and picker.visible, "picker: the mouse wheel scrolls, it neither picks nor closes")
	picker.list.item_clicked.emit(1, Vector2.ZERO, MOUSE_BUTTON_LEFT)
	check(picked == PackedStringArray([picker.shown[1]]) and not picker.visible, "picker: a left click picks and closes")
	picker.queue_free()
	panel.queue_free()
	await _frames(1)


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame
