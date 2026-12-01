class_name TCreaturesPanel
extends HBoxContainer
## The editor's Creatures module: the project's species (left: searched by name or number, with
## their icons) and the chosen one's sheet. Its header shows the species and whether the project
## changes it, with Restore original. Its Battle page: types, base stats (bars, Tessera's value beside
## a changed one, the total), abilities (first, second, hidden), B2W2's catch rate, base experience,
## growth and EV yield, gender, height, weight and egg groups. Every change is written at once to the
## project's `data/species/<id>.json` (`TSpeciesFiles`); Tessera's own data is only read.

## A species' data changed (written).
signal changed(species_name: String)

const LIST_WIDTH: float = 280.0
const ICON: int = 32
const STAT_MAX: int = 255
const GENDER_MODES: PackedStringArray = ["APP_CREATURES_GENDER_RATIO", "APP_CREATURES_GENDER_MALE", "APP_CREATURES_GENDER_FEMALE", "APP_CREATURES_GENDER_NONE"]
## The fields of the Battle page (Restore original brings them back).
const BATTLE_KEYS: PackedStringArray = ["types", "base_stats", "abilities", "catch_rate", "base_exp", "growth", "ev_yield",
	"gender", "gender_ratio", "height_m", "weight_kg", "egg_groups"]

static var _ability_names: Dictionary[String, String] = {}
static var _ability_ids: Dictionary[String, String] = {}

var project_dir: String = ""
var species_name: String = ""
var list: ItemList = null
var search: LineEdit = null
var _listed: PackedStringArray = PackedStringArray()
var _index: Array = []
var _sheet: VBoxContainer = null
var _picker: TSpeciesPicker = null
var _icons: Dictionary[String, Texture2D] = {}


func _init(p_project_dir: String = "") -> void:
	project_dir = p_project_dir
	add_theme_constant_override("separation", TTokens.SPACE_M)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_index = TSpeciesArt.species_index(project_dir)
	add_child(_list_card())
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(scroll)
	_sheet = TUi.vbox(TTokens.SPACE_M)
	_sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_sheet)
	refresh_list()
	show_species(str((_index[0] as Dictionary).get("name", "")) if not _index.is_empty() else "")


## Lists the species whose name or number holds the search text; a changed one is marked.
func refresh_list() -> void:
	list.clear()
	_listed = PackedStringArray()
	var needle: String = search.text.strip_edges().to_lower()
	for entry: Variant in _index:
		var shown: String = str((entry as Dictionary).get("name", ""))
		var num: int = int((entry as Dictionary).get("num", 0))
		if not needle.is_empty() and not shown.to_lower().contains(needle) and not str(num).begins_with(needle):
			continue
		_listed.append(shown)
		list.add_item(_item_text(shown, num), _icon(shown))
		if shown == species_name:
			list.select(list.item_count - 1)
	_load_icons.call_deferred()


## Shows a species' sheet ("" for none).
func show_species(name_shown: String) -> void:
	species_name = name_shown
	for i: int in _listed.size():
		if _listed[i] == name_shown:
			list.select(i)
	_build_sheet()


## Sets one field the project changes on the shown species and writes it.
func set_field(key: String, value: Variant) -> void:
	if species_name.is_empty():
		return
	TSpeciesFiles.set_field(project_dir, species_name, key, value)
	_mark_listed(species_name)
	changed.emit(species_name)


## Brings the Battle page's fields back to Tessera's values.
func restore_battle() -> void:
	TSpeciesFiles.restore(project_dir, species_name, BATTLE_KEYS)
	_mark_listed(species_name)
	changed.emit(species_name)
	_build_sheet()


func _list_card() -> Control:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	var head: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	head.add_child(_mark(&"pokeball"))
	head.add_child(TUi.label("APP_CREATURES_TAB", TTokens.CARD_TITLE))
	box.add_child(head)
	search = LineEdit.new()
	search.placeholder_text = "APP_CREATURES_SEARCH"
	search.right_icon = TIcons.texture(&"search", 16)
	search.clear_button_enabled = true
	search.text_changed.connect(func(_t: String) -> void: refresh_list())
	box.add_child(search)
	list = ItemList.new()
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.fixed_icon_size = Vector2i(ICON, ICON)
	list.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	list.item_selected.connect(func(i: int) -> void: show_species(_listed[i]))
	box.add_child(list)
	var card: PanelContainer = _card(box)
	card.custom_minimum_size = Vector2(LIST_WIDTH, 0)
	return card


