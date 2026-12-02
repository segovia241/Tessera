class_name TEncountersPanel
extends VBoxContainer
## The map editor's Wild Pokémon tab (wide, in the map's place): the wild Pokémon of the open map
## (`TMapEncounters`).
## - A bar: the season (the whole year or a season with a table of its own), Import (copies
##   another table of the project into this map's own) and Preset (makes the map use a table of the
##   project, shared).
## - The kind of encounter shown, a picker of every kind (grass, dark grass, Surf, fishing, the
##   rods… with how many slots each has filled), and its rate; then its slots as a table: number,
##   chance (fixed by the game for each slot, as B2W2's `odds` tables), the species as a picker
##   button with its icon (opens `TSpeciesPicker` with each species once, whose first row empties the
##   slot), its form when the species has forms that can be met in the wild (Zorua or Zorua of Hisui,
##   Basculin's stripes, Deerling's seasons... and Random: a random one of them each time, B2W2's
##   `WILD_ENC_FORM_RANDOM`; never a Mega, Primal, Gigantamax, Totem or battle-only form,
##   `TBw2WildPokemon.can_be_wild`) and the levels.
## - A summary of the kind: the chance its filled slots cover, slots filled, level range, the most
##   common species.
## - Without a table, an empty state with the ways to start.
## Every change is written to the table at once.

const ICON: int = 32
const ODDS_WIDTH: float = 64.0
const NUMBER_WIDTH: float = 32.0
const LEVEL_WIDTH: float = 88.0
const SUMMARY_WIDTH: float = 300.0
const KIND_KEYS: Dictionary[StringName, String] = {
	TBw2EncounterTable.GRASS: "APP_ENCOUNTERS_GRASS",
	TBw2EncounterTable.DARK_GRASS: "APP_ENCOUNTERS_DARK_GRASS",
	TBw2EncounterTable.SHAKING_GRASS: "APP_ENCOUNTERS_SHAKING_GRASS",
	TBw2EncounterTable.SURF: "APP_ENCOUNTERS_SURF",
	TBw2EncounterTable.RIPPLING_SURF: "APP_ENCOUNTERS_RIPPLING_SURF",
	TBw2EncounterTable.FISHING: "APP_ENCOUNTERS_FISHING",
	TBw2EncounterTable.RIPPLING_FISHING: "APP_ENCOUNTERS_RIPPLING_FISHING",
	TBw2EncounterTable.OLD_ROD: "APP_ENCOUNTERS_OLD_ROD",
	TBw2EncounterTable.GOOD_ROD: "APP_ENCOUNTERS_GOOD_ROD",
	TBw2EncounterTable.SUPER_ROD: "APP_ENCOUNTERS_SUPER_ROD",
}
## Each kind's icon on its chip and picker.
const KIND_ICONS: Dictionary[StringName, StringName] = {
	TBw2EncounterTable.GRASS: &"grass", TBw2EncounterTable.DARK_GRASS: &"grass", TBw2EncounterTable.SHAKING_GRASS: &"grass",
	TBw2EncounterTable.SURF: &"wave", TBw2EncounterTable.RIPPLING_SURF: &"wave",
	TBw2EncounterTable.FISHING: &"hook", TBw2EncounterTable.RIPPLING_FISHING: &"hook",
	TBw2EncounterTable.OLD_ROD: &"hook", TBw2EncounterTable.GOOD_ROD: &"hook", TBw2EncounterTable.SUPER_ROD: &"hook",
}
const SEASON_KEYS: PackedStringArray = ["APP_ENCOUNTERS_ALL_YEAR", "APP_ENCOUNTERS_SPRING", "APP_ENCOUNTERS_SUMMER", "APP_ENCOUNTERS_AUTUMN", "APP_ENCOUNTERS_WINTER"]
## The group of the labels that show a slot's chance.
const ODDS_GROUP: StringName = &"encounter_odds"
## `set_form`'s value for a random form.
const RANDOM_FORM: String = "*random*"

var project_dir: String = ""
var data: TMapEncounters = null
var season: int = TMapEncounters.ALL_YEAR
var kind: StringName = TBw2EncounterTable.GRASS
var table: TBw2EncounterTable = null
var table_id: String = ""
var kinds: OptionButton = null
var rate: SpinBox = null
var picker: TSpeciesPicker = null
var _body: VBoxContainer = null
var _picking: int = -1
var _icons: Dictionary[String, Texture2D] = {}
var _index: Array = []


