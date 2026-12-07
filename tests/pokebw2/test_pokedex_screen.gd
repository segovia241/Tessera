extends TTest
## The Pokédex screen's data and the screen itself (`addons/tessera_pokebw2/pokedex/t_bw2_dex_list.gd`,
## `screens/pokedex/t_bw2_pokedex_screen.gd`): the National list (1025 species in order), the filters
## against the player's record, each species' state, the entries in English and Spanish; Kuronia's
## screen (`addons/tessera_kuronia/screens/pokedex/`, skipped without that folder) opened over a record
## with a caught, a seen and an unseen species: its rows, the entry's parts, scrolling, the filters,
## A asking for the details, X playing the cry, a never seen species' entry moved to the middle;
## Kuronia's DexNav screen over a table with grass, Surf and a rod: one section per kind present with its
## seen count, the list of a section, entering and going back, a search only for a seen species.

const DEXNAV_SCENE: String = "res://addons/tessera_kuronia/screens/dexnav/kuronia_dexnav_screen.tscn"
const KURONIA_SCENE: String = "res://addons/tessera_kuronia/screens/pokedex/kuronia_pokedex_screen.tscn"


func run() -> void:
	time_limit = 120.0
	TSave.directory = OS.get_environment("HOME").path_join(".cache/tessera_tests/pokedex_screen/saves")
	TGameBoot.ensure()
	TLocale.load_once()
	TranslationServer.set_locale("en")
	TSave.new_game()
	_test_national()
	_test_filters()
	_test_entries()
	await _test_screen()
	await _test_dexnav()
	TranslationServer.set_locale("en")
	TSave.new_game()


func _test_national() -> void:
	var national: Array[Dictionary] = TBw2DexList.national()
	check_eq(national.size(), 1025, "national: 1025 species")
	var in_order: bool = true
	var ids: Dictionary[String, bool] = {}
	for i: int in national.size():
		if int(national[i].get("num", 0)) != i + 1:
			in_order = false
		ids[str(national[i].get("id", ""))] = true
	check(in_order, "national: numbered 1 to 1025 in order")
	check_eq(ids.size(), 1025, "national: each id once")
	check(str(national[0].get("id", "")) == "bulbasaur" and str(national[494].get("name", "")) == "Snivy", "national: Bulbasaur first, Snivy 495")


func _test_filters() -> void:
	var dex: TBw2Pokedex = TBw2Pokedex.new()
	dex.set_species("Snivy", true)
	dex.set_species("Oshawott", false)
	dex.register_seen("Raichu-Alola", "F")
	var national: Array[Dictionary] = TBw2DexList.national()
	check_eq(TBw2DexList.filtered(national, dex, TBw2DexList.ALL).size(), 1025, "filters: All keeps every species")
	var seen: Array[Dictionary] = TBw2DexList.filtered(national, dex, TBw2DexList.SEEN)
	var seen_ids: PackedStringArray = PackedStringArray()
	for item: Dictionary in seen:
		seen_ids.append(str(item.get("id", "")))
	check_eq(seen_ids, PackedStringArray(["raichu", "snivy", "oshawott"]), "filters: Seen keeps the seen and caught, in order, a form as its species")
	var caught: Array[Dictionary] = TBw2DexList.filtered(national, dex, TBw2DexList.CAUGHT)
	check(caught.size() == 1 and str(caught[0].get("id", "")) == "snivy", "filters: Caught keeps the caught one")
	check_eq(TBw2DexList.filtered(national, dex, TBw2DexList.ALL, "sni").size(), 1, "filters: a query finds a seen name")
	check_eq(TBw2DexList.filtered(national, dex, TBw2DexList.ALL, "tepig").size(), 0, "filters: a query never finds an unseen name")
	check_eq(TBw2DexList.state_of(dex, "snivy"), TBw2DexList.STATE_CAUGHT, "state: caught")
	check_eq(TBw2DexList.state_of(dex, "oshawott"), TBw2DexList.STATE_SEEN, "state: seen")
	check_eq(TBw2DexList.state_of(dex, "tepig"), TBw2DexList.UNKNOWN, "state: never seen")


func _test_entries() -> void:
	var snivy: Dictionary = TBw2DexList.entry("snivy")
	check(not snivy.is_empty() and float(snivy.get("height", 0.0)) > 0.0 and float(snivy.get("weight", 0.0)) > 0.0, "entries: Snivy has its height and weight")
	TranslationServer.set_locale("es")
	var text_es: String = TBw2DexList.localized(snivy.get("text", ""))
	TranslationServer.set_locale("en")
	var text_en: String = TBw2DexList.localized(snivy.get("text", ""))
	check(not text_es.is_empty() and not text_en.is_empty() and text_es != text_en, "entries: Snivy's text in Spanish and English")
	check_eq(TBw2DexList.localized("plain"), "plain", "entries: a plain text stays")
	check(TBw2DexList.entry("nosuchspecies").is_empty(), "entries: none for an unknown id")


