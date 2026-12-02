class_name TCreditsPanel
extends HBoxContainer
## The editor's Credits module: the people (or groups) whose work the project uses (`TCredits`,
## `data/credits.json`). Left, the people, searched by name or by what is used of theirs, each with
## how many things (New person). Right, the chosen one: the name, Delete person, and the list of what
## the project uses of theirs, one line each (Add, change, move up or down, remove). Every change is
## written at once.

## The credits changed (written).
signal changed

const LIST_WIDTH: int = 280

var project_dir: String = ""
var data: Dictionary = {}
## The index of the person shown (-1 for none).
var current: int = -1
var list: ItemList = null
var search: LineEdit = null
var name_field: LineEdit = null
var _listed: PackedInt32Array = PackedInt32Array()
var _sheet: VBoxContainer = null
## The fields of the shown person's uses, in order.
var use_fields: Array[LineEdit] = []


func _init(p_project_dir: String = "") -> void:
	project_dir = p_project_dir
	add_theme_constant_override("separation", TTokens.SPACE_M)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	data = TCredits.read(project_dir)
	add_child(_list_card())
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(scroll)
	_sheet = TUi.vbox(TTokens.SPACE_M)
	_sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_sheet)
	show_person(0 if not TCredits.people(data).is_empty() else -1)


## Adds a person and shows them; returns their index.
func new_person(person_name: String = "") -> int:
	var shown: String = person_name if not person_name.is_empty() else tr("APP_CREDITS_NEW_NAME").format({"n": TCredits.people(data).size() + 1})
	(data["people"] as Array).append({"name": shown, "uses": []})
	_write()
	if search != null:
		search.text = ""
	show_person((data["people"] as Array).size() - 1)
	return current


## Shows the person at `index` (-1 for none).
func show_person(index: int) -> void:
	current = index if index >= 0 and index < TCredits.people(data).size() else -1
	_refresh_list()
	_build_sheet()


## Renames the person shown.
func set_person_name(person_name: String) -> void:
	var person: Dictionary = _person()
	if person.is_empty() or person_name.strip_edges().is_empty() or str(person["name"]) == person_name.strip_edges():
		return
	person["name"] = person_name.strip_edges()
	_write()
	_refresh_list()


## Adds a use to the person shown; returns its index.
func add_use(text: String = "") -> int:
	var person: Dictionary = _person()
	if person.is_empty():
		return -1
	(person["uses"] as Array).append(text)
	_write()
	_refresh_list()
	_build_sheet()
	if not use_fields.is_empty():
		use_fields[-1].grab_focus.call_deferred()
	return (person["uses"] as Array).size() - 1


## Changes the use at `index` of the person shown.
func set_use(index: int, text: String) -> void:
	var uses: Array = _person().get("uses", []) as Array
	if index < 0 or index >= uses.size() or str(uses[index]) == text:
		return
	uses[index] = text
	_write()
	_refresh_list()


## Removes the use at `index` of the person shown.
func remove_use(index: int) -> void:
	var uses: Array = _person().get("uses", []) as Array
	if index < 0 or index >= uses.size():
		return
	uses.remove_at(index)
	_write()
	_refresh_list()
	_build_sheet()


## Moves the use at `index` of the person shown by `step` (-1 up, 1 down).
func move_use(index: int, step: int) -> void:
	var uses: Array = _person().get("uses", []) as Array
	var to: int = index + step
	if index < 0 or index >= uses.size() or to < 0 or to >= uses.size():
		return
	var moved: Variant = uses[index]
	uses[index] = uses[to]
	uses[to] = moved
	_write()
	_build_sheet()


## Deletes the person shown.
func delete_person() -> void:
	if current < 0:
		return
	(data["people"] as Array).remove_at(current)
	_write()
	show_person(mini(current, TCredits.people(data).size() - 1))


func ask_delete() -> TConfirmDialog:
	var d: TConfirmDialog = TConfirmDialog.ask(self, tr("APP_CREDITS_DELETE"), tr("APP_CREDITS_DELETE_ASK").format({"name": str(_person().get("name", ""))}), tr("APP_CREDITS_DELETE"), true)
	d.confirmed.connect(delete_person)
	return d


func _person() -> Dictionary:
	var all: Array[Dictionary] = TCredits.people(data)
	return all[current] if current >= 0 and current < all.size() else {}


func _write() -> void:
	TCredits.write(project_dir, data)
	changed.emit()