func _build_sheet() -> void:
	for child: Node in _sheet.get_children():
		_sheet.remove_child(child)
		child.queue_free()
	if species_name.is_empty() or TSpeciesFiles.original(species_name) == null:
		var empty: TEmptyState = TEmptyState.new()
		empty.icon_name = &"pokeball"
		empty.title = "APP_CREATURES_EMPTY_TITLE"
		empty.message = "APP_CREATURES_EMPTY_MESSAGE"
		empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_sheet.add_child(empty)
		return
	_sheet.add_child(_header())
	var row: HFlowContainer = HFlowContainer.new()
	row.add_theme_constant_override("h_separation", TTokens.SPACE_M)
	row.add_theme_constant_override("v_separation", TTokens.SPACE_M)
	row.add_child(_types_card())
	row.add_child(_abilities_card())
	_sheet.add_child(row)
	_sheet.add_child(_stats_card())
	var lower: HFlowContainer = HFlowContainer.new()
	lower.add_theme_constant_override("h_separation", TTokens.SPACE_M)
	lower.add_theme_constant_override("v_separation", TTokens.SPACE_M)
	lower.add_child(_training_card())
	lower.add_child(_breeding_card())
	_sheet.add_child(lower)


func _header() -> Control:
	var row: HBoxContainer = TUi.hbox(TTokens.SPACE_L)
	var picture: TextureRect = TextureRect.new()
	picture.texture = TSpeciesArt.menu_icon(project_dir, species_name, 64)
	picture.custom_minimum_size = Vector2(64, 64)
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(picture)
	var text: VBoxContainer = TUi.vbox(TTokens.SPACE_XS)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var species: BattleSpecies = TSpeciesFiles.original(species_name)
	var title: Label = TUi.label("#%03d  %s" % [species.num, species_name], TTokens.TITLE)
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	text.add_child(title)
	var changes: Dictionary = TSpeciesFiles.read(project_dir, species_name)
	var status: Label = TUi.label("APP_CREATURES_CHANGED" if not changes.is_empty() else "APP_CREATURES_ORIGINAL", TTokens.CAPTION)
	text.add_child(status)
	row.add_child(text)
	var restore: Button = TUi.button("APP_CREATURES_RESTORE", TTokens.SECONDARY_BUTTON, &"reset")
	restore.disabled = changes.is_empty()
	restore.pressed.connect(ask_restore)
	row.add_child(restore)
	return _card(row, TTokens.SPACE_M)


func ask_restore() -> TConfirmDialog:
	var d: TConfirmDialog = TConfirmDialog.ask(self, tr("APP_CREATURES_RESTORE"), tr("APP_CREATURES_RESTORE_ASK").format({"species": species_name}), tr("APP_CREATURES_RESTORE"), true)
	d.confirmed.connect(restore_battle)
	return d


func _types_card() -> Control:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	box.add_child(_title(&"layers", "APP_CREATURES_TYPES"))
	var current: Array = TSpeciesFiles.value(project_dir, species_name, "types") as Array
	var names: PackedStringArray = type_names()
	for slot: int in 2:
		var picker: OptionButton = OptionButton.new()
		picker.fit_to_longest_item = false
		picker.custom_minimum_size = Vector2(180, 0)
		if slot == 1:
			picker.add_item(tr("APP_CREATURES_NONE"))
		for type_name: String in names:
			picker.add_item(type_name)
		var chosen: String = str(current[slot]) if slot < current.size() else ""
		picker.select(maxi(0, names.find(chosen) + (1 if slot == 1 else 0)) if not chosen.is_empty() or slot == 0 else 0)
		picker.item_selected.connect(func(i: int) -> void:
			var types: Array = (TSpeciesFiles.value(project_dir, species_name, "types") as Array).duplicate()
			var picked: String = picker.get_item_text(i) if not (slot == 1 and i == 0) else ""
			while types.size() < 2:
				types.append("")
			types[slot] = picked
			var kept: Array = []
			for type_name: Variant in types:
				if not str(type_name).is_empty() and not kept.has(str(type_name)):
					kept.append(str(type_name))
			set_field("types", kept)
			_build_sheet())
		box.add_child(picker)
	return _card(box, TTokens.SPACE_M)


