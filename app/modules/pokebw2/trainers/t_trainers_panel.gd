class_name TTrainersPanel
extends HBoxContainer
## The editor's Trainers module: the project's trainers (`TTrainerFiles`, `data/trainers/<id>.json`,
## which the game battles with) and the chosen one's sheet. On the left the list (searched by name or
## id), New, Duplicate and Delete; on the right the trainer: its class's sprite, name, class (the
## class sets its base money), single or double battle, base money, its lines (each event in the
## language picked among the game's, in the game's texts), then its team of up to six Pokémon as B2W2's trainer Pokémon: species, level, held item,
## ability (Auto: one of the species'), gender, difficulty (every IV is difficulty × 31 / 255) and
## four moves (none: the last four it learns by its level). Every change is written at once.

## The chosen trainer changed (written).
signal changed(id: String)

const LIST_WIDTH: float = 300.0
const CARD_WIDTH: float = 330.0
const ICON: int = 32
const SPRITE_DIR: String = "res://addons/tessera_pokebw2/battle/trainers/front"

## Move names by id and ids by name, read once from the battle dex.
static var _move_names: Dictionary[String, String] = {}
static var _move_ids: Dictionary[String, String] = {}

var project_dir: String = ""
var trainer_id: String = ""
var trainer: Dictionary = {}
var list: ItemList = null
var search: LineEdit = null
var _listed: PackedStringArray = PackedStringArray()
var _sheet: VBoxContainer = null
var _picker: TSpeciesPicker = null
var _icons: Dictionary[String, Texture2D] = {}
var _sprites: Dictionary[String, Texture2D] = {}
## The language the dialogs are shown and written in (kept while the app runs) and its picker.
static var language: String = ""
var language_picker: OptionButton = null


func _init(p_project_dir: String = "") -> void:
	project_dir = p_project_dir
	add_theme_constant_override("separation", TTokens.SPACE_M)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_list_card())
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(scroll)
	_sheet = TUi.vbox(TTokens.SPACE_M)
	_sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_sheet)
	refresh_list()
	var all: PackedStringArray = TTrainerFiles.ids(project_dir)
	show_trainer(all[0] if not all.is_empty() else "")


## Lists the trainers whose name or id holds the search text, the chosen one selected.
func refresh_list() -> void:
	list.clear()
	_listed = PackedStringArray()
	var needle: String = search.text.strip_edges().to_lower()
	for id: String in TTrainerFiles.ids(project_dir):
		var data: Dictionary = TTrainerFiles.read(project_dir, id)
		var shown: String = str(data.get("name", id))
		if not needle.is_empty() and not shown.to_lower().contains(needle) and not id.contains(needle):
			continue
		_listed.append(id)
		list.add_item(shown, class_sprite(str(data.get("class", ""))))
		list.set_item_tooltip(list.item_count - 1, "%s\n%s" % [id, tr("APP_TRAINERS_TEAM_COUNT").format({"n": (data.get("party", []) as Array).size()})])
		if id == trainer_id:
			list.select(list.item_count - 1)


## Shows a trainer's sheet ("" for none).
func show_trainer(id: String) -> void:
	trainer_id = id
	trainer = TTrainerFiles.read(project_dir, id) if not id.is_empty() else {}
	for i: int in _listed.size():
		if _listed[i] == id:
			list.select(i)
	_build_sheet()


## Makes a trainer and shows it.
func new_trainer(trainer_name: String) -> String:
	var id: String = TTrainerFiles.create(project_dir, trainer_name)
	refresh_list()
	show_trainer(id)
	return id


func duplicate_trainer() -> String:
	if trainer_id.is_empty():
		return ""
	var id: String = TTrainerFiles.copy_of(project_dir, trainer_id)
	refresh_list()
	show_trainer(id)
	return id


func delete_trainer() -> void:
	if trainer_id.is_empty():
		return
	TTrainerFiles.remove(project_dir, trainer_id)
	refresh_list()
	show_trainer(_listed[0] if not _listed.is_empty() else "")


## Sets one of the trainer's fields and writes it.
func set_field(key: String, value: Variant) -> void:
	trainer[key] = value
	_save()