func _list_card() -> Control:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	var head: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	head.add_child(_mark(&"star"))
	var title: Label = TUi.label("APP_CREDITS_TAB", TTokens.CARD_TITLE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var add: Button = TUi.button("APP_CREDITS_NEW", TTokens.SECONDARY_BUTTON, &"plus")
	add.pressed.connect(func() -> void: new_person())
	head.add_child(add)
	box.add_child(head)
	search = LineEdit.new()
	search.placeholder_text = "APP_CREDITS_SEARCH"
	search.right_icon = TIcons.texture(&"search", 16)
	search.clear_button_enabled = true
	search.text_changed.connect(func(_t: String) -> void: _refresh_list())
	box.add_child(search)
	list = ItemList.new()
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	list.item_selected.connect(func(i: int) -> void: show_person(_listed[i]))
	box.add_child(list)
	var card: PanelContainer = _card(box)
	card.custom_minimum_size = Vector2(LIST_WIDTH, 0)
	return card


## The people whose name or uses hold the search text, each with how many uses.
func _refresh_list() -> void:
	list.clear()
	_listed = PackedInt32Array()
	var needle: String = search.text.strip_edges().to_lower() if search != null else ""
	var all: Array[Dictionary] = TCredits.people(data)
	for i: int in all.size():
		var uses: PackedStringArray = TCredits.uses_of(all[i])
		var person_name: String = str(all[i].get("name", ""))
		if not needle.is_empty() and not person_name.to_lower().contains(needle) and not "\n".join(uses).to_lower().contains(needle):
			continue
		list.add_item("%s  (%d)" % [person_name, uses.size()])
		_listed.append(i)
		if i == current:
			list.select(list.item_count - 1)


func _build_sheet() -> void:
	for child: Node in _sheet.get_children():
		_sheet.remove_child(child)
		child.queue_free()
	use_fields.clear()
	name_field = null
	var person: Dictionary = _person()
	if person.is_empty():
		var empty: TEmptyState = TEmptyState.new()
		empty.icon_name = &"star"
		empty.title = "APP_CREDITS_EMPTY_TITLE"
		empty.message = "APP_CREDITS_EMPTY_MESSAGE"
		empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_sheet.add_child(empty)
		return
	var head_box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	var head: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	head.add_child(_mark(&"star"))
	var head_title: Label = TUi.label("APP_CREDITS_PERSON", TTokens.CARD_TITLE)
	head_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(head_title)
	var delete: Button = TUi.button("APP_CREDITS_DELETE", TTokens.SECONDARY_BUTTON, &"trash")
	delete.pressed.connect(ask_delete)
	head.add_child(delete)
	head_box.add_child(head)
	var name_row: HBoxContainer = TUi.hbox(TTokens.SPACE_M)
	name_row.add_child(TUi.label("APP_CREDITS_NAME", TTokens.FIELD_LABEL))
	name_field = LineEdit.new()
	name_field.text = str(person.get("name", ""))
	name_field.custom_minimum_size = Vector2(320, 0)
	name_field.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	name_field.text_submitted.connect(set_person_name)
	name_field.focus_exited.connect(func() -> void:
		if is_instance_valid(name_field):
			set_person_name(name_field.text))
	name_row.add_child(name_field)
	head_box.add_child(name_row)
	_sheet.add_child(_card(head_box, TTokens.SPACE_M))
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	var uses_head: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	uses_head.add_child(_mark(&"layers"))
	var uses_title: Label = TUi.label("APP_CREDITS_USES", TTokens.CARD_TITLE)
	uses_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	uses_head.add_child(uses_title)
	var add: Button = TUi.button("APP_CREDITS_ADD_USE", TTokens.SECONDARY_BUTTON, &"plus")
	add.pressed.connect(func() -> void: add_use())
	uses_head.add_child(add)
	box.add_child(uses_head)
	box.add_child(TUi.wrapped_label("APP_CREDITS_USES_HINT", TTokens.CAPTION))
	var uses: PackedStringArray = TCredits.uses_of(person)
	if uses.is_empty():
		box.add_child(TUi.label("APP_CREDITS_NO_USES", TTokens.SECONDARY_TEXT))
	for i: int in uses.size():
		box.add_child(_use_row(i, uses[i], uses.size()))
	_sheet.add_child(_card(box, TTokens.SPACE_M))


func _use_row(index: int, text: String, count: int) -> Control:
	var row: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	var number: Label = TUi.label(str(index + 1), TTokens.SECONDARY_TEXT)
	number.custom_minimum_size = Vector2(28, 0)
	number.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	row.add_child(number)
	var field: LineEdit = LineEdit.new()
	field.text = text
	field.placeholder_text = "APP_CREDITS_USE_PLACEHOLDER"
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	field.text_submitted.connect(func(value: String) -> void: set_use(index, value.strip_edges()))
	field.focus_exited.connect(func() -> void:
		if is_instance_valid(field):
			set_use(index, field.text.strip_edges()))
	row.add_child(field)
	use_fields.append(field)
	var up: TIconButton = TIconButton.new()
	up.icon_name = &"chevron_up"
	up.tooltip_text = "APP_CREDITS_MOVE_UP"
	up.disabled = index == 0
	up.pressed.connect(func() -> void: move_use(index, -1))
	row.add_child(up)
	var down: TIconButton = TIconButton.new()
	down.icon_name = &"chevron_down"
	down.tooltip_text = "APP_CREDITS_MOVE_DOWN"
	down.disabled = index == count - 1
	down.pressed.connect(func() -> void: move_use(index, 1))
	row.add_child(down)
	var remove: TIconButton = TIconButton.new()
	remove.icon_name = &"trash"
	remove.tooltip_text = "APP_CREDITS_REMOVE_USE"
	remove.pressed.connect(func() -> void: remove_use(index))
	row.add_child(remove)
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