func _abilities_card() -> Control:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	box.add_child(_title(&"star", "APP_CREATURES_ABILITIES"))
	var current: Dictionary = TSpeciesFiles.value(project_dir, species_name, "abilities") as Dictionary
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", TTokens.SPACE_S)
	for slot: Array in [["0", "APP_CREATURES_ABILITY_1"], ["1", "APP_CREATURES_ABILITY_2"], ["H", "APP_CREATURES_ABILITY_HIDDEN"]]:
		var key: String = str(slot[0])
		grid.add_child(TUi.label(str(slot[1]), TTokens.FIELD_LABEL))
		var id: String = str(current.get(key, ""))
		var button: Button = _picker_button(ability_name(id), "APP_CREATURES_NONE")
		button.custom_minimum_size = Vector2(220, 0)
		button.pressed.connect(func() -> void:
			_open_picker(button, ability_list(), func(chosen: String) -> void:
				var abilities: Dictionary = (TSpeciesFiles.value(project_dir, species_name, "abilities") as Dictionary).duplicate()
				if chosen.is_empty():
					if key == "0":
						return
					abilities.erase(key)
				else:
					abilities[key] = ability_id_of(chosen)
				set_field("abilities", abilities)
				_build_sheet()))
		grid.add_child(button)
	box.add_child(grid)
	return _card(box, TTokens.SPACE_M)


func _stats_card() -> Control:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	box.add_child(_title(&"chart", "APP_CREATURES_STATS"))
	var stats: Dictionary = TSpeciesFiles.value(project_dir, species_name, "base_stats") as Dictionary
	var original: Dictionary = TSpeciesFiles.original_value(species_name, "base_stats") as Dictionary
	var grid: GridContainer = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", TTokens.SPACE_M)
	grid.add_theme_constant_override("v_separation", TTokens.SPACE_XS)
	var total: Label = TUi.label("", TTokens.BODY_STRONG)
	total.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var spins: Dictionary[String, SpinBox] = {}
	var show_total: Callable = func() -> void:
		var sum: int = 0
		for stat: String in TSpeciesFiles.STATS:
			sum += int(spins[stat].value)
		total.text = tr("APP_CREATURES_TOTAL").format({"total": sum})
	for stat: String in TSpeciesFiles.STATS:
		grid.add_child(TUi.label("APP_CREATURES_STAT_" + stat.to_upper(), TTokens.FIELD_LABEL))
		var spin: SpinBox = SpinBox.new()
		spin.min_value = 1
		spin.max_value = STAT_MAX
		spin.value = int(stats.get(stat, 1))
		spins[stat] = spin
		grid.add_child(spin)
		var bar: ProgressBar = ProgressBar.new()
		bar.max_value = STAT_MAX
		bar.value = spin.value
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(260, 12)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grid.add_child(bar)
		var was: Label = TUi.label("", TTokens.CAPTION)
		was.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		was.custom_minimum_size = Vector2(110, 0)
		var show_was: Callable = func(v: float) -> void:
			was.text = tr("APP_CREATURES_WAS").format({"value": int(original.get(stat, 1))}) if int(v) != int(original.get(stat, 1)) else ""
		show_was.call(spin.value)
		grid.add_child(was)
		spin.value_changed.connect(func(v: float) -> void:
			bar.value = v
			show_was.call(v)
			show_total.call()
			var written: Dictionary = {}
			for each: String in TSpeciesFiles.STATS:
				written[each] = int(spins[each].value)
			set_field("base_stats", written))
	show_total.call()
	box.add_child(grid)
	box.add_child(total)
	return _card(box, TTokens.SPACE_M)


