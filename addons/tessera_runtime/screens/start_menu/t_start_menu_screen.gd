class_name TStartMenuScreen
extends TCursorScreen
## The in-game menu (screen id `start_menu`), opened with the `menu` game action on the map. It
## lists `TStartMenu.entries()`, one `entry_scene` each, under `rows`; choosing one opens its screen
## (the menu stays under it and comes back when it closes) or runs its action. `menu` and cancel
## close it. The map stays visible: the screen is not opaque.
## Optional: `back_button` closes it by touch (the scene then needs no on-screen pad), and
## `description_label` says what the selected entry does: the translation of
## `START_MENU_DESC_<ID>` (the entry's id in capitals), or `START_MENU_PROMPT`.
## A game's own menu scene may list only some entries (`entry_ids`), add its own (`own_entries`) and
## open entries with a button instead of a row (`shortcuts`, `shortcut_buttons`); left empty, every
## registered entry with `listed` is listed. A shortcut whose entry is hidden by its `visible_when`
## does nothing, is left out of `shortcut_label` and hides its button. `entry_flags` hides an entry
## (its row, its shortcut and its button) while a game flag is off, so a game shows the Pokédex only
## once the player has it. Rows, shortcut buttons and shortcut keys sound as A does (`choose_sound`).

const DESCRIPTION_PREFIX: String = "START_MENU_DESC_"
const PROMPT_KEY: StringName = &"START_MENU_PROMPT"
## Characters of button names that pixel fonts often lack, and what is written instead.
const PLAIN_SIGNS: Dictionary[String, String] = {"−": "-"}

@export var rows: Container
@export var entry_scene: PackedScene
@export var back_button: BaseButton
@export var description_label: Label
## The entries listed, in this order: ids of `TStartMenu` entries or of `own_entries`. An id with
## neither, or hidden by its `visible_when`, is skipped. Empty: every registered entry by its order.
@export var entry_ids: Array[StringName] = []
## Entries only this scene has, listed where `entry_ids` names them.
@export var own_entries: Array[TStartMenuItem] = []
## Game actions that choose an entry while the menu is open, without a row: action to entry id.
@export var shortcuts: Dictionary[StringName, StringName] = {}
## Icons of the entries by id, shown on their rows instead of the entry's own (`TStartMenu.Entry.icon`).
@export var entry_icons: Dictionary[StringName, Texture2D] = {}
## Icons of the entries by id while their row is selected.
@export var entry_selected_icons: Dictionary[StringName, Texture2D] = {}
## Shows each shortcut as its button and the entry's name, written with `shortcut_key`.
@export var shortcut_label: Label
## The translation key of one shortcut, with `{button}` and `{entry}`.
@export var shortcut_key: String = "START_MENU_SHORTCUT"
## Buttons of the scene that open an entry by touch or click, outside the rows: entry id to button.
## Each is shown only while its entry exists and is visible. An entry with a button is not written
## in `shortcut_label`: its button shows the key instead (`shortcut_button_keys`).
@export var shortcut_buttons: Dictionary[StringName, BaseButton] = {}
## Labels (inside the buttons, usually) that show the button of the game action of `shortcuts` that
## opens the entry: entry id to label. Hidden when no action opens it.
@export var shortcut_button_keys: Dictionary[StringName, Label] = {}
## Entries shown only while a game flag is on: entry id to flag name (`TGameFlags`, such as
## `FLAG_SYS_POKEDEX_GET`). An entry not named here shows as before.
@export var entry_flags: Dictionary[StringName, StringName] = {}
## Entries that also show, with their flag of `entry_flags` off, while a player's option (a `TSettings`
## toggle) is on: entry id to option key (Kuronia's DexNav, `pokebw2/dexnav`).
@export var entry_settings: Dictionary[StringName, StringName] = {}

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
	show_shortcuts()
	show_shortcut_buttons()
	rebuild()


func _resumed(child: TGameScreen, child_result: Variant) -> void:
	if child is TSaveScreen and child_result == true:
		close()
		return
	var keep: int = selected
	show_shortcut_buttons()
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
		for entry: TStartMenu.Entry in listed_entries():
			var row: TStartMenuEntryRow = entry_scene.instantiate() as TStartMenuEntryRow
			if row == null:
				continue
			rows.add_child(row)
			row.setup(entry)
			if entry_icons.has(entry.id):
				row.show_icons(entry_icons[entry.id], entry_selected_icons.get(entry.id, null) as Texture2D)
			row.chosen.connect(_on_row_chosen)
			entry_rows.append(row)
			list.append(row)
	set_items(list, 0)