## Sets one field of the Pokémon in slot `index` ("" or [] removes it) and writes the trainer.
func set_pokemon_field(index: int, key: String, value: Variant) -> void:
	var party: Array = trainer.get("party", []) as Array
	if index < 0 or index >= party.size():
		return
	var mon: Dictionary = party[index] as Dictionary
	if (value is String and (value as String).is_empty()) or (value is Array and (value as Array).is_empty()):
		mon.erase(key)
	else:
		mon[key] = value
	_save()


## Adds a Pokémon (`species` at `level`) to the team; false when it has six.
func add_pokemon(species: String, level: int = 5) -> bool:
	var party: Array = trainer.get("party", []) as Array
	if trainer.is_empty() or party.size() >= TTrainerFiles.MAX_PARTY:
		return false
	party.append({"species": species, "level": level, "difficulty": 0})
	trainer["party"] = party
	_save()
	_build_sheet()
	return true


func remove_pokemon(index: int) -> void:
	var party: Array = trainer.get("party", []) as Array
	if index >= 0 and index < party.size():
		party.remove_at(index)
		_save()
		_build_sheet()


func _save() -> void:
	if trainer_id.is_empty():
		return
	TTrainerFiles.write(project_dir, trainer_id, trainer)
	changed.emit(trainer_id)


