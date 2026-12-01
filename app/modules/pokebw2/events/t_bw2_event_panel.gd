class_name TBw2EventPanel
extends VBoxContainer
## The Pokémon fields of an event in the map editor's Events tab (its `TBw2FieldEvent` component,
## the child `Pokemon`): what it is, then for items, hidden items and berry trees the item (a search
## with icons) and how many; for a static Pokémon the species and level; for a trainer the team (up to
## six, species and level), how far it sees and what it says before and after the battle. Each
## change is one undo step of the map.

const COMPONENT: String = "Pokemon"
const SCRIPT: String = "res://addons/tessera_pokebw2/field/t_bw2_field_event.gd"
const KINDS: PackedStringArray = ["APP_BW2_EVENT_ITEM", "APP_BW2_EVENT_HIDDEN_ITEM", "APP_BW2_EVENT_BERRY_TREE", "APP_BW2_EVENT_STATIC", "APP_BW2_EVENT_TRAINER"]
const ITEM: int = 0
const HIDDEN_ITEM: int = 1
const BERRY_TREE: int = 2
const STATIC: int = 3
const TRAINER: int = 4
const TEAM_SIZE: int = 6
const ICON: int = 32

var map: TEditorMap = null
var event: TMapEvent = null
var edit: Callable = Callable()
var project_dir: String = ""
var picker: TSpeciesPicker = null


func _init(p_map: TEditorMap = null, p_event: TMapEvent = null, p_edit: Callable = Callable(), p_project_dir: String = "") -> void:
	map = p_map
	event = p_event
	edit = p_edit
	project_dir = p_project_dir
	add_theme_constant_override("separation", TTokens.SPACE_S)
	if event == null:
		return
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", TTokens.SPACE_S)
	grid.add_theme_constant_override("v_separation", TTokens.SPACE_XS)
	add_child(grid)
	var kind: int = kind_of(event)
	var kinds: OptionButton = OptionButton.new()
	kinds.fit_to_longest_item = false
	for key: String in KINDS:
		kinds.add_item(key)
	kinds.select(kind)
	kinds.item_selected.connect(func(i: int) -> void: _apply(func() -> void: event.set_component_raw("kind", str(i) if i > 0 else "")))
	_field(grid, "APP_BW2_EVENT_KIND", kinds)
	match kind:
		ITEM, HIDDEN_ITEM, BERRY_TREE:
			var item: String = event.component_text("item")
			_field(grid, "APP_BW2_EVENT_ITEM_ID", _pick_button(item, item_icon(item), func(button: Button) -> void:
				_open_picker(button, item_ids(), item_icon, func(chosen: String) -> void:
					_apply(func() -> void: event.set_component_raw("item", TMapEvent.raw_string(chosen) if not chosen.is_empty() else "")))))
			_field(grid, "APP_BW2_EVENT_QUANTITY", _spin(1, 99, event.component_text("quantity", "1").to_int(), func(v: int) -> void:
				_apply(func() -> void: event.set_component_raw("quantity", str(v) if v != 1 else ""))))
		STATIC:
			var species: String = event.component_text("species")
			_field(grid, "APP_BW2_EVENT_SPECIES", _pick_button(species, species_icon(species), func(button: Button) -> void:
				_open_picker(button, PackedStringArray(), species_icon, func(chosen: String) -> void:
					_apply(func() -> void: event.set_component_raw("species", TMapEvent.raw_string(chosen) if not chosen.is_empty() else "")))))
			_field(grid, "APP_BW2_EVENT_LEVEL", _spin(1, 100, event.component_text("level", "50").to_int(), func(v: int) -> void:
				_apply(func() -> void: event.set_component_raw("level", str(v) if v != 50 else ""))))
		TRAINER:
			_field(grid, "APP_BW2_EVENT_TRAINER_NAME", _line(event.component_text("trainer_name"), func(text: String) -> void:
				_apply(func() -> void: event.set_component_raw("trainer_name", TMapEvent.raw_string(text) if not text.is_empty() else ""))))
			_field(grid, "APP_BW2_EVENT_TRAINER_CLASS", _line(event.component_text("trainer_class"), func(text: String) -> void:
				_apply(func() -> void: event.set_component_raw("trainer_class", TMapEvent.raw_string(text.strip_edges().to_lower()) if not text.strip_edges().is_empty() else ""))))
			_field(grid, "APP_BW2_EVENT_MONEY", _spin(0, 255, event.component_text("money_base", "4").to_int(), func(v: int) -> void:
				_apply(func() -> void: event.set_component_raw("money_base", str(v) if v != 4 else ""))))
			_field(grid, "APP_BW2_EVENT_DOUBLE", _check(event.component_text("double_battle") == "true", func(on: bool) -> void:
				_apply(func() -> void: event.set_component_raw("double_battle", "true" if on else ""))))
			_field(grid, "APP_BW2_EVENT_SIGHT", _spin(0, 10, event.component_text("sight", "3").to_int(), func(v: int) -> void:
				_apply(func() -> void: event.set_component_raw("sight", str(v) if v != 3 else ""))))
			_field(grid, "APP_BW2_EVENT_INTRO", _line(event.component_text("intro_text"), func(text: String) -> void:
				_apply(func() -> void: event.set_component_raw("intro_text", TMapEvent.raw_string(text) if not text.is_empty() else ""))))
			_field(grid, "APP_BW2_EVENT_DEFEAT", _line(event.component_text("defeat_text"), func(text: String) -> void:
				_apply(func() -> void: event.set_component_raw("defeat_text", TMapEvent.raw_string(text) if not text.is_empty() else ""))))
			add_child(TUi.label("APP_BW2_EVENT_TEAM", TTokens.SECONDARY_TEXT))
			var team: PackedStringArray = team_of(event)
			for i: int in team.size():
				add_child(_team_row(team, i))
			if team.size() < TEAM_SIZE:
				var add: Button = TUi.button("APP_BW2_EVENT_TEAM_ADD", TTokens.SECONDARY_BUTTON, &"plus")
				add.pressed.connect(func() -> void:
					_open_picker(add, PackedStringArray(), species_icon, func(chosen: String) -> void:
						if chosen.is_empty():
							return
						var grown: PackedStringArray = team.duplicate()
						grown.append("%s %d" % [chosen, 5])
						set_team(grown)))
				add_child(add)
	add_child(HSeparator.new())


