class_name TBw2EventPanel
extends VBoxContainer
## The Pokémon fields of an event in the map editor's Events tab (its `TBw2FieldEvent` component,
## the child `Pokemon`): what it is, then for items, hidden items and berry trees the item (a search
## with icons) and how many; for a static Pokémon the species and level; for a trainer one of the
## project's trainers (the Trainers module: its summary and a button to open it there; the character
## keeps its sight), or its own fields: name, class, money, double, sight, texts and team (up to six,
## species and level), which "Make it a project trainer" turns into one; or an obstacle a field move
## clears (a tree for Cut, a rock for Rock Smash, a boulder for Strength), which has no fields. Each change is one undo step
## of the map.

const COMPONENT: String = "Pokemon"
const SCRIPT: String = "res://addons/tessera_pokebw2/field/t_bw2_field_event.gd"
const KINDS: PackedStringArray = ["APP_BW2_EVENT_ITEM", "APP_BW2_EVENT_HIDDEN_ITEM", "APP_BW2_EVENT_BERRY_TREE", "APP_BW2_EVENT_STATIC", "APP_BW2_EVENT_TRAINER",
	"APP_BW2_EVENT_CUT_TREE", "APP_BW2_EVENT_ROCK_SMASH", "APP_BW2_EVENT_STRENGTH_BOULDER"]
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
			var chosen_id: String = event.component_text("trainer_id")
			_field(grid, "APP_BW2_EVENT_TRAINER", _trainer_picker(chosen_id))
			if not chosen_id.is_empty():
				_field(grid, "APP_BW2_EVENT_SIGHT", _spin(0, 10, event.component_text("sight", "3").to_int(), func(v: int) -> void:
					_apply(func() -> void: event.set_component_raw("sight", str(v) if v != 3 else ""))))
				var lacking: String = TTrainerFiles.problems_text(project_dir, chosen_id)
				if not lacking.is_empty():
					var warning: Label = TUi.wrapped_label(tr("APP_TRAINERS_LACKS").format({"what": lacking}), TTokens.CAPTION)
					warning.name = "TrainerWarning"
					warning.modulate = Color(1.0, 0.75, 0.4)
					warning.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
					add_child(warning)
				add_child(_trainer_summary(chosen_id))
				add_child(HSeparator.new())
				return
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
			var make: Button = TUi.button("APP_BW2_EVENT_TRAINER_MAKE", TTokens.SECONDARY_BUTTON, &"trainer")
			make.tooltip_text = "APP_BW2_EVENT_TRAINER_MAKE_TIP"
			make.pressed.connect(make_project_trainer)
			add_child(make)
	add_child(HSeparator.new())


## The trainer the character battles with: its own fields, or one of the project's trainers
## (`TTrainerFiles`), by name. A trainer that is not ready (`TTrainerFiles.problems`: no Pokémon with a
## species, no Before the battle or On defeat line in the main language) is listed disabled, marked
## incomplete, with what it lacks.
func _trainer_picker(chosen_id: String) -> OptionButton:
	var picker_button: OptionButton = OptionButton.new()
	picker_button.fit_to_longest_item = false
	picker_button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	picker_button.add_item(tr("APP_BW2_EVENT_TRAINER_OWN"))
	picker_button.set_item_metadata(0, "")
	for id: String in TTrainerFiles.ids(project_dir):
		var shown: String = str(TTrainerFiles.read(project_dir, id).get("name", id))
		var lacking: String = TTrainerFiles.problems_text(project_dir, id)
		picker_button.add_item(shown if lacking.is_empty() else tr("APP_TRAINERS_INCOMPLETE").format({"name": shown}))
		picker_button.set_item_metadata(picker_button.item_count - 1, id)
		picker_button.set_item_tooltip(picker_button.item_count - 1, id if lacking.is_empty() else tr("APP_TRAINERS_LACKS").format({"what": lacking}))
		picker_button.set_item_disabled(picker_button.item_count - 1, not lacking.is_empty() and id != chosen_id)
		if id == chosen_id:
			picker_button.select(picker_button.item_count - 1)
	if not chosen_id.is_empty() and picker_button.selected == 0:
		picker_button.add_item(tr("APP_BW2_EVENT_TRAINER_MISSING").format({"id": chosen_id}))
		picker_button.set_item_metadata(picker_button.item_count - 1, chosen_id)
		picker_button.select(picker_button.item_count - 1)
	picker_button.item_selected.connect(func(i: int) -> void: set_trainer(str(picker_button.get_item_metadata(i))))
	return picker_button