func _test_screen() -> void:
	if not ResourceLoader.exists(KURONIA_SCENE):
		return
	TSave.new_game()
	var dex: TBw2Pokedex = TBw2Pokedex.shared()
	dex.set_species("Bulbasaur", true)
	dex.set_species("Snivy", true)
	dex.set_species("Oshawott", false)
	var screen: TBw2PokedexScreen = (load(KURONIA_SCENE) as PackedScene).instantiate() as TBw2PokedexScreen
	TGameScreens.push(self, screen, &"pokedex")
	await process_frame
	check(screen.row_nodes.size() == screen.visible_rows and screen.rows.get_child_count() == screen.visible_rows, "screen: one row per row in view (%d)" % screen.row_nodes.size())
	check(screen.count_label.text == "Seen 3 / 1025 · Caught 2 / 1025", "screen: the counts (%s)" % screen.count_label.text)
	check(screen.row_nodes[0].name_label.text == "Bulbasaur" and screen.row_nodes[0].known_mark.visible, "screen: Bulbasaur caught in the first row")
	check(screen.row_nodes[1].unknown_mark.visible and not screen.row_nodes[1].picture.visible, "screen: Ivysaur never seen, no icon")
	check(screen.row_nodes[0].picture.icon_rect.material == null, "screen: a caught one keeps its colours")
	check(screen.caught_part.visible and screen.known_part.visible and screen.text_label.text.length() > 0, "screen: a caught species shows its whole entry")
	var home: Vector2 = screen.entry_part.position
	screen._action(&"move_down")
	check(screen.selected == 1 and screen.unknown_part.visible and not screen.known_part.visible, "screen: down selects Ivysaur, never seen")
	check(screen.entry_part.position == home + screen.unknown_entry_offset and screen.unknown_entry_offset != Vector2.ZERO, "screen: a never seen species' entry moves to the middle")
	screen.select(500)
	check(screen.seen_part.visible and not screen.caught_part.visible and screen.seen_only_part.visible and screen.entry_part.position == home, "screen: Oshawott seen, not caught, back in place")
	var seen_row: TBw2DexRow = screen.row_nodes[screen.selected - screen.first]
	check(seen_row.picture.icon_rect.material != null and seen_row.picture.icon_rect.material == seen_row.seen_icon_material, "screen: a seen species' icon is a light silhouette in the Pokédex too")
	check(screen.first > 0 and screen.more_above.visible, "screen: the rows scroll to the selected one")
	var asked: Array[String] = []
	screen.details_requested.connect(func(species_id: String) -> void: asked.append(species_id))
	var handled: bool = screen._action(&"interact")
	check(handled and asked.size() == 1 and asked[0] == "oshawott", "screen: A asks for the details of the selected one")
	check(screen.choose_sound != null and TAudio.last_ui() == screen.choose_sound, "screen: with the choose sound")
	check(screen._action(&"menu"), "screen: X plays the cry")
	screen._action(&"move_right")
	check(screen.filter == TBw2DexList.SEEN and screen.species.size() == 3, "screen: right shows the seen ones")
	check(screen.move_sound != null and TAudio.last_ui() == screen.move_sound, "screen: changing the filter sounds")
	screen.tab_buttons[0].pressed.emit()
	check(screen.filter == TBw2DexList.ALL and TAudio.last_ui() == screen.move_sound, "screen: touching a tab changes the filter, with its sound")
	screen.tab_buttons[1].pressed.emit()
	check(screen.close_sound != null and screen.close_sound.resource_path.ends_with("cancel1.ogg") and screen.move_sound.resource_path.ends_with("select1.ogg") and screen.choose_sound.resource_path.ends_with("decide1.ogg"), "screen: the Options screen's sounds")
	screen._action(&"move_right")
	check(screen.filter == TBw2DexList.CAUGHT and screen.species.size() == 2 and screen.row_nodes[1].name_label.text == "Snivy", "screen: right again the caught ones")
	TGameScreens.close_all()
	await process_frame


