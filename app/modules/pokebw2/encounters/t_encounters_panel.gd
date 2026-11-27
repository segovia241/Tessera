class_name TEncountersPanel
extends VBoxContainer
## The map editor's Pokémon tab: the wild Pokémon of the open map (`TMapEncounters`). A season
## picker (the whole year or a season with a table of its own), the kind of encounter (grass, dark
## grass, Surf, fishing… with how many slots are filled), its rate, then one row per slot: its
## chance, the species with its icon (a click opens `TSpeciesPicker`) and the level range. Every
## change is written to the table at once.

const ICON: int = 32
const ODDS_WIDTH: float = 36.0
const LEVEL_WIDTH: float = 56.0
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
const SEASON_KEYS: PackedStringArray = ["APP_ENCOUNTERS_ALL_YEAR", "APP_ENCOUNTERS_SPRING", "APP_ENCOUNTERS_SUMMER", "APP_ENCOUNTERS_AUTUMN", "APP_ENCOUNTERS_WINTER"]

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


func _init(p_project_dir: String = "", map: TEditorMap = null) -> void:
	project_dir = p_project_dir
	add_theme_constant_override("separation", TTokens.SPACE_S)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	data = TMapEncounters.new(project_dir, map) if map != null else null
	_body = TUi.vbox(TTokens.SPACE_S)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_body)
	rebuild()


## Shows the season's table again (after the season, the kind or the table changes).
func rebuild() -> void:
	for child: Node in _body.get_children():
		child.queue_free()
	if data == null:
		_body.add_child(TUi.wrapped_label("APP_ENCOUNTERS_NO_MAP", TTokens.SECONDARY_TEXT))
		return
	if not data.has_properties():
		_body.add_child(TUi.wrapped_label("APP_ENCOUNTERS_NO_PROPERTIES", TTokens.SECONDARY_TEXT))
		return
	var seasons: OptionButton = OptionButton.new()
	seasons.clip_text = true
	seasons.custom_minimum_size = Vector2(LEVEL_WIDTH, 0)
	for key: String in SEASON_KEYS:
		seasons.add_item(key)
	seasons.select(season + 1)
	seasons.tooltip_text = "APP_ENCOUNTERS_SEASON"
	seasons.item_selected.connect(func(i: int) -> void:
		season = i - 1
		rebuild())
	_body.add_child(seasons)
	table_id = data.used_table_id(season)
	table = data.load_table(table_id)
	var own: bool = season == TMapEncounters.ALL_YEAR or not data.table_id(season).is_empty()
	if table == null or not own:
		_body.add_child(TUi.wrapped_label("APP_ENCOUNTERS_NONE" if table == null else "APP_ENCOUNTERS_USES_YEAR", TTokens.SECONDARY_TEXT))
		var create: Button = TUi.button("APP_ENCOUNTERS_CREATE" if season == TMapEncounters.ALL_YEAR else "APP_ENCOUNTERS_CREATE_SEASON", TTokens.PRIMARY_BUTTON, &"plus")
		create.pressed.connect(create_table)
		_body.add_child(create)
		if table == null or not own:
			return
	_body.add_child(_kind_row())
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(scroll)
	var rows: VBoxContainer = TUi.vbox(TTokens.SPACE_XS)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	var odds: PackedInt32Array = TBw2EncounterTable.odds(kind)
	var slots: Array[TBw2EncounterSlot] = _filled_slots()
	for i: int in slots.size():
		rows.add_child(_slot_row(i, slots[i], odds[i] if i < odds.size() else 0))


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
	_store(slots)
	rebuild()


## Sets a slot's levels and writes the table.
func set_levels(index: int, lowest: int, highest: int) -> void:
	var slots: Array[TBw2EncounterSlot] = _filled_slots()
	slots[index].min_level = lowest
	slots[index].max_level = maxi(lowest, highest)
	_store(slots)


func set_rate(value: int) -> void:
	table.set_rate(kind, value)
	data.save_table(table_id, table)


func _kind_row() -> Control:
	var row: HBoxContainer = TUi.hbox(TTokens.SPACE_XS)
	kinds = OptionButton.new()
	kinds.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kinds.clip_text = true
	kinds.custom_minimum_size = Vector2(LEVEL_WIDTH, 0)
	var all: Array[StringName] = []
	all.append_array(TBw2EncounterTable.KINDS)
	all.append_array(TBw2EncounterTable.EXTRA_KINDS)
	for each: StringName in all:
		var filled: int = 0
		for slot: TBw2EncounterSlot in table.slots(each):
			if not slot.is_empty():
				filled += 1
		kinds.add_item("%s  ·  %d" % [tr(KIND_KEYS[each]), filled] if filled > 0 else tr(KIND_KEYS[each]))
		kinds.set_item_metadata(kinds.item_count - 1, each)
		if each == kind:
			kinds.select(kinds.item_count - 1)
	kinds.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	kinds.item_selected.connect(func(i: int) -> void: show_kind(kinds.get_item_metadata(i)))
	row.add_child(kinds)
	if not TBw2EncounterTable.EXTRA_KINDS.has(kind):
		rate = SpinBox.new()
		var percent: bool = kind == TBw2EncounterTable.FISHING or kind == TBw2EncounterTable.RIPPLING_FISHING
		rate.max_value = 100 if percent else (12 if kind in [TBw2EncounterTable.GRASS, TBw2EncounterTable.DARK_GRASS, TBw2EncounterTable.SURF] else 255)
		rate.suffix = "%" if percent else ""
		rate.value = table.rate(kind)
		rate.tooltip_text = "APP_ENCOUNTERS_RATE_PERCENT" if percent else "APP_ENCOUNTERS_RATE"
		compact(rate)
		rate.value_changed.connect(func(v: float) -> void: set_rate(int(v)))
		row.add_child(rate)
	return row


func _slot_row(index: int, slot: TBw2EncounterSlot, chance: int) -> Control:
	var row: HBoxContainer = TUi.hbox(TTokens.SPACE_XS)
	var odds: Label = TUi.label("%d%%" % chance, TTokens.SECONDARY_TEXT)
	odds.custom_minimum_size = Vector2(ODDS_WIDTH, 0)
	odds.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	odds.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	row.add_child(odds)
	var species: Button = Button.new()
	species.flat = true
	species.alignment = HORIZONTAL_ALIGNMENT_LEFT
	species.clip_text = true
	species.custom_minimum_size = Vector2(LEVEL_WIDTH, 0)
	species.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	species.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	species.text = slot.species if not slot.is_empty() else "—"
	species.expand_icon = false
	species.add_theme_constant_override("icon_max_width", 0)
	species.icon = _icon(slot.species)
	species.pressed.connect(_pick.bind(index, species))
	row.add_child(species)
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
		picker = TSpeciesPicker.new(project_dir)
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