func _init(p_project_dir: String = "", map: TEditorMap = null) -> void:
	project_dir = p_project_dir
	add_theme_constant_override("separation", TTokens.SPACE_M)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	data = TMapEncounters.new(project_dir, map) if map != null else null
	_body = TUi.vbox(TTokens.SPACE_M)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_body)
	rebuild()


## Shows the season's table again (after the season, the kind or the table changes).
func rebuild() -> void:
	for child: Node in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	rate = null
	if data == null:
		_body.add_child(TUi.wrapped_label("APP_ENCOUNTERS_NO_MAP", TTokens.SECONDARY_TEXT))
		return
	table_id = data.used_table_id(season)
	table = data.load_table(table_id)
	var own: bool = season == TMapEncounters.ALL_YEAR or not data.table_id(season).is_empty()
	_body.add_child(_bar())
	if table == null or not own:
		_body.add_child(_empty_state(table != null))
		return
	var row: HBoxContainer = TUi.hbox(TTokens.SPACE_M)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(row)
	var main: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(main)
	main.add_child(_kind_head())
	main.add_child(_slots_table())
	row.add_child(_summary())


## Gives the shown season (or the whole year) a table of its own and shows it.
func create_table() -> void:
	var from: TBw2EncounterTable = data.load_table(data.table_id(TMapEncounters.ALL_YEAR)) if season != TMapEncounters.ALL_YEAR else null
	data.create_table(season, from)
	rebuild()


## Shows another kind of encounter.
func show_kind(value: StringName) -> void:
	kind = value
	rebuild()


## Sets a slot's species ("" empties it) and writes the table.
func set_species(index: int, species_name: String) -> void:
	var slots: Array[TBw2EncounterSlot] = _filled_slots()
	slots[index].species = species_name
	slots[index].form = 0
	_store(slots)
	rebuild()


## Sets a slot's form: a form's name, or `RANDOM_FORM` for a random one of the species' wild forms
## each time.
func set_form(index: int, form_name: String) -> void:
	var slots: Array[TBw2EncounterSlot] = _filled_slots()
	if form_name == RANDOM_FORM:
		slots[index].species = base_of(slots[index].species)
		slots[index].form = TBw2EncounterSlot.FORM_RANDOM
	else:
		slots[index].species = form_name
		slots[index].form = 0
	_store(slots)
	rebuild()


## The species `species_name` is a form of (itself for a species).
func base_of(species_name: String) -> String:
	for entry: Variant in species_index():
		for form: Variant in (entry as Dictionary).get("forms", []):
			if str((form as Dictionary).get("name", "")) == species_name:
				return str((entry as Dictionary).get("name", species_name))
	return species_name