func _list_card() -> Control:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	var head: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	head.add_child(_mark(&"trainer"))
	var title: Label = TUi.label("APP_TRAINERS_TAB", TTokens.CARD_TITLE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var add: TIconButton = TIconButton.new()
	add.icon_name = &"plus"
	add.tooltip_text = "APP_TRAINERS_NEW"
	add.pressed.connect(ask_new_trainer)
	head.add_child(add)
	box.add_child(head)
	search = LineEdit.new()
	search.placeholder_text = "APP_TRAINERS_SEARCH"
	search.right_icon = TIcons.texture(&"search", 16)
	search.clear_button_enabled = true
	search.text_changed.connect(func(_t: String) -> void: refresh_list())
	box.add_child(search)
	list = ItemList.new()
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.fixed_icon_size = Vector2i(ICON, ICON)
	list.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	list.item_selected.connect(func(i: int) -> void: show_trainer(_listed[i]))
	box.add_child(list)
	var buttons: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	var copy: Button = TUi.button("APP_TRAINERS_DUPLICATE", TTokens.SECONDARY_BUTTON, &"copy")
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.pressed.connect(duplicate_trainer)
	buttons.add_child(copy)
	var delete: Button = TUi.button("APP_TRAINERS_DELETE", TTokens.SECONDARY_BUTTON, &"trash")
	delete.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	delete.pressed.connect(ask_delete_trainer)
	buttons.add_child(delete)
	box.add_child(buttons)
	var card: PanelContainer = _card(box)
	card.custom_minimum_size = Vector2(LIST_WIDTH, 0)
	return card


func ask_new_trainer() -> TDialog:
	var dialog: TDialog = TDialog.new()
	dialog.title = "APP_TRAINERS_NEW"
	var field: LineEdit = LineEdit.new()
	field.placeholder_text = "APP_TRAINERS_NAME"
	dialog.content.add_child(field)
	dialog.add_action("UI_CANCEL", TTokens.SECONDARY_BUTTON, true)
	dialog.add_action("APP_EDITOR_CREATE", TTokens.PRIMARY_BUTTON).pressed.connect(func() -> void:
		if field.text.strip_edges().is_empty():
			return
		new_trainer(field.text.strip_edges())
		dialog.close())
	dialog.open(self)
	field.grab_focus.call_deferred()
	return dialog


func ask_delete_trainer() -> TConfirmDialog:
	if trainer_id.is_empty():
		return null
	var d: TConfirmDialog = TConfirmDialog.ask(self, tr("APP_TRAINERS_DELETE"), tr("APP_TRAINERS_DELETE_ASK").format({"name": str(trainer.get("name", trainer_id))}), tr("APP_TRAINERS_DELETE"), true)
	d.confirmed.connect(delete_trainer)
	return d


func _build_sheet() -> void:
	for child: Node in _sheet.get_children():
		_sheet.remove_child(child)
		child.queue_free()
	if trainer.is_empty():
		var empty: TEmptyState = TEmptyState.new()
		empty.icon_name = &"trainer"
		empty.title = "APP_TRAINERS_EMPTY_TITLE"
		empty.message = "APP_TRAINERS_EMPTY_MESSAGE"
		empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_sheet.add_child(empty)
		return
	_sheet.add_child(_trainer_card())
	_sheet.add_child(_texts_card())
	_sheet.add_child(_team_card())


func _trainer_card() -> Control:
	var row: HBoxContainer = TUi.hbox(TTokens.SPACE_L)
	var sprite: TextureRect = TextureRect.new()
	sprite.texture = class_sprite(str(trainer.get("class", "")))
	sprite.custom_minimum_size = Vector2(112, 112)
	sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(sprite)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", TTokens.SPACE_M)
	grid.add_theme_constant_override("v_separation", TTokens.SPACE_S)
	var name_field: LineEdit = LineEdit.new()
	name_field.text = str(trainer.get("name", ""))
	name_field.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	name_field.text_changed.connect(func(text: String) -> void: set_field("name", text))
	name_field.focus_exited.connect(refresh_list)
	_field(grid, "APP_TRAINERS_NAME", name_field)
	var classes: OptionButton = OptionButton.new()
	classes.fit_to_longest_item = false
	classes.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var ids: PackedStringArray = class_ids()
	for id: String in ids:
		classes.add_item("%s (%s)" % [str(TBw2TrainerClasses.data(id).get("name", id)), id])
		classes.set_item_metadata(classes.item_count - 1, id)
		if id == str(trainer.get("class", "")):
			classes.select(classes.item_count - 1)
	classes.item_selected.connect(func(i: int) -> void:
		var id: String = str(classes.get_item_metadata(i))
		trainer["money"] = int(TBw2TrainerClasses.data(id).get("money", trainer.get("money", 4)))
		set_field("class", id)
		refresh_list()
		_build_sheet())
	_field(grid, "APP_TRAINERS_CLASS", classes)
	var style: OptionButton = OptionButton.new()
	style.add_item(tr("APP_TRAINERS_SINGLE"))
	style.add_item(tr("APP_TRAINERS_DOUBLE"))
	style.select(1 if bool(trainer.get("double", false)) else 0)
	style.item_selected.connect(func(i: int) -> void: set_field("double", i == 1))
	_field(grid, "APP_TRAINERS_BATTLE", style)
	var money: SpinBox = SpinBox.new()
	money.max_value = 255
	money.value = int(trainer.get("money", 4))
	money.tooltip_text = "APP_TRAINERS_MONEY_TIP"
	money.value_changed.connect(func(v: float) -> void: set_field("money", int(v)))
	_field(grid, "APP_TRAINERS_MONEY", money)
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var path: Label = TUi.label(TBw2Trainers.DIR.path_join(trainer_id + ".json"), TTokens.CAPTION)
	path.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	box.add_child(path)
	box.add_child(grid)
	row.add_child(box)
	return _card(row, TTokens.SPACE_M)


## The trainer's lines in one language at a time: a picker of the game's languages (`TGameTexts`,
## the columns of its texts), then for each of `TTrainerFiles.MESSAGE_EVENTS` its name, when it is
## said and its text in that language, written to the game's texts as it changes.
func _texts_card() -> Control:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_M)
	var head: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	head.add_child(_mark(&"info"))
	var title: Label = TUi.label("APP_TRAINERS_DIALOGS", TTokens.CARD_TITLE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(TUi.label("APP_TRAINERS_LANGUAGE", TTokens.FIELD_LABEL))
	var languages: PackedStringArray = TGameTexts.languages(project_dir)
	if not languages.has(language):
		language = languages[0]
	language_picker = OptionButton.new()
	language_picker.fit_to_longest_item = false
	language_picker.custom_minimum_size = Vector2(200, 0)
	language_picker.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for code: String in languages:
		language_picker.add_item(language_name(code))
		language_picker.set_item_metadata(language_picker.item_count - 1, code)
		if code == language:
			language_picker.select(language_picker.item_count - 1)
	language_picker.item_selected.connect(func(i: int) -> void:
		language = str(language_picker.get_item_metadata(i))
		_build_sheet())
	head.add_child(language_picker)
	box.add_child(head)
	for event: String in TTrainerFiles.MESSAGE_EVENTS:
		var row: HBoxContainer = TUi.hbox(TTokens.SPACE_M)
		var about: VBoxContainer = TUi.vbox(TTokens.SPACE_XS)
		about.custom_minimum_size = Vector2(240, 0)
		about.add_child(TUi.label("APP_TRAINERS_EVENT_" + event, TTokens.BODY_STRONG))
		about.add_child(TUi.wrapped_label("APP_TRAINERS_EVENT_%s_TIP" % event, TTokens.CAPTION))
		row.add_child(about)
		var text: TextEdit = TextEdit.new()
		text.text = TTrainerFiles.message_texts(project_dir, trainer, event).get(language, "")
		text.placeholder_text = tr("APP_TRAINERS_NO_LINE")
		text.custom_minimum_size = Vector2(0, 60)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
		text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		var shown_language: String = language
		text.text_changed.connect(func() -> void: set_message(event, shown_language, text.text))
		row.add_child(text)
		box.add_child(row)
	return _card(box, TTokens.SPACE_M)


## A language's name in the editor's language ("es": "Spanish"), with its code.
static func language_name(code: String) -> String:
	var shown: String = TranslationServer.get_locale_name(code)
	return "%s (%s)" % [shown, code] if not shown.is_empty() else code


## Sets the trainer's line for an event in one language: the first time, the event gets its key in
## the game's texts (an older file's `intro` or `defeat` carried into it).
func set_message(event: String, in_language: String, text: String) -> void:
	if trainer_id.is_empty():
		return
	var messages: Dictionary = trainer.get("messages", {}) as Dictionary
	var key: String = str(messages.get(event, ""))
	if key.is_empty():
		key = TTrainerFiles.message_key(trainer_id, event)
		TGameTexts.set_texts(project_dir, key, TTrainerFiles.message_texts(project_dir, trainer, event))
		messages[event] = key
		trainer["messages"] = messages
		trainer.erase("intro" if event == "BEFORE_BATTLE" else ("defeat" if event == "ON_DEFEAT" else ""))
		_save()
	TGameTexts.set_text(project_dir, key, in_language, text)


func _team_card() -> Control:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_M)
	var party: Array = trainer.get("party", []) as Array
	var head: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	head.add_child(_mark(&"pokeball"))
	var title: Label = TUi.label(tr("APP_TRAINERS_TEAM").format({"n": party.size(), "max": TTrainerFiles.MAX_PARTY}), TTokens.CARD_TITLE)
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var add: Button = TUi.button("APP_TRAINERS_ADD_POKEMON", TTokens.PRIMARY_BUTTON, &"plus")
	add.disabled = party.size() >= TTrainerFiles.MAX_PARTY
	add.pressed.connect(func() -> void:
		_open_picker(add, PackedStringArray(), Callable(), func(chosen: String) -> void:
			if not chosen.is_empty():
				add_pokemon(chosen)))
	head.add_child(add)
	box.add_child(head)
	if party.is_empty():
		box.add_child(TUi.wrapped_label("APP_TRAINERS_NO_TEAM", TTokens.SECONDARY_TEXT))
	var grid: HFlowContainer = HFlowContainer.new()
	grid.add_theme_constant_override("h_separation", TTokens.SPACE_M)
	grid.add_theme_constant_override("v_separation", TTokens.SPACE_M)
	for i: int in party.size():
		grid.add_child(_pokemon_card(i, party[i] as Dictionary))
	box.add_child(grid)
	return _card(box, TTokens.SPACE_M)