func _test_dexnav() -> void:
	if not ResourceLoader.exists(DEXNAV_SCENE):
		return
	TSave.new_game()
	var dex: TBw2Pokedex = TBw2Pokedex.shared()
	dex.set_species("Pikachu", true)
	dex.set_species("Oddish", false)
	var table: TBw2EncounterTable = TBw2EncounterTable.new()
	table.set_slots(TBw2EncounterTable.GRASS, _slots(["Pikachu", "Oddish", "Zubat", "Pikachu"]))
	table.set_slots(TBw2EncounterTable.SUPER_ROD, _slots(["Magikarp"]))
	table.set_slots(TBw2EncounterTable.SURF, _slots(["Tentacool"]))
	var screen: TBw2DexNavScreen = (load(DEXNAV_SCENE) as PackedScene).instantiate() as TBw2DexNavScreen
	TGameScreens.push(self, screen, &"dexnav", {"table": table, "place": "PLACE_ROUTE_101"})
	await process_frame
	check(screen.section_nodes.size() == 2 and screen.section_nodes[0].kind == TBw2EncounterTable.GRASS and screen.section_nodes[1].kind == TBw2EncounterTable.SURF, "dexnav: a section per kind the place has, no fishing one")
	check(screen.sections.get_child_count() == 2, "dexnav: the sample sections are replaced")
	check(screen.section_nodes[0].count_labels[0].text == "2 / 3", "dexnav: grass, 2 of its 3 species seen (%s)" % screen.section_nodes[0].count_labels[0].text)
	check(not screen.entered and screen.summary_part.visible and not screen.selected_part.visible, "dexnav: it opens on the sections")
	check(screen.species.size() == 3 and str(screen.species[0].get("id", "")) == "Pikachu" and int(screen.species[0].get("num", 0)) == 25, "dexnav: grass lists its species once, with their number")
	screen._action(&"move_right")
	check(screen.section == 1 and screen.species.size() == 2 and str(screen.species[1].get("id", "")) == "Magikarp", "dexnav: right moves to water, with the rods' species")
	screen._action(&"move_left")
	screen._action(&"interact")
	check(screen.entered and screen.selected_part.visible and not screen.summary_part.visible, "dexnav: A enters the section")
	check(screen.choose_sound != null and TAudio.last_ui() == screen.choose_sound, "dexnav: with the choose sound")
	check(screen.row_nodes[0].known_mark.visible and screen.row_nodes[2].unknown_mark.visible, "dexnav: the rows show what the Pokédex knows")
	screen._action(&"move_down")
	screen._action(&"move_down")
	screen._action(&"interact")
	check(not screen.is_closing, "dexnav: an unseen species cannot be searched")
	screen._action(&"cancel")
	check(not screen.entered and screen.summary_part.visible, "dexnav: B goes back to the sections")
	check(screen.cancel_sound != null and TAudio.last_ui() == screen.cancel_sound and screen.close_sound != null, "dexnav: with the cancel sound")
	var home: Vector2 = (screen.selected_part as Control).position
	screen._action(&"interact")
	check(screen.entered and screen.selected == 2, "dexnav: entering again keeps the cursor")
	check((screen.selected_part as Control).position == home + screen.unknown_offset and screen.unknown_offset != Vector2.ZERO, "dexnav: a never-seen species' smaller panel moves down to the middle")
	screen._action(&"cancel")
	screen._action(&"move_right")
	check(screen.selected == 0, "dexnav: another section has its own cursor")
	screen._action(&"move_left")
	screen._action(&"interact")
	check(screen.selected == 2, "dexnav: back in grass, its cursor is where it was left")
	screen._action(&"move_up")
	screen._action(&"move_up")
	var result: Array[Variant] = []
	screen.closed.connect(func(value: Variant) -> void: result.append(value))
	screen._action(&"interact")
	check(result.size() == 1 and (result[0] as Dictionary).get("species", "") == "Pikachu" and (result[0] as Dictionary).get("kind", &"") == TBw2EncounterTable.GRASS, "dexnav: A on a seen species closes with it and its section to search")
	check((screen.selected_part as Control).position == home, "dexnav: a seen species' panel stays in its place")
	TGameScreens.close_all()
	await process_frame
	var cave: TBw2DexNavScreen = (load(DEXNAV_SCENE) as PackedScene).instantiate() as TBw2DexNavScreen
	TGameScreens.push(self, cave, &"dexnav", {"table": table, "place": "PLACE_ROUTE_101", "cave": true})
	await process_frame
	check(cave.section_nodes[0].name_labels[0].text == tr(&"BW2_DEXNAV_CAVE") and cave.summary_name_label.text == tr(&"BW2_DEXNAV_CAVE"), "dexnav: in a cave the floor's section is named Cave (%s)" % cave.section_nodes[0].name_labels[0].text)
	var row: TBw2DexRow = cave.row_nodes[1]
	check(row.seen_icon_material != null and row.picture.icon_rect.material == row.seen_icon_material, "dexnav: a seen species' icon is a light silhouette")
	TGameScreens.close_all()
	await process_frame


func _slots(names: Array[String]) -> Array[TBw2EncounterSlot]:
	var list: Array[TBw2EncounterSlot] = []
	for species_name: String in names:
		var slot: TBw2EncounterSlot = TBw2EncounterSlot.new()
		slot.species = species_name
		list.append(slot)
	return list