## The entries the menu lists: `entry_ids` in order (registered or `own_entries`), or every
## registered entry.
func listed_entries() -> Array[TStartMenu.Entry]:
	var list: Array[TStartMenu.Entry] = []
	if entry_ids.is_empty():
		for entry: TStartMenu.Entry in TStartMenu.entries():
			if entry.listed:
				list.append(entry)
		return list
	for id: StringName in entry_ids:
		var found: TStartMenu.Entry = find_entry(id)
		if is_shown(found):
			list.append(found)
	return list


## Whether `entry` shows in this menu: its `visible_when`, and its flag of `entry_flags` or its option of
## `entry_settings`.
func is_shown(entry: TStartMenu.Entry) -> bool:
	if entry == null or not entry.is_visible():
		return false
	var flag_name: StringName = entry_flags.get(entry.id, &"")
	if flag_name == &"" or TGameFlags.flag(flag_name):
		return true
	var option_key: StringName = entry_settings.get(entry.id, &"")
	return option_key != &"" and bool(TSettings.value(option_key, false))


## Whether the entry `id` exists and shows in this menu.
func is_entry_shown(id: StringName) -> bool:
	return is_shown(find_entry(id))


## The entry `id`: a registered one, or one of `own_entries`. Null when there is none.
func find_entry(id: StringName) -> TStartMenu.Entry:
	var registered: TStartMenu.Entry = TStartMenu.entry(id)
	if registered != null:
		return registered
	for item: TStartMenuItem in own_entries:
		if item != null and item.id == id:
			return item.to_entry()
	return null


## Writes the shortcuts in `shortcut_label`: each button and entry name, the ones without a button
## or an entry left out.
func show_shortcuts() -> void:
	if shortcut_label == null:
		return
	var parts: PackedStringArray = PackedStringArray()
	for action_name: StringName in shortcuts:
		var found: TStartMenu.Entry = find_entry(shortcuts[action_name])
		var keys: PackedInt32Array = TGameInput.buttons(action_name)
		if found == null or keys.is_empty() or not is_shown(found) or shortcut_buttons.get(found.id) != null:
			continue
		parts.append(tr(shortcut_key).format({"button": plain_label(TPad.label(keys[0]), shortcut_label), "entry": tr(found.title_key)}))
	shortcut_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	shortcut_label.text = "   ".join(parts)
	shortcut_label.visible = not parts.is_empty()


## Shows each of `shortcut_buttons` while its entry is there and visible, and connects it.
func show_shortcut_buttons() -> void:
	for id: StringName in shortcut_buttons:
		var button: BaseButton = shortcut_buttons[id]
		if button == null:
			continue
		var found: TStartMenu.Entry = find_entry(id)
		button.visible = is_shown(found)
		if not button.pressed.is_connected(_on_shortcut_button):
			button.pressed.connect(_on_shortcut_button.bind(id))
	for id: StringName in shortcut_button_keys:
		var key_label: Label = shortcut_button_keys[id]
		if key_label == null:
			continue
		var key_text: String = ""
		for action_name: StringName in shortcuts:
			var keys: PackedInt32Array = TGameInput.buttons(action_name)
			if shortcuts[action_name] == id and not keys.is_empty():
				key_text = plain_label(TPad.label(keys[0]), key_label)
				break
		key_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		key_label.text = key_text
		key_label.visible = not key_text.is_empty()


func _on_shortcut_button(id: StringName) -> void:
	if is_closing or not is_top() or _choosing:
		return
	var found: TStartMenu.Entry = find_entry(id)
	if is_shown(found):
		TAudio.play_ui(choose_sound)
		choose(found)


## `text` with the signs `label`'s font lacks written as `PLAIN_SIGNS` says (the − button as "-").
static func plain_label(text: String, label: Label) -> String:
	var font: Font = label.get_theme_font(&"font") if label != null else null
	if font == null:
		return text
	var plain: String = text
	for mark: String in PLAIN_SIGNS:
		if plain.contains(mark) and not font.has_char(mark.unicode_at(0)):
			plain = plain.replace(mark, PLAIN_SIGNS[mark])
	return plain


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
		if row.entry == entry or (row.entry != null and entry != null and row.entry.id == entry.id):
			return row
	return null


func _on_row_chosen(row: TStartMenuEntryRow) -> void:
	if is_closing or not is_top() or _choosing:
		return
	select(entry_rows.find(row), false)
	TAudio.play_ui(choose_sound)
	choose(row.entry)


func _action(action_name: StringName) -> bool:
	if _choosing:
		return true
	if action_name == &"menu":
		close()
		return true
	return super._action(action_name)


func _unhandled_input(event: InputEvent) -> void:
	if not is_closing and is_top() and not _choosing:
		for action_name: StringName in shortcuts:
			if not TGameInput.is_event_pressed(action_name, event):
				continue
			var found: TStartMenu.Entry = find_entry(shortcuts[action_name])
			if is_shown(found):
				accept_event()
				TAudio.play_ui(choose_sound)
				choose(found)
				return
	super._unhandled_input(event)