## A Pokémon of the team: its species (a picker), remove, then level, item, ability, gender,
## difficulty and its four moves.
func _pokemon_card(index: int, mon: Dictionary) -> Control:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	var species: String = str(mon.get("species", ""))
	var head: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	var slot: Label = TUi.label(str(index + 1), TTokens.CAPTION)
	slot.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	head.add_child(slot)
	var pick: Button = _picker_button(species, _species_icon(species), "APP_TRAINERS_CHOOSE_SPECIES")
	pick.pressed.connect(func() -> void:
		_open_picker(pick, PackedStringArray(), Callable(), func(chosen: String) -> void:
			if not chosen.is_empty():
				set_pokemon_field(index, "species", chosen)
				set_pokemon_field(index, "ability", "")
				_build_sheet()))
	head.add_child(pick)
	var remove: TIconButton = TIconButton.new()
	remove.icon_name = &"trash"
	remove.tooltip_text = "APP_TRAINERS_REMOVE_POKEMON"
	remove.pressed.connect(remove_pokemon.bind(index))
	head.add_child(remove)
	box.add_child(head)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", TTokens.SPACE_S)
	grid.add_theme_constant_override("v_separation", TTokens.SPACE_XS)
	var level: SpinBox = SpinBox.new()
	level.min_value = 1
	level.max_value = 100
	level.value = int(mon.get("level", 5))
	level.value_changed.connect(func(v: float) -> void: set_pokemon_field(index, "level", int(v)))
	_field(grid, "APP_TRAINERS_LEVEL", level)
	var item: String = str(mon.get("item", ""))
	var item_button: Button = _picker_button(item, TBw2EventPanel.item_icon(item), "APP_TRAINERS_NO_ITEM")
	item_button.pressed.connect(func() -> void:
		_open_picker(item_button, TBw2EventPanel.item_ids(), TBw2EventPanel.item_icon, func(chosen: String) -> void:
			set_pokemon_field(index, "item", chosen)
			_build_sheet()))
	_field(grid, "APP_TRAINERS_ITEM", item_button)
	var ability: OptionButton = OptionButton.new()
	ability.fit_to_longest_item = false
	ability.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	ability.add_item(tr("APP_TRAINERS_AUTO"))
	ability.set_item_metadata(0, "")
	for entry: Array in abilities_of(species):
		ability.add_item(str(entry[1]))
		ability.set_item_metadata(ability.item_count - 1, str(entry[0]))
		if str(entry[0]) == str(mon.get("ability", "")):
			ability.select(ability.item_count - 1)
	ability.item_selected.connect(func(i: int) -> void: set_pokemon_field(index, "ability", str(ability.get_item_metadata(i))))
	_field(grid, "APP_TRAINERS_ABILITY", ability)
	var gender: OptionButton = OptionButton.new()
	for key: String in ["APP_TRAINERS_AUTO", "APP_TRAINERS_MALE", "APP_TRAINERS_FEMALE"]:
		gender.add_item(tr(key))
	gender.select(["", "M", "F"].find(str(mon.get("gender", ""))))
	gender.item_selected.connect(func(i: int) -> void: set_pokemon_field(index, "gender", ["", "M", "F"][i]))
	_field(grid, "APP_TRAINERS_GENDER", gender)
	var difficulty: SpinBox = SpinBox.new()
	difficulty.max_value = 255
	difficulty.value = int(mon.get("difficulty", 0))
	difficulty.tooltip_text = "APP_TRAINERS_DIFFICULTY_TIP"
	var ivs: Label = TUi.label("", TTokens.CAPTION)
	ivs.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var show_ivs: Callable = func(v: float) -> void: ivs.text = tr("APP_TRAINERS_IVS").format({"iv": floori(v * TPokemon.MAX_IV / 255.0)})
	show_ivs.call(difficulty.value)
	difficulty.value_changed.connect(func(v: float) -> void:
		show_ivs.call(v)
		set_pokemon_field(index, "difficulty", int(v)))
	var difficulty_row: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	difficulty_row.add_child(difficulty)
	difficulty_row.add_child(ivs)
	_field(grid, "APP_TRAINERS_DIFFICULTY", difficulty_row)
	box.add_child(grid)
	box.add_child(TUi.label("APP_TRAINERS_MOVES", TTokens.FIELD_LABEL))
	var moves: GridContainer = GridContainer.new()
	moves.columns = 2
	moves.add_theme_constant_override("h_separation", TTokens.SPACE_XS)
	moves.add_theme_constant_override("v_separation", TTokens.SPACE_XS)
	var known: PackedStringArray = PackedStringArray()
	for move: Variant in mon.get("moves", []) as Array:
		known.append(str(move))
	for m: int in 4:
		var move_id: String = known[m] if m < known.size() else ""
		var move_button: Button = _picker_button(move_name(move_id), null, "APP_TRAINERS_BY_LEVEL")
		move_button.pressed.connect(func() -> void:
			_open_picker(move_button, move_list(), func(_shown: String) -> Texture2D: return null, func(chosen: String) -> void:
				set_moves(index, m, move_id_of(chosen))))
		moves.add_child(move_button)
	box.add_child(moves)
	var card: PanelContainer = _card(box, TTokens.SPACE_M)
	card.custom_minimum_size = Vector2(CARD_WIDTH, 0)
	return card


