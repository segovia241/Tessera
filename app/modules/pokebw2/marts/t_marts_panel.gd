class_name TMartsPanel
extends VBoxContainer
## The Marts tab: the game's marts (`data/marts.json` of the project, read by `TBw2Shop`): pick a
## mart or add one by its id (what `pokemart(ID)` names), its name, and its items, each with the flag
## that puts it on sale (empty: always) and the badges it needs. Every change is written at once.

const FILE: String = "data/marts.json"

var project_path: String = ""
var marts: Dictionary = {}
var current: String = ""
var picker: OptionButton = null
var name_field: LineEdit = null
var rows: VBoxContainer = null
var new_id: LineEdit = null


func _init(p_project_path: String = "") -> void:
	project_path = p_project_path
	add_theme_constant_override("separation", TTokens.SPACE_S)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(TUi.wrapped_label("APP_MARTS_INFO", TTokens.CAPTION))
	var top: HBoxContainer = TUi.hbox(TTokens.SPACE_XS)
	picker = OptionButton.new()
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.item_selected.connect(_on_picked)
	top.add_child(picker)
	add_child(top)
	var adding: HBoxContainer = TUi.hbox(TTokens.SPACE_XS)
	new_id = LineEdit.new()
	new_id.placeholder_text = "APP_MARTS_NEW_ID"
	new_id.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	adding.add_child(new_id)
	var add: Button = TUi.button("APP_MARTS_ADD", TTokens.SECONDARY_BUTTON, &"plus")
	add.pressed.connect(add_mart)
	adding.add_child(add)
	add_child(adding)
	add_child(TUi.label("APP_MARTS_NAME", TTokens.FIELD_LABEL))
	name_field = LineEdit.new()
	name_field.text_changed.connect(_on_name_changed)
	add_child(name_field)
	var header: HBoxContainer = TUi.hbox(TTokens.SPACE_XS)
	for key: String in ["APP_MARTS_ITEM", "APP_MARTS_FLAG", "APP_MARTS_BADGES"]:
		var label: Label = TUi.label(key, TTokens.FIELD_LABEL)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		header.add_child(label)
	add_child(header)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rows = TUi.vbox(TTokens.SPACE_XS)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	add_child(scroll)
	var add_item: Button = TUi.button("APP_MARTS_ADD_ITEM", TTokens.SECONDARY_BUTTON, &"plus")
	add_item.pressed.connect(add_row)
	add_child(add_item)
	load_file()


func file_path() -> String:
	return project_path.path_join(FILE)


func load_file() -> void:
	marts = {}
	if FileAccess.file_exists(file_path()):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(file_path()))
		if parsed is Dictionary:
			marts = parsed
	if current.is_empty() or not marts.has(current):
		current = str(marts.keys()[0]) if not marts.is_empty() else ""
	_refresh_picker()
	_show_mart()


func save() -> Error:
	DirAccess.make_dir_recursive_absolute(file_path().get_base_dir())
	var file: FileAccess = FileAccess.open(file_path(), FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(marts, " ", false) + "\n")
	return OK


## Adds a mart with the id written (in capitals, as scripts name it) and shows it.
func add_mart() -> void:
	var id: String = new_id.text.strip_edges().to_upper().replace(" ", "_")
	if id.is_empty() or marts.has(id):
		return
	marts[id] = {"name": id.capitalize(), "items": []}
	current = id
	new_id.text = ""
	save()
	_refresh_picker()
	_show_mart()


func add_row() -> void:
	if current.is_empty():
		return
	_items().append({"item": ""})
	save()
	_show_mart()


func _items() -> Array:
	var mart: Dictionary = marts.get(current, {})
	if not mart.has("items"):
		mart["items"] = []
	return mart["items"]


func _refresh_picker() -> void:
	picker.clear()
	var ids: Array = marts.keys()
	ids.sort()
	for i: int in ids.size():
		picker.add_item(str(ids[i]))
		if str(ids[i]) == current:
			picker.select(i)


func _on_picked(index: int) -> void:
	current = picker.get_item_text(index)
	_show_mart()


func _on_name_changed(text: String) -> void:
	if current.is_empty():
		return
	(marts[current] as Dictionary)["name"] = text
	save()


func _show_mart() -> void:
	for child: Node in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	name_field.editable = not current.is_empty()
	name_field.text = str((marts.get(current, {}) as Dictionary).get("name", ""))
	if current.is_empty():
		return
	var items: Array = _items()
	for i: int in items.size():
		rows.add_child(_row(i, items[i] as Dictionary))


func _row(index: int, entry: Dictionary) -> HBoxContainer:
	var row: HBoxContainer = TUi.hbox(TTokens.SPACE_XS)
	var item: LineEdit = LineEdit.new()
	item.text = str(entry.get("item", ""))
	item.placeholder_text = "potion"
	item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item.text_changed.connect(_set_field.bind(index, "item"))
	row.add_child(item)
	var flag: LineEdit = LineEdit.new()
	flag.text = str(entry.get("flag", ""))
	flag.placeholder_text = "APP_MARTS_ALWAYS"
	flag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flag.text_changed.connect(_set_field.bind(index, "flag"))
	row.add_child(flag)
	var badges: SpinBox = SpinBox.new()
	badges.min_value = 0
	badges.max_value = 8
	badges.value = int(entry.get("badges", 0))
	badges.value_changed.connect(_set_badges.bind(index))
	row.add_child(badges)
	var remove: TIconButton = TIconButton.new()
	remove.icon_name = &"trash"
	remove.tooltip_text = "APP_MARTS_REMOVE_ITEM"
	remove.pressed.connect(_remove.bind(index))
	row.add_child(remove)
	return row


func _set_field(text: String, index: int, field: String) -> void:
	var entry: Dictionary = _items()[index]
	if text.strip_edges().is_empty() and field != "item":
		entry.erase(field)
	else:
		entry[field] = text.strip_edges()
	save()


func _set_badges(value: float, index: int) -> void:
	var entry: Dictionary = _items()[index]
	if int(value) <= 0:
		entry.erase("badges")
	else:
		entry["badges"] = int(value)
	save()


func _remove(index: int) -> void:
	_items().remove_at(index)
	save()
	_show_mart()
