class_name TStartMenuScreen
extends TCursorScreen
## The in-game menu (screen id `start_menu`), opened with the `menu` game action on the map. It
## lists `TStartMenu.entries()`, one `entry_scene` each, under `rows`; choosing one opens its screen
## (the menu stays under it and comes back when it closes) or runs its action. `menu` and cancel
## close it. The map stays visible: the screen is not opaque.
## Optional: `back_button` closes it by touch (the scene then needs no on-screen pad), and
## `description_label` says what the selected entry does: the translation of
## `START_MENU_DESC_<ID>` (the entry's id in capitals), or `START_MENU_PROMPT`.

const DESCRIPTION_PREFIX: String = "START_MENU_DESC_"
const PROMPT_KEY: StringName = &"START_MENU_PROMPT"

@export var rows: Container
@export var entry_scene: PackedScene
@export var back_button: BaseButton
@export var description_label: Label

var entry_rows: Array[TStartMenuEntryRow] = []

var _choosing: bool = false


func _init() -> void:
	opaque = false


func _opened() -> void:
	TGameBoot.ensure()
	if back_button != null and not back_button.pressed.is_connected(close):
		back_button.pressed.connect(close)
	if description_label != null:
		description_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	rebuild()


func _resumed(child: TGameScreen, child_result: Variant) -> void:
	if child is TSaveScreen and child_result == true:
		close()
		return
	var keep: int = selected
	rebuild()
	if not items.is_empty():
		select(clampi(keep, 0, items.size() - 1))


func rebuild() -> void:
	entry_rows.clear()
	var list: Array[Control] = []
	if rows != null and entry_scene != null:
		for child: Node in rows.get_children():
			rows.remove_child(child)
			child.queue_free()
		for entry: TStartMenu.Entry in TStartMenu.entries():
			var row: TStartMenuEntryRow = entry_scene.instantiate() as TStartMenuEntryRow
			if row == null:
				continue
			rows.add_child(row)
			row.setup(entry)
			row.chosen.connect(_on_row_chosen)
			entry_rows.append(row)
			list.append(row)
	set_items(list, 0)


func choose(entry: TStartMenu.Entry) -> void:
	if _choosing:
		return
	var row: TStartMenuEntryRow = _row_of(entry)
	if row != null and row.blink_frame != null:
		_choosing = true
		await row.blink()
		_choosing = false
		if is_closing or not is_top():
			return
	if entry.action.is_valid():
		entry.action.call()
		return
	if entry.screen_id != &"" and TGameScreens.has(entry.screen_id):
		open(entry.screen_id)


func _item_activate(item: Control) -> void:
	var row: TStartMenuEntryRow = item as TStartMenuEntryRow
	if row != null and row.entry != null:
		choose(row.entry)


func _item_selected(item: Control, on: bool) -> void:
	var row: TStartMenuEntryRow = item as TStartMenuEntryRow
	if row != null:
		row.set_selected(on)
		if on:
			describe(row.entry)


## Says what `entry` does in `description_label`.
func describe(entry: TStartMenu.Entry) -> void:
	if description_label == null:
		return
	var key: String = DESCRIPTION_PREFIX + String(entry.id).to_upper() if entry != null else ""
	var text: String = tr(key) if not key.is_empty() else ""
	description_label.text = text if not text.is_empty() and text != key else tr(PROMPT_KEY)


func _shows_cursor(item: Control) -> bool:
	var row: TStartMenuEntryRow = item as TStartMenuEntryRow
	return row == null or row.selected_frame == null


func _row_of(entry: TStartMenu.Entry) -> TStartMenuEntryRow:
	for row: TStartMenuEntryRow in entry_rows:
		if row.entry == entry:
			return row
	return null


func _on_row_chosen(row: TStartMenuEntryRow) -> void:
	select(entry_rows.find(row), false)
	choose(row.entry)


func _action(action_name: StringName) -> bool:
	if _choosing:
		return true
	if action_name == &"menu":
		close()
		return true
	return super._action(action_name)