## Sets move `slot` (0-3) of the Pokémon `index` ("" removes it; the moves stay in order).
func set_moves(index: int, slot: int, move_id: String) -> void:
	var party: Array = trainer.get("party", []) as Array
	if index < 0 or index >= party.size():
		return
	var moves: Array = ((party[index] as Dictionary).get("moves", []) as Array).duplicate()
	while moves.size() <= slot:
		moves.append("")
	moves[slot] = move_id
	var kept: Array = []
	for move: Variant in moves:
		if not str(move).is_empty():
			kept.append(str(move))
	set_pokemon_field(index, "moves", kept)
	_build_sheet()


## The project's trainer classes (`TBw2TrainerClasses`), sorted by name.
static func class_ids() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(TBw2TrainerClasses.FILE))
	if parsed is Dictionary:
		for id: Variant in parsed as Dictionary:
			out.append(str(id))
	out.sort()
	return out


## A species' abilities as [id, name] pairs (its slots 0, 1 and hidden).
static func abilities_of(species: String) -> Array[Array]:
	var out: Array[Array] = []
	var entry: BattleSpecies = BattleDex.get_species(species) if not species.is_empty() else null
	if entry == null:
		return out
	var abilities: Dictionary[String, BattleAbility] = entry.resolved().abilities
	for slot: String in ["0", "1", "H"]:
		var ability: BattleAbility = abilities.get(slot)
		if ability != null:
			out.append([String(ability.get_id()), ability.name])
	return out