## What the component is (`ITEM`…`TRAINER`).
static func kind_of(value: TMapEvent) -> int:
	return value.component_text("kind", "0").to_int()


## A trainer's team: "Species level" entries.
static func team_of(value: TMapEvent) -> PackedStringArray:
	var raw: String = value.component.get("party", "")
	var out: PackedStringArray = PackedStringArray()
	var at: int = raw.find("\"")
	while at >= 0:
		var close: int = raw.find("\"", at + 1)
		if close < 0:
			break
		out.append(raw.substr(at + 1, close - at - 1))
		at = raw.find("\"", close + 1)
	return out


func set_team(team: PackedStringArray) -> void:
	var parts: PackedStringArray = PackedStringArray()
	for entry: String in team:
		parts.append(TMapEvent.raw_string(entry))
	_apply(func() -> void: event.set_component_raw("party", "PackedStringArray(%s)" % ", ".join(parts) if not team.is_empty() else ""))


static func item_ids() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for key: Variant in TBw2Items.data():
		out.append(str(key))
	out.sort()
	return out


static func item_icon(id: String) -> Texture2D:
	var path: String = TBw2Items.icon_path(id) if not id.is_empty() else ""
	return load(path) as Texture2D if not path.is_empty() else null


func species_icon(species: String) -> Texture2D:
	return TSpeciesArt.menu_icon(project_dir, species, ICON) if not species.is_empty() else null


func _team_row(team: PackedStringArray, index: int) -> Control:
	var row: HBoxContainer = TUi.hbox(TTokens.SPACE_XS)
	var parts: PackedStringArray = team[index].rsplit(" ", true, 1)
	var species: String = parts[0]
	var level: int = parts[1].to_int() if parts.size() > 1 else 5
	var button: Button = _pick_button(species, species_icon(species), func(from: Button) -> void:
		_open_picker(from, PackedStringArray(), species_icon, func(chosen: String) -> void:
			var changed: PackedStringArray = team.duplicate()
			if chosen.is_empty():
				changed.remove_at(index)
			else:
				changed[index] = "%s %d" % [chosen, level]
			set_team(changed)))
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(button)
	row.add_child(_spin(1, 100, level, func(v: int) -> void:
		var changed: PackedStringArray = team.duplicate()
		changed[index] = "%s %d" % [species, v]
		set_team(changed)))
	return row


func _apply(change: Callable) -> void:
	if edit.is_valid():
		edit.call(change)


func _field(grid: GridContainer, key: String, control: Control) -> void:
	grid.add_child(TUi.label(key, TTokens.SECONDARY_TEXT))
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(control)


func _pick_button(text: String, icon: Texture2D, on_press: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text if not text.is_empty() else "—"
	button.icon = icon
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.clip_text = true
	button.custom_minimum_size = Vector2(100, 0)
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.add_theme_constant_override("icon_max_width", ICON)
	button.pressed.connect(func() -> void: on_press.call(button))
	return button


func _open_picker(from: Control, names: PackedStringArray, icon_of: Callable, on_chosen: Callable) -> void:
	if picker != null and is_instance_valid(picker):
		picker.queue_free()
	picker = TSpeciesPicker.new(project_dir, names, icon_of)
	picker.chosen.connect(func(chosen: String) -> void: on_chosen.call(chosen))
	add_child(picker)
	picker.open_at(from)


func _check(value: bool, on_change: Callable) -> CheckBox:
	var box: CheckBox = CheckBox.new()
	box.button_pressed = value
	box.toggled.connect(func(on: bool) -> void: on_change.call(on))
	return box


func _spin(low: int, high: int, value: int, on_change: Callable) -> SpinBox:
	var spin: SpinBox = SpinBox.new()
	spin.min_value = low
	spin.max_value = high
	spin.value = value
	spin.custom_minimum_size = Vector2(72, 0)
	spin.get_line_edit().expand_to_text_length = false
	spin.get_line_edit().add_theme_constant_override("minimum_character_width", 1)
	spin.value_changed.connect(func(v: float) -> void: on_change.call(int(v)))
	return spin


func _line(value: String, on_set: Callable) -> LineEdit:
	var line: LineEdit = LineEdit.new()
	line.text = value
	line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	line.custom_minimum_size = Vector2(100, 0)
	var commit: Callable = func() -> void:
		if line.text != value:
			on_set.call(line.text)
	line.text_submitted.connect(func(_text: String) -> void: commit.call())
	line.focus_exited.connect(commit)
	return line