## The forms of the species of `species_name` that can be met in the wild (the species first).
func wild_forms(species_name: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var base: String = base_of(species_name)
	for entry: Variant in species_index():
		if str((entry as Dictionary).get("name", "")) != base:
			continue
		for form: Variant in (entry as Dictionary).get("forms", []):
			var shown: String = str((form as Dictionary).get("name", ""))
			if TBw2WildPokemon.can_be_wild(str((form as Dictionary).get("forme", "")), TSpeciesFiles.is_battle_only(project_dir, shown) and shown != base):
				out.append(form as Dictionary)
	return out


## The species of the project and Tessera, each once (what the species picker lists).
func species_names() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for entry: Variant in species_index():
		out.append(str((entry as Dictionary).get("name", "")))
	return out


func species_index() -> Array:
	if _index.is_empty():
		_index = TSpeciesArt.species_index(project_dir)
	return _index


## Sets a slot's levels and writes the table.
func set_levels(index: int, lowest: int, highest: int) -> void:
	var slots: Array[TBw2EncounterSlot] = _filled_slots()
	slots[index].min_level = lowest
	slots[index].max_level = maxi(lowest, highest)
	_store(slots)


func set_rate(value: int) -> void:
	table.set_rate(kind, value)
	data.save_table(table_id, table)


## Makes the shown season (or the year) use the table `id` of the project, shared with the maps
## that use it.
func use_preset(id: String) -> void:
	data.set_table_id(season, id)
	rebuild()


## Copies the table `id` of the project into this map's own table for the shown season.
func import_table(id: String) -> void:
	var from: TBw2EncounterTable = data.load_table(id)
	if from == null:
		return
	data.create_table(season, from)
	rebuild()


## The ids of the project's tables (`assets/encounters/<id>.tres`), sorted.
func project_tables() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var dir: String = TGodotText.project_file(project_dir, TMapEncounters.TABLE_DIR)
	for file: String in DirAccess.get_files_at(dir):
		if file.get_extension() == "tres":
			out.append(file.get_basename())
	out.sort()
	return out


func _bar() -> Control:
	var bar: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	var seasons: OptionButton = OptionButton.new()
	seasons.fit_to_longest_item = false
	seasons.custom_minimum_size = Vector2(190, 0)
	for key: String in SEASON_KEYS:
		seasons.add_icon_item(TIcons.texture(&"calendar", 16), tr(key))
	seasons.select(season + 1)
	seasons.tooltip_text = "APP_ENCOUNTERS_SEASON"
	seasons.item_selected.connect(func(i: int) -> void:
		season = i - 1
		rebuild())
	bar.add_child(seasons)
	var gap: Control = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(gap)
	var import: Button = TUi.button("APP_ENCOUNTERS_IMPORT", TTokens.SECONDARY_BUTTON, &"download")
	import.tooltip_text = "APP_ENCOUNTERS_IMPORT_TIP"
	import.pressed.connect(func() -> void: _tables_menu(import, true))
	bar.add_child(import)
	var preset: Button = TUi.button("APP_ENCOUNTERS_PRESET", TTokens.SECONDARY_BUTTON, &"layers")
	preset.tooltip_text = "APP_ENCOUNTERS_PRESET_TIP"
	preset.pressed.connect(func() -> void: _tables_menu(preset, false))
	bar.add_child(preset)
	return bar


## A menu of the project's tables: Import copies the one chosen, Preset makes the map use it.
func _tables_menu(from: Control, copy: bool) -> void:
	var ids: PackedStringArray = project_tables()
	ids.erase(table_id)
	var menu: PopupMenu = PopupMenu.new()
	if ids.is_empty():
		menu.add_item(tr("APP_ENCOUNTERS_NO_TABLES"))
		menu.set_item_disabled(0, true)
	for id: String in ids:
		menu.add_item(id.capitalize())
	menu.id_pressed.connect(func(i: int) -> void:
		if i < ids.size():
			if copy:
				import_table(ids[i])
			else:
				use_preset(ids[i]))
	menu.popup_hide.connect(menu.queue_free)
	add_child(menu)
	menu.popup(Rect2i(Vector2i(from.get_screen_position() + Vector2(0, from.size.y)), Vector2i.ZERO))


## The kind shown: a picker of every kind with how many slots each has filled, and its rate.
func _kind_head() -> Control:
	var row: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	row.add_child(TUi.label("APP_ENCOUNTERS_METHOD", TTokens.FIELD_LABEL))
	kinds = OptionButton.new()
	kinds.fit_to_longest_item = false
	kinds.clip_text = true
	kinds.custom_minimum_size = Vector2(280, 0)
	kinds.tooltip_text = "APP_ENCOUNTERS_METHOD_TIP"
	kinds.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for each: StringName in _all_kinds():
		var filled: int = _filled_count(each)
		kinds.add_icon_item(TIcons.texture(KIND_ICONS[each], 16), "%s  (%d)" % [tr(KIND_KEYS[each]), filled])
		kinds.set_item_metadata(kinds.item_count - 1, each)
		if each == kind:
			kinds.select(kinds.item_count - 1)
	kinds.item_selected.connect(func(i: int) -> void: show_kind(kinds.get_item_metadata(i)))
	row.add_child(kinds)
	var gap: Control = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	if not TBw2EncounterTable.EXTRA_KINDS.has(kind):
		var percent: bool = kind == TBw2EncounterTable.FISHING or kind == TBw2EncounterTable.RIPPLING_FISHING
		row.add_child(TUi.label("APP_ENCOUNTERS_RATE_LABEL", TTokens.FIELD_LABEL))
		rate = SpinBox.new()
		rate.max_value = 100 if percent else (12 if kind in [TBw2EncounterTable.GRASS, TBw2EncounterTable.DARK_GRASS, TBw2EncounterTable.SURF] else 255)
		rate.suffix = "%" if percent else ""
		rate.value = table.rate(kind)
		rate.tooltip_text = "APP_ENCOUNTERS_RATE_PERCENT" if percent else "APP_ENCOUNTERS_RATE"
		compact(rate)
		rate.value_changed.connect(func(v: float) -> void: set_rate(int(v)))
		row.add_child(rate)
	return row


## The kind's slots as a table in a card: a header, then a row per slot.
func _slots_table() -> Control:
	var box: VBoxContainer = TUi.vbox(0)
	box.add_child(_table_header())
	var odds: PackedInt32Array = TBw2EncounterTable.odds(kind)
	var slots: Array[TBw2EncounterSlot] = _filled_slots()
	for i: int in slots.size():
		box.add_child(HSeparator.new())
		box.add_child(_slot_row(i, slots[i], odds[i] if i < odds.size() else 0))
	var card: PanelContainer = PanelContainer.new()
	card.theme_type_variation = TTokens.CARD_FLUSH
	var inner: MarginContainer = TUi.margin(TTokens.SPACE_S)
	card.add_child(inner)
	inner.add_child(box)
	return card


func _table_header() -> Control:
	var row: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	for column: Array in [["APP_ENCOUNTERS_COL_NUMBER", NUMBER_WIDTH], ["APP_ENCOUNTERS_COL_CHANCE", ODDS_WIDTH], ["APP_ENCOUNTERS_COL_POKEMON", -1.0],
			["APP_ENCOUNTERS_MIN_LEVEL", LEVEL_WIDTH], ["APP_ENCOUNTERS_MAX_LEVEL", LEVEL_WIDTH]]:
		var label: Label = TUi.label(str(column[0]), TTokens.FIELD_LABEL)
		if float(column[1]) < 0.0:
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			label.custom_minimum_size = Vector2(float(column[1]), 0)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if str(column[0]) != "APP_ENCOUNTERS_COL_POKEMON" else HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(label)
	return row


func _slot_row(index: int, slot: TBw2EncounterSlot, chance: int) -> Control:
	var row: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	row.custom_minimum_size = Vector2(0, 44)
	var number: Label = TUi.label(str(index + 1), TTokens.SECONDARY_TEXT)
	number.custom_minimum_size = Vector2(NUMBER_WIDTH, 0)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	row.add_child(number)
	row.add_child(_odds_badge(chance))
	row.add_child(_species_button(index, slot))
	if not slot.is_empty():
		var forms: Array[Dictionary] = wild_forms(slot.species)
		if forms.size() > 1:
			row.add_child(_form_picker(index, slot, forms))
	var lowest: SpinBox = _level(slot.min_level)
	var highest: SpinBox = _level(slot.max_level)
	lowest.value_changed.connect(func(_v: float) -> void: set_levels(index, int(lowest.value), int(highest.value)))
	highest.value_changed.connect(func(_v: float) -> void: set_levels(index, int(lowest.value), int(highest.value)))
	lowest.tooltip_text = "APP_ENCOUNTERS_MIN_LEVEL"
	highest.tooltip_text = "APP_ENCOUNTERS_MAX_LEVEL"
	lowest.editable = not slot.is_empty()
	highest.editable = not slot.is_empty()
	row.add_child(lowest)
	row.add_child(highest)
	return row


## The slot's species as a picker: a framed button with its icon, its name (or "Choose a Pokémon")
## and an arrow; it opens the species picker.
func _species_button(index: int, slot: TBw2EncounterSlot) -> Control:
	var species: Button = Button.new()
	species.alignment = HORIZONTAL_ALIGNMENT_LEFT
	species.clip_text = true
	species.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	species.custom_minimum_size = Vector2(0, 40)
	species.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	species.text = base_of(slot.species) if not slot.is_empty() else tr("APP_ENCOUNTERS_CHOOSE")
	species.tooltip_text = "APP_ENCOUNTERS_PICK_TIP"
	species.icon = _icon(slot.species) if not slot.is_empty() else TIcons.texture(&"plus", 16)
	species.expand_icon = false
	species.add_theme_constant_override("icon_max_width", ICON)
	species.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if slot.is_empty():
		species.modulate = Color(1, 1, 1, 0.7)
	var arrow: TextureRect = TextureRect.new()
	arrow.texture = TIcons.texture(&"chevron_down", 16)
	arrow.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	arrow.offset_left = -32
	species.add_child(arrow)
	species.pressed.connect(_pick.bind(index, species))
	return species


## A slot's form: each wild form of its species, then Random.
func _form_picker(index: int, slot: TBw2EncounterSlot, forms: Array[Dictionary]) -> OptionButton:
	var picker_forms: OptionButton = OptionButton.new()
	picker_forms.name = "FormPicker"
	picker_forms.fit_to_longest_item = false
	picker_forms.custom_minimum_size = Vector2(170, 40)
	picker_forms.tooltip_text = "APP_ENCOUNTERS_FORM_TIP"
	picker_forms.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var values: PackedStringArray = PackedStringArray()
	for form: Dictionary in forms:
		var forme: String = str(form.get("forme", ""))
		picker_forms.add_item(tr("APP_SPECIES_ART_FORM_BASE") if forme.is_empty() else forme.replace("-", " "))
		values.append(str(form.get("name", "")))
	picker_forms.add_item(tr("APP_ENCOUNTERS_FORM_RANDOM"))
	values.append(RANDOM_FORM)
	picker_forms.select(values.size() - 1 if slot.form == TBw2EncounterSlot.FORM_RANDOM else maxi(values.find(slot.species), 0))
	picker_forms.item_selected.connect(func(i: int) -> void: set_form(index, values[i]))
	return picker_forms


## A slot's chance in a soft accent pill (B2W2's fixed odds for that slot).
func _odds_badge(chance: int) -> Control:
	var holder: CenterContainer = CenterContainer.new()
	holder.custom_minimum_size = Vector2(ODDS_WIDTH, 0)
	var pill: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	var accent: Color = get_theme_color(&"accent", TTokens.COLORS_TYPE) if has_theme_color(&"accent", TTokens.COLORS_TYPE) else Color(0.86, 0.16, 0.24)
	style.bg_color = Color(accent, 0.28)
	style.set_corner_radius_all(6)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	pill.add_theme_stylebox_override(&"panel", style)
	var label: Label = TUi.label("%d%%" % chance, TTokens.BODY_STRONG)
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.add_to_group(ODDS_GROUP)
	pill.add_child(label)
	holder.add_child(pill)
	return holder


## The kind's summary: the chance its filled slots cover, slots filled, levels, the most common
## species (summing its slots' chances).
func _summary() -> Control:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	var head: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	var mark: TextureRect = TextureRect.new()
	mark.texture = TIcons.texture(&"chart")
	mark.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	mark.modulate = get_theme_color(&"accent", TTokens.COLORS_TYPE) if has_theme_color(&"accent", TTokens.COLORS_TYPE) else Color.WHITE
	head.add_child(mark)
	head.add_child(TUi.label("APP_ENCOUNTERS_SUMMARY", TTokens.CARD_TITLE))
	box.add_child(head)
	var odds: PackedInt32Array = TBw2EncounterTable.odds(kind)
	var slots: Array[TBw2EncounterSlot] = _filled_slots()
	var covered: int = 0
	var filled: int = 0
	var lowest: int = 101
	var highest: int = 0
	var by_species: Dictionary[String, int] = {}
	for i: int in slots.size():
		if slots[i].is_empty():
			continue
		var chance: int = odds[i] if i < odds.size() else 0
		covered += chance
		filled += 1
		lowest = mini(lowest, slots[i].min_level)
		highest = maxi(highest, slots[i].max_level)
		by_species[slots[i].species] = by_species.get(slots[i].species, 0) + chance
	var common: String = ""
	for species_name: String in by_species:
		if common.is_empty() or by_species[species_name] > by_species[common]:
			common = species_name
	box.add_child(_summary_row(&"percent", "APP_ENCOUNTERS_SUM_CHANCE", "%d%%" % covered))
	box.add_child(_summary_row(&"layers", "APP_ENCOUNTERS_SUM_SLOTS", "%d / %d" % [filled, slots.size()]))
	box.add_child(_summary_row(&"chart", "APP_ENCOUNTERS_SUM_LEVELS", "%d – %d" % [lowest, highest] if filled > 0 else "—"))
	var common_row: Control = _summary_row(&"star", "APP_ENCOUNTERS_SUM_COMMON", "%s (%d%%)" % [common, by_species[common]] if not common.is_empty() else "—")
	if not common.is_empty():
		var picture: TextureRect = TextureRect.new()
		picture.texture = _icon(common)
		picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		common_row.add_child(picture)
		common_row.move_child(picture, common_row.get_child_count() - 2)
	box.add_child(common_row)
	var card: PanelContainer = PanelContainer.new()
	card.theme_type_variation = TTokens.CARD_FLUSH
	card.custom_minimum_size = Vector2(SUMMARY_WIDTH, 0)
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var inner: MarginContainer = TUi.margin(TTokens.SPACE_M)
	card.add_child(inner)
	inner.add_child(box)
	return card


func _summary_row(icon: StringName, label_key: String, value: String) -> Control:
	var row: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	row.custom_minimum_size = Vector2(0, 40)
	var mark: TextureRect = TextureRect.new()
	mark.texture = TIcons.texture(icon, 18)
	mark.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	mark.modulate = Color(1, 1, 1, 0.7)
	row.add_child(mark)
	var label: Label = TUi.label(label_key, TTokens.SECONDARY_TEXT)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var shown: Label = TUi.label(value, TTokens.BODY_STRONG)
	shown.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	row.add_child(shown)
	return row


## No table for the shown season: the ways to start.
func _empty_state(uses_year: bool) -> Control:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_L)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var art: TextureRect = TextureRect.new()
	art.texture = TIcons.texture(&"pokeball", 96)
	art.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	art.modulate = get_theme_color(&"accent", TTokens.COLORS_TYPE) if has_theme_color(&"accent", TTokens.COLORS_TYPE) else Color.WHITE
	box.add_child(art)
	var title: Label = TUi.label("APP_ENCOUNTERS_USES_YEAR" if uses_year else "APP_ENCOUNTERS_EMPTY_TITLE", TTokens.TITLE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var message: Label = TUi.wrapped_label("APP_ENCOUNTERS_EMPTY_SEASON" if uses_year else "APP_ENCOUNTERS_EMPTY_MESSAGE", TTokens.SECONDARY_TEXT)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(message)
	var buttons: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	var first: Button = TUi.button("APP_ENCOUNTERS_CREATE_SEASON" if uses_year else "APP_ENCOUNTERS_FIRST", TTokens.PRIMARY_BUTTON, &"plus")
	first.pressed.connect(create_table)
	buttons.add_child(first)
	var preset: Button = TUi.button("APP_ENCOUNTERS_USE_PRESET", TTokens.SECONDARY_BUTTON, &"layers")
	preset.pressed.connect(func() -> void: _tables_menu(preset, false))
	buttons.add_child(preset)
	var import: Button = TUi.button("APP_ENCOUNTERS_IMPORT_MAP", TTokens.SECONDARY_BUTTON, &"download")
	import.pressed.connect(func() -> void: _tables_menu(import, true))
	buttons.add_child(import)
	box.add_child(buttons)
	return box


func _all_kinds() -> Array[StringName]:
	var all: Array[StringName] = []
	all.append_array(TBw2EncounterTable.KINDS)
	all.append_array(TBw2EncounterTable.EXTRA_KINDS)
	return all


func _filled_count(each: StringName) -> int:
	var filled: int = 0
	if table == null:
		return 0
	for slot: TBw2EncounterSlot in table.slots(each):
		if not slot.is_empty():
			filled += 1
	return filled


func _level(value: int) -> SpinBox:
	var spin: SpinBox = SpinBox.new()
	spin.min_value = 1
	spin.max_value = 100
	spin.value = value
	compact(spin)
	return spin


## A SpinBox as narrow as three digits and its arrows.
static func compact(spin: SpinBox) -> void:
	spin.custom_minimum_size = Vector2(LEVEL_WIDTH, 0)
	spin.get_line_edit().expand_to_text_length = false
	spin.get_line_edit().add_theme_constant_override("minimum_character_width", 1)
	spin.alignment = HORIZONTAL_ALIGNMENT_CENTER


func _icon(species_name: String) -> Texture2D:
	if species_name.is_empty():
		return null
	if not _icons.has(species_name):
		_icons[species_name] = TSpeciesArt.menu_icon(project_dir, species_name, ICON)
	return _icons[species_name]


func _pick(index: int, from: Control) -> void:
	_picking = index
	if picker == null:
		picker = TSpeciesPicker.new(project_dir, species_names())
		picker.chosen.connect(func(species_name: String) -> void:
			if _picking >= 0:
				set_species(_picking, species_name))
		add_child(picker)
	picker.open_at(from)


## The kind's slots, padded with empty ones to its slot count.
func _filled_slots() -> Array[TBw2EncounterSlot]:
	var slots: Array[TBw2EncounterSlot] = []
	slots.assign(table.slots(kind))
	while slots.size() < TBw2EncounterTable.slot_count(kind):
		slots.append(TBw2EncounterSlot.new())
	return slots


func _store(slots: Array[TBw2EncounterSlot]) -> void:
	var trimmed: Array[TBw2EncounterSlot] = slots.duplicate()
	while not trimmed.is_empty() and trimmed[trimmed.size() - 1].is_empty():
		trimmed.pop_back()
	table.set_slots(kind, trimmed)
	data.save_table(table_id, table)