func _training_card() -> Control:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	box.add_child(_title(&"percent", "APP_CREATURES_TRAINING"))
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", TTokens.SPACE_M)
	grid.add_theme_constant_override("v_separation", TTokens.SPACE_XS)
	grid.add_child(TUi.label("APP_CREATURES_CATCH_RATE", TTokens.FIELD_LABEL))
	grid.add_child(_spin(0, 255, 1, float(TSpeciesFiles.value(project_dir, species_name, "catch_rate")), func(v: float) -> void: set_field("catch_rate", int(v))))
	grid.add_child(TUi.label("APP_CREATURES_BASE_EXP", TTokens.FIELD_LABEL))
	grid.add_child(_spin(0, 1000, 1, float(TSpeciesFiles.value(project_dir, species_name, "base_exp")), func(v: float) -> void: set_field("base_exp", int(v))))
	grid.add_child(TUi.label("APP_CREATURES_GROWTH", TTokens.FIELD_LABEL))
	var growth: OptionButton = OptionButton.new()
	growth.fit_to_longest_item = false
	for curve: String in TPokemonGrowth.CURVES:
		growth.add_item(tr("APP_CREATURES_GROWTH_" + curve.to_upper()))
	growth.select(maxi(0, TPokemonGrowth.CURVES.find(str(TSpeciesFiles.value(project_dir, species_name, "growth")))))
	growth.item_selected.connect(func(i: int) -> void: set_field("growth", TPokemonGrowth.CURVES[i]))
	grid.add_child(growth)
	box.add_child(grid)
	box.add_child(TUi.label("APP_CREATURES_EV_YIELD", TTokens.FIELD_LABEL))
	var evs: Dictionary = TSpeciesFiles.value(project_dir, species_name, "ev_yield") as Dictionary
	var ev_row: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	var ev_spins: Dictionary[String, SpinBox] = {}
	for stat: String in TSpeciesFiles.STATS:
		var column: VBoxContainer = TUi.vbox(0)
		column.add_child(TUi.label("APP_CREATURES_STAT_" + stat.to_upper(), TTokens.CAPTION))
		var spin: SpinBox = _spin(0, 3, 1, float(evs.get(stat, 0)), func(_v: float) -> void:
			var written: Dictionary = {}
			for each: String in TSpeciesFiles.STATS:
				written[each] = int(ev_spins[each].value)
			set_field("ev_yield", written))
		ev_spins[stat] = spin
		column.add_child(spin)
		ev_row.add_child(column)
	box.add_child(ev_row)
	return _card(box, TTokens.SPACE_M)


func _breeding_card() -> Control:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	box.add_child(_title(&"info", "APP_CREATURES_BREEDING"))
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", TTokens.SPACE_M)
	grid.add_theme_constant_override("v_separation", TTokens.SPACE_XS)
	var gender: String = str(TSpeciesFiles.value(project_dir, species_name, "gender"))
	var ratio: Dictionary = TSpeciesFiles.value(project_dir, species_name, "gender_ratio") as Dictionary
	var mode: OptionButton = OptionButton.new()
	mode.fit_to_longest_item = false
	for key: String in GENDER_MODES:
		mode.add_item(tr(key))
	mode.select(["", "M", "F", "N"].find(gender) if ["", "M", "F", "N"].has(gender) else 0)
	var female: SpinBox = _spin(0, 100, 0.5, float(ratio.get("F", 0.5)) * 100.0, func(v: float) -> void:
		set_field("gender_ratio", {"M": snappedf(1.0 - v / 100.0, 0.0001), "F": snappedf(v / 100.0, 0.0001)}))
	female.suffix = "%"
	female.editable = gender.is_empty()
	mode.item_selected.connect(func(i: int) -> void:
		set_field("gender", ["", "M", "F", "N"][i])
		female.editable = i == 0)
	grid.add_child(TUi.label("APP_CREATURES_GENDER", TTokens.FIELD_LABEL))
	grid.add_child(mode)
	grid.add_child(TUi.label("APP_CREATURES_FEMALE", TTokens.FIELD_LABEL))
	grid.add_child(female)
	grid.add_child(TUi.label("APP_CREATURES_HEIGHT", TTokens.FIELD_LABEL))
	var height: SpinBox = _spin(0.1, 100.0, 0.1, float(TSpeciesFiles.value(project_dir, species_name, "height_m")), func(v: float) -> void: set_field("height_m", snappedf(v, 0.1)))
	height.suffix = "m"
	grid.add_child(height)
	grid.add_child(TUi.label("APP_CREATURES_WEIGHT", TTokens.FIELD_LABEL))
	var weight: SpinBox = _spin(0.1, 1000.0, 0.1, float(TSpeciesFiles.value(project_dir, species_name, "weight_kg")), func(v: float) -> void: set_field("weight_kg", snappedf(v, 0.1)))
	weight.suffix = "kg"
	grid.add_child(weight)
	var groups: Array = TSpeciesFiles.value(project_dir, species_name, "egg_groups") as Array
	for slot: int in 2:
		grid.add_child(TUi.label("APP_CREATURES_EGG_GROUP", TTokens.FIELD_LABEL))
		var picker: OptionButton = OptionButton.new()
		picker.fit_to_longest_item = false
		if slot == 1:
			picker.add_item(tr("APP_CREATURES_NONE"))
		for group: String in TSpeciesFiles.EGG_GROUPS:
			picker.add_item(group)
		var chosen: String = str(groups[slot]) if slot < groups.size() else ""
		var at: int = TSpeciesFiles.EGG_GROUPS.find(chosen)
		picker.select((at + (1 if slot == 1 else 0)) if at >= 0 else 0)
		picker.item_selected.connect(func(i: int) -> void:
			var now: Array = (TSpeciesFiles.value(project_dir, species_name, "egg_groups") as Array).duplicate()
			while now.size() < 2:
				now.append("")
			now[slot] = picker.get_item_text(i) if not (slot == 1 and i == 0) else ""
			var kept: Array = []
			for group: Variant in now:
				if not str(group).is_empty() and not kept.has(str(group)):
					kept.append(str(group))
			set_field("egg_groups", kept))
		grid.add_child(picker)
	box.add_child(grid)
	return _card(box, TTokens.SPACE_M)