## Every move's name, sorted (read once).
static func move_list() -> PackedStringArray:
	if _move_names.is_empty():
		for id: String in BattleDex.get_all_ids("moves"):
			var move: BattleMove = BattleDex.get_move(id)
			if move != null:
				_move_names[id] = move.name
				_move_ids[move.name] = id
	var names: PackedStringArray = PackedStringArray(_move_names.values())
	names.sort()
	return names


static func move_name(id: String) -> String:
	if id.is_empty():
		return ""
	if _move_names.has(id):
		return _move_names[id]
	var move: BattleMove = BattleDex.get_move(id)
	return move.name if move != null else id


static func move_id_of(shown: String) -> String:
	if shown.is_empty():
		return ""
	move_list()
	return _move_ids.get(shown, shown)


## The first frame of a trainer class's front sprite, null when it was not imported.
func class_sprite(class_id: String) -> Texture2D:
	var front: String = str(TBw2TrainerClasses.data(class_id).get("front", ""))
	if front.is_empty():
		return null
	if not _sprites.has(front):
		_sprites[front] = null
		var anim: Variant = JSON.parse_string(FileAccess.get_file_as_string(SPRITE_DIR.path_join(front).path_join("anim.json")))
		var sheet: Texture2D = load(SPRITE_DIR.path_join(front).path_join("frames.png")) as Texture2D if ResourceLoader.exists(SPRITE_DIR.path_join(front).path_join("frames.png")) else null
		if anim is Dictionary and sheet != null and not ((anim as Dictionary).get("frames", []) as Array).is_empty():
			var rect: Array = ((anim as Dictionary)["frames"] as Array)[0].get("rect", [0, 0, 0, 0]) as Array
			var piece: AtlasTexture = AtlasTexture.new()
			piece.atlas = sheet
			piece.region = Rect2(float(rect[0]), float(rect[1]), float(rect[2]), float(rect[3]))
			_sprites[front] = piece
	return _sprites[front]


func _species_icon(species: String) -> Texture2D:
	if species.is_empty():
		return null
	if not _icons.has(species):
		_icons[species] = TSpeciesArt.menu_icon(project_dir, species, ICON)
	return _icons[species]


func _open_picker(from: Control, names: PackedStringArray, icon_of: Callable, then: Callable) -> void:
	if _picker != null:
		_picker.queue_free()
	_picker = TSpeciesPicker.new(project_dir, names, icon_of)
	_picker.chosen.connect(then)
	add_child(_picker)
	_picker.open_at(from)


## A framed picker button: icon, the value (or `empty_key` when empty) and an arrow.
func _picker_button(value: String, icon: Texture2D, empty_key: String) -> Button:
	var button: Button = Button.new()
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.clip_text = true
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.text = value if not value.is_empty() else tr(empty_key)
	button.icon = icon
	button.expand_icon = false
	button.add_theme_constant_override("icon_max_width", ICON)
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


func _field(grid: GridContainer, key: String, control: Control) -> void:
	grid.add_child(TUi.label(key, TTokens.FIELD_LABEL))
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(control)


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