## Makes the character battle with the project trainer `id` ("": its own fields). A trainer that is not
## ready is refused (false), unless `force` (the trainer just made from the character's own fields).
func set_trainer(id: String, force: bool = false) -> bool:
	if not force and not id.is_empty() and id != event.component_text("trainer_id") and not TTrainerFiles.is_ready(project_dir, id):
		return false
	_apply(func() -> void: event.set_component_raw("trainer_id", TMapEvent.raw_string(id) if not id.is_empty() else ""))
	return true


## A project trainer's name, class and team, and the button that opens it in the Trainers module.
func _trainer_summary(id: String) -> Control:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	var data: Dictionary = TTrainerFiles.read(project_dir, id)
	if data.is_empty():
		box.add_child(TUi.wrapped_label(tr("APP_BW2_EVENT_TRAINER_MISSING").format({"id": id}), TTokens.ERROR_TEXT))
		return box
	var title: Label = TUi.label("%s · %s" % [str(data.get("name", id)), str(TBw2TrainerClasses.data(str(data.get("class", ""))).get("name", data.get("class", "")))], TTokens.BODY_STRONG)
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	box.add_child(title)
	var team: HFlowContainer = HFlowContainer.new()
	for mon: Variant in data.get("party", []) as Array:
		var fields: Dictionary = mon as Dictionary
		var icon: TextureRect = TextureRect.new()
		icon.texture = species_icon(str(fields.get("species", "")))
		icon.custom_minimum_size = Vector2(ICON, ICON)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		icon.tooltip_text = "%s · %s %d" % [str(fields.get("species", "")), tr("APP_TRAINERS_LEVEL"), int(fields.get("level", 5))]
		team.add_child(icon)
	box.add_child(team)
	var open: Button = TUi.button("APP_BW2_EVENT_TRAINER_OPEN", TTokens.SECONDARY_BUTTON, &"trainer")
	open.pressed.connect(func() -> void: open_in_trainers(id))
	box.add_child(open)
	return box


## Shows the project trainer `id` in the editor's Trainers module.
func open_in_trainers(id: String) -> bool:
	var node: Node = self
	while node != null and not node is TEditorScreen:
		node = node.get_parent()
	var editor: TEditorScreen = node as TEditorScreen
	if editor == null or not editor.show_tab_id(&"trainers"):
		return false
	var holder: VBoxContainer = editor.area_bodies.get(&"trainers")
	var panel: TTrainersPanel = holder.get_child(holder.get_child_count() - 1) as TTrainersPanel if holder != null and holder.get_child_count() > 0 else null
	if panel != null:
		panel.refresh_list()
		panel.show_trainer(id)
	return panel != null


## Turns the character's own trainer (name, class, money, double, texts, team) into a trainer of the
## project and makes the character battle with it; its texts become its lines before the battle and
## on losing, the same in every language of the game until translated. Returns its id.
func make_project_trainer() -> String:
	var trainer_name: String = event.component_text("trainer_name")
	if trainer_name.is_empty():
		trainer_name = event.name
	var party: Array = []
	for entry: String in team_of(event):
		party.append(TTrainerFiles.pokemon_fields(entry))
	var id: String = TTrainerFiles.free_id(project_dir, trainer_name)
	var messages: Dictionary = {}
	for pair: Array in [["BEFORE_BATTLE", "intro_text"], ["ON_DEFEAT", "defeat_text"]]:
		var text: String = event.component_text(str(pair[1]))
		if text.is_empty():
			continue
		var key: String = TTrainerFiles.message_key(id, str(pair[0]))
		var values: Dictionary[String, String] = {}
		for language: String in TGameTexts.languages(project_dir):
			values[language] = text
		TGameTexts.set_texts(project_dir, key, values)
		messages[str(pair[0])] = key
	TTrainerFiles.write(project_dir, id, {"name": trainer_name, "class": event.component_text("trainer_class"),
		"double": event.component_text("double_battle") == "true", "money": event.component_text("money_base", "4").to_int(),
		"messages": messages, "party": party})
	set_trainer(id, true)
	return id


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