## The types a species can have, by name.
static func type_names() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for type: BattleType in BattleDex.get_all_types():
		if type != null and not type.name.is_empty() and type.name not in ["Stellar", "???"]:
			out.append(type.name)
	out.sort()
	return out


## Every ability's name, sorted (read once).
static func ability_list() -> PackedStringArray:
	if _ability_names.is_empty():
		for id: String in BattleDex.get_all_ids("abilities"):
			var ability: BattleAbility = BattleDex.get_ability(id)
			if ability != null and not ability.name.is_empty():
				_ability_names[id] = ability.name
				_ability_ids[ability.name] = id
	var names: PackedStringArray = PackedStringArray(_ability_names.values())
	names.sort()
	return names


static func ability_name(id: String) -> String:
	if id.is_empty():
		return ""
	var ability: BattleAbility = BattleDex.get_ability(id)
	return ability.name if ability != null else id


static func ability_id_of(shown: String) -> String:
	ability_list()
	return _ability_ids.get(shown, BattleUtils.to_id(shown))


func _item_text(name_shown: String, num: int) -> String:
	var changed_mark: String = "  •" if not TSpeciesFiles.read(project_dir, name_shown).is_empty() else ""
	return "#%03d  %s%s" % [num, name_shown, changed_mark]


func _mark_listed(name_shown: String) -> void:
	var at: int = _listed.find(name_shown)
	var species: BattleSpecies = TSpeciesFiles.original(name_shown)
	if at >= 0 and at < list.item_count and species != null:
		list.set_item_text(at, _item_text(name_shown, species.num))


func _icon(name_shown: String) -> Texture2D:
	return _icons.get(name_shown)


func _load_icons() -> void:
	var listed: PackedStringArray = _listed
	if not is_inside_tree():
		await tree_entered
	for i: int in mini(listed.size(), list.item_count):
		if not is_instance_valid(self) or listed != _listed:
			return
		if not _icons.has(_listed[i]):
			_icons[_listed[i]] = TSpeciesArt.menu_icon(project_dir, _listed[i], ICON)
		list.set_item_icon(i, _icons[_listed[i]])
		if i % 40 == 39:
			if not is_inside_tree():
				return
			await get_tree().process_frame


func _open_picker(from: Control, names: PackedStringArray, then: Callable) -> void:
	if _picker != null:
		_picker.queue_free()
	_picker = TSpeciesPicker.new(project_dir, names, func(_shown: String) -> Texture2D: return null)
	_picker.chosen.connect(then)
	add_child(_picker)
	_picker.open_at(from)


func _picker_button(value: String, empty_key: String) -> Button:
	var button: Button = Button.new()
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.clip_text = true
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.text = value if not value.is_empty() else tr(empty_key)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if value.is_empty():
		button.modulate = Color(1, 1, 1, 0.7)
	var arrow: TextureRect = TextureRect.new()
	arrow.texture = TIcons.texture(&"chevron_down", 16)
	arrow.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	arrow.offset_left = -28
	button.add_child(arrow)
	return button


func _spin(low: float, high: float, step: float, value: float, on_change: Callable) -> SpinBox:
	var spin: SpinBox = SpinBox.new()
	spin.min_value = low
	spin.max_value = high
	spin.step = step
	spin.value = value
	spin.value_changed.connect(on_change)
	return spin


func _title(icon: StringName, key: String) -> Control:
	var row: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	row.add_child(_mark(icon))
	row.add_child(TUi.label(key, TTokens.CARD_TITLE))
	return row


func _mark(icon: StringName) -> TextureRect:
	var mark: TextureRect = TextureRect.new()
	mark.texture = TIcons.texture(icon)
	mark.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	return mark


func _card(content: Control, padding: int = TTokens.SPACE_S) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.theme_type_variation = TTokens.CARD_FLUSH
	var inner: MarginContainer = TUi.margin(padding)
	card.add_child(inner)
	inner.add_child(content)
	return card
