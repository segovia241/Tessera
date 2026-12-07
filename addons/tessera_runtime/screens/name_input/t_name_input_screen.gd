class_name TNameInputScreen
extends TCursorScreen
## Asks the player for a text (screen id `name_input`): a name, a nickname, a box name, a short
## message. An on-screen keyboard of pages of characters, used with the pad, the pointer or a
## physical keyboard. What is asked comes in `args`: `prompt`, `prompt_args`, `max_length`,
## `text`, `default`, `allow_empty`, `allow_cancel`, `picture`, `picture_text`, `pages`, `page`,
## `remember`, `max_digits`, and any picture source of `TNameInput` (`character`; modules add
## `pokemon`, `species`). The result is the text written, or null when it was cancelled. The scene is the
## design: keys, tabs, boards and character slots are scenes of their own.

## Hides the on-screen pad while this screen shows: its keyboard is touched directly.
const HIDES_PAD: StringName = &"name_input"

const SCREEN_ID: StringName = &"name_input"
const CASE_ACTION: StringName = &"name_input_case"
const UNLIMITED: int = 0
const ROW_TOLERANCE: float = 10.0
const BLINK_SPEED: float = 1.2
const FLASH_SPEED: float = 6.0
const FLASH_TIME: float = 0.2
const BOUNCE_HEIGHT: float = 24.0
const BOUNCE_TIME: float = 0.07

@export_group("Text")
## Shows the prompt, or a message when the text cannot be accepted.
@export var prompt_label: Label
## Shows how many characters are written ("12/20") while the text is shown in `field`.
@export var counter_label: Label
## Where one slot per character is added while `max_length` is between 1 and `max_slots`.
@export var slots: Container
## A character position; its root is a `TNameInputSlot`.
@export var slot_scene: PackedScene
## The longest text shown as slots. A longer or unlimited text is shown in `field`.
@export var max_slots: int = 10
## The area that shows a long text; it clips what does not fit, so the end is always seen.
@export var field: Control
## The long text, a child of `field` outside containers: the script moves it left as it grows.
@export var field_label: Label
## The mark after the last character of the long text, a child of `field`.
@export var field_caret: Control
## Shown while the start of the long text is out of view.
@export var field_overflow: CanvasItem

@export_group("Picture")
## Shows `args.picture` when it is a texture.
@export var picture_rect: TextureRect
## Where `args.picture` is added when it is a scene or a node. Keep it outside containers.
@export var picture_holder: Control
## Pressing it writes `args.picture_text` (the starting text when not given). Hidden when there
## is no picture.
@export var picture_button: BaseButton

@export_group("Cancel")
## Touched, leaves without a text (null), whatever is written: the way back on a touch screen. Shown
## only when `args.allow_cancel` is on; B does the same once the text is empty.
@export var cancel_button: BaseButton

@export_group("Keyboard")
## The pages of characters, in tab order. `args.pages` picks some of them or gives others.
@export var pages: Array[TNameInputPage] = []
## Where the board of the page shown is added. A plain control, not a container.
@export var board_holder: Control
## The board scene of each page layout; the root of each is a `TNameInputBoard`. A page whose
## layout is not here uses the first one.
@export var boards: Dictionary[StringName, PackedScene] = {}
## Where one tab per page is added.
@export var tabs: Container
## A page tab; its root is a `TNameInputKey`.
@export var tab_scene: PackedScene
## A blank key writes a space.
@export var blank_keys_type_space: bool = true
## A physical keyboard writes characters of the offered pages, Backspace deletes and Enter
## accepts after typing.
@export var keyboard_typing: bool = true
## The maximum length when `args.max_length` is not given. 0 is no limit.
@export var default_max_length: int = 10
## The most digits a text may have when `args.max_digits` is not given (Black 2 / White 2 accepts
## 4). 0 is no limit.
@export var default_max_digits: int = 0
## Texts that are not accepted, compared without case with the whole text.
@export var blocked_words: PackedStringArray = PackedStringArray()
## Seconds the keys take to slide away, and again to come back, when the page changes.
@export var slide_time: float = 0.117
## Pixels the keys slide up when the page changes.
@export var slide_distance: float = 96.0

@export_group("Texts")
## The prompt when `args.prompt` is not given.
@export var default_prompt: String = "NAME_INPUT_PROMPT"
## Shown when an empty text is confirmed and it is neither allowed nor has a default.
@export var empty_message: String = "NAME_INPUT_EMPTY"
## Shown when the text has more digits than allowed; `{count}` is the most allowed.
@export var digits_message: String = "NAME_INPUT_TOO_MANY_DIGITS"

@export_group("Sounds")
## Plays the sounds below.
@export var sound_player: AudioStreamPlayer
@export var sound_cursor: AudioStream
@export var sound_type: AudioStream
@export var sound_delete: AudioStream
@export var sound_switch: AudioStream
@export var sound_accept: AudioStream
@export var sound_error: AudioStream

static var _remembered: Dictionary[StringName, StringName] = {}

var text: String = ""
var max_length: int = 10
var default_text: String = ""
var allow_empty: bool = false
var allow_cancel: bool = false
var max_digits: int = 0
var offered: Array[TNameInputPage] = []
var page_index: int = -1
var shifted: bool = false
var board: TNameInputBoard = null
var tab_keys: Array[TNameInputKey] = []
var slot_nodes: Array[TNameInputSlot] = []
var message: String = ""
var is_switching: bool = false

var _prompt: String = ""
var _prompt_args: Dictionary = {}
var _message_args: Dictionary = {}
var _picture_text: String = ""
var _remember: StringName = &""
var _boards: Dictionary[StringName, TNameInputBoard] = {}
var _column_x: float = NAN
var _keep_column: bool = false
var _typing: bool = false
var _blink: float = 0.0
var _flash_key: TNameInputKey = null
var _flash_left: float = 0.0


## Forgets the page each `args.remember` name was last left on.
static func forget_pages() -> void:
	_remembered.clear()


func is_unlimited() -> bool:
	return max_length <= UNLIMITED


func has_room() -> bool:
	return is_unlimited() or text.length() < max_length


func uses_slots() -> bool:
	return not is_unlimited() and max_length <= max_slots and slots != null and slot_scene != null


func current_page() -> TNameInputPage:
	return offered[page_index] if page_index >= 0 and page_index < offered.size() else null


## Whether a character can be written: it is on one of the offered pages, or it is a space.
func offers(character: String) -> bool:
	if character == " ":
		return true
	for page: TNameInputPage in offered:
		if page.has_character(character):
			return true
	return false


func key_of(character: String) -> TNameInputKey:
	if board == null:
		return null
	for key: TNameInputKey in board.character_keys:
		if key.character == character:
			return key
	return null


func key_of_kind(kind: TNameInputKey.Kind) -> TNameInputKey:
	for item: Control in items:
		var key: TNameInputKey = item as TNameInputKey
		if key != null and key.kind == kind:
			return key
	return null


func _opened() -> void:
	TGameBoot.ensure()
	close_on_cancel = false
	TAudio.ensure_buses()
	if sound_player != null:
		sound_player.bus = TAudio.UI
	_read_args()
	_build_tabs()
	_build_slots()
	var sourced: Dictionary = TNameInput.picture_for(args)
	if not sourced.is_empty():
		if not args.has("picture_text") and sourced.has("text"):
			_picture_text = str(sourced["text"])
		if not args.has("prompt_args") and sourced.has("name"):
			_prompt_args = {"name": str(sourced["name"])}
		_show_picture(sourced["node"])
	else:
		_show_picture(args.get("picture"))
	if picture_button != null:
		picture_button.pressed.connect(fill_from_picture)
	if cancel_button != null:
		cancel_button.visible = allow_cancel
		cancel_button.pressed.connect(cancel)
	_apply_page(_start_page())
	_refresh_prompt()
	_refresh_text()


func _closing() -> void:
	var page: TNameInputPage = current_page()
	if _remember != &"" and page != null:
		_remembered[_remember] = page.id
	if sound_player != null and sound_player.playing:
		sound_player.reparent(get_tree().root)
		sound_player.finished.connect(sound_player.queue_free)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and page_index >= 0:
		_refresh_prompt()


func _read_args() -> void:
	_prompt = str(args.get("prompt", default_prompt))
	_prompt_args = args.get("prompt_args", {}) as Dictionary
	max_length = int(args.get("max_length", default_max_length))
	text = _clip(str(args.get("text", "")))
	default_text = str(args.get("default", ""))
	allow_empty = bool(args.get("allow_empty", false))
	allow_cancel = bool(args.get("allow_cancel", false))
	max_digits = int(args.get("max_digits", default_max_digits))
	_picture_text = str(args.get("picture_text", text))
	_remember = StringName(str(args.get("remember", "")))
	offered.clear()
	var wanted: Array = args.get("pages", []) as Array
	for entry: Variant in wanted:
		var page: TNameInputPage = entry as TNameInputPage if entry is TNameInputPage else null
		if page == null:
			page = _page_named(StringName(str(entry)))
		if page != null and not offered.has(page):
			offered.append(page)
	if offered.is_empty():
		for page: TNameInputPage in pages:
			if page != null:
				offered.append(page)


func _page_named(id: StringName) -> TNameInputPage:
	for page: TNameInputPage in pages:
		if page != null and page.id == id:
			return page
	return null


func _start_page() -> int:
	var wanted: StringName = StringName(str(args.get("page", "")))
	if wanted == &"" and _remember != &"":
		wanted = _remembered.get(_remember, &"")
	for index: int in offered.size():
		if wanted != &"" and offered[index].id == wanted:
			return index
	return 0


func _build_tabs() -> void:
	tab_keys.clear()
	if tabs == null or tab_scene == null or offered.size() < 2:
		return
	for index: int in offered.size():
		var tab: TNameInputKey = tab_scene.instantiate() as TNameInputKey
		if tab == null:
			return
		tabs.add_child(tab)
		tab.kind = TNameInputKey.Kind.PAGE
		tab.show_tab(index, offered[index].tab_label)
		tab.pressed.connect(_on_key_pressed.bind(tab))
		tab_keys.append(tab)


func _build_slots() -> void:
	slot_nodes.clear()
	var slotted: bool = uses_slots()
	if slots != null:
		slots.visible = slotted
	if field != null:
		field.visible = not slotted
	if counter_label != null:
		counter_label.visible = not slotted
	if not slotted:
		return
	for index: int in max_length:
		var slot: TNameInputSlot = slot_scene.instantiate() as TNameInputSlot
		if slot == null:
			return
		slots.add_child(slot)
		slot_nodes.append(slot)


func _show_picture(picture: Variant) -> void:
	var shown: Variant = picture
	if shown is String or shown is StringName:
		shown = load(str(shown)) if ResourceLoader.exists(str(shown)) else null
	var node: Node = shown as Node if shown is Node else null
	if shown is PackedScene:
		node = (shown as PackedScene).instantiate()
	if picture_rect != null:
		picture_rect.texture = shown as Texture2D
	if node != null and picture_holder != null:
		picture_holder.add_child(node)
	if picture_button != null:
		picture_button.visible = shown is Texture2D or node != null


func _board_for(page: TNameInputPage) -> TNameInputBoard:
	var layout: StringName = page.layout
	if not boards.has(layout) and not boards.is_empty():
		layout = boards.keys()[0]
	if _boards.has(layout):
		return _boards[layout]
	var packed: PackedScene = boards.get(layout)
	var made: TNameInputBoard = packed.instantiate() as TNameInputBoard if packed != null else null
	if made == null or board_holder == null:
		push_warning("TNameInputScreen: no board for the layout '%s'" % page.layout)
		return null
	made.visible = false
	board_holder.add_child(made)
	made.key_pressed.connect(_on_key_pressed)
	_boards[layout] = made
	return made


func _apply_page(index: int) -> void:
	if index < 0 or index >= offered.size():
		return
	var page: TNameInputPage = offered[index]
	var next: TNameInputBoard = _board_for(page)
	if next == null:
		return
	if board != next:
		if board != null:
			board.visible = false
		board = next
		board.visible = true
	if not page.has_shift():
		shifted = false
	page_index = index
	board.show_page(page, shifted)
	_rebuild_items()


func _rebuild_items() -> void:
	var kept: Control = selected_item()
	var list: Array[Control] = []
	for key: TNameInputKey in board.keys():
		list.append(key)
	for tab: TNameInputKey in tab_keys:
		list.append(tab)
	set_items(list, maxi(0, list.find(kept)))
	_refresh_glow()


## Shows another page. The keys slide away and the new ones come in unless `slide_time` is 0.
func switch_page(index: int) -> bool:
	if index == page_index or index < 0 or index >= offered.size() or is_switching or is_closing:
		return false
	_play(sound_switch)
	if slide_time <= 0.0 or board == null:
		_apply_page(index)
		return true
	is_switching = true
	var node: CanvasItem = _slide_node(board, _board_for(offered[index]) == board)
	var home: Vector2 = node.get(&"position")
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(node, "position:y", home.y - slide_distance, slide_time)
	tween.tween_property(node, "modulate:a", 0.0, slide_time)
	tween.chain().tween_callback(_slide_in.bind(index, node, home))
	return true


func next_page() -> bool:
	if offered.size() < 2:
		return false
	return switch_page((page_index + 1) % offered.size())


func _slide_node(of: TNameInputBoard, same_board: bool) -> CanvasItem:
	return of.sliding if same_board and of.sliding != null else of


func _slide_in(index: int, old_node: CanvasItem, old_home: Vector2) -> void:
	var same_board: bool = _board_for(offered[index]) == board
	old_node.set(&"position", old_home)
	old_node.modulate.a = 1.0
	_apply_page(index)
	var node: CanvasItem = _slide_node(board, same_board)
	var home: Vector2 = node.get(&"position")
	node.set(&"position", home - Vector2(0.0, slide_distance))
	node.modulate.a = 0.0
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(node, "position:y", home.y, slide_time)
	tween.tween_property(node, "modulate:a", 1.0, slide_time)
	tween.chain().tween_callback(_slide_finished)


func _slide_finished() -> void:
	is_switching = false


## Writes a character at the end. False when there is no room or the character is not allowed.
func type_character(character: String) -> bool:
	if is_closing or is_switching:
		return false
	_clear_message()
	if not has_room():
		_play(sound_error)
		_jump_when_full()
		return false
	text += character
	_play(sound_type)
	_refresh_text()
	_jump_when_full()
	return true


## Deletes the last character. False when there is nothing to delete.
func delete_last() -> bool:
	if is_closing or is_switching:
		return false
	_clear_message()
	if text.is_empty():
		_play(sound_error)
		return false
	text = text.left(text.length() - 1)
	_play(sound_delete)
	_refresh_text()
	return true


## Accepts the text and closes with it. False when it is empty and that is not allowed.
func confirm() -> bool:
	if is_closing or is_switching:
		return false
	var value: String = text
	if text.strip_edges().is_empty():
		if not default_text.is_empty():
			value = default_text
		elif allow_empty:
			value = ""
		else:
			_play(sound_error)
			_show_message(empty_message)
			return false
	if max_digits > 0 and digit_count(value) > max_digits:
		_play(sound_error)
		_show_message(digits_message, {"count": max_digits})
		return false
	if is_blocked(value):
		_play(sound_error)
		return false
	_play(sound_accept)
	close(value)
	return true


func digit_count(value: String) -> int:
	var count: int = 0
	for character: String in value:
		if character >= "0" and character <= "9":
			count += 1
	return count


func is_blocked(value: String) -> bool:
	var wanted: String = value.strip_edges().to_upper()
	for word: String in blocked_words:
		if not word.is_empty() and word.to_upper() == wanted:
			return true
	return false


## Changes the last character from capital to small letter or back, when the other one can be
## written. False when there is nothing to change.
func toggle_last_case() -> bool:
	if is_closing or is_switching:
		return false
	_clear_message()
	var last: String = text.right(1)
	var other: String = last.to_lower() if last != last.to_lower() else last.to_upper()
	if last.is_empty() or other == last or not offers(other):
		_play(sound_error)
		return false
	text = text.left(text.length() - 1) + other
	_play(sound_type)
	_refresh_text()
	return true


## Turns the shift of the page shown on or off.
func toggle_shift() -> void:
	var page: TNameInputPage = current_page()
	if page == null or not page.has_shift():
		return
	shifted = not shifted
	_play(sound_type)
	board.show_page(page, shifted)
	_rebuild_items()


## Writes the text the picture offers (`args.picture_text`).
func fill_from_picture() -> void:
	if is_closing or is_switching:
		return
	_clear_message()
	text = _clip(_picture_text)
	_play(sound_type)
	_refresh_text()
	if picture_holder != null:
		var home: float = picture_holder.position.y
		var tween: Tween = create_tween()
		tween.tween_property(picture_holder, "position:y", home - BOUNCE_HEIGHT, BOUNCE_TIME)
		tween.tween_property(picture_holder, "position:y", home, BOUNCE_TIME)


func _clip(value: String) -> String:
	return value if is_unlimited() else value.left(max_length)


func _jump_when_full() -> void:
	if has_room():
		return
	var key: TNameInputKey = key_of_kind(TNameInputKey.Kind.CONFIRM)
	if key != null:
		select_item(key)


func _on_key_pressed(key: TNameInputKey) -> void:
	if is_closing or is_switching:
		return
	_flash(key)
	match key.kind:
		TNameInputKey.Kind.CHARACTER:
			if key.character == " " and not blank_keys_type_space:
				_play(sound_error)
			else:
				type_character(key.character)
		TNameInputKey.Kind.SPACE:
			type_character(" ")
		TNameInputKey.Kind.DELETE:
			delete_last()
		TNameInputKey.Kind.CONFIRM:
			confirm()
		TNameInputKey.Kind.SHIFT:
			_clear_message()
			toggle_shift()
		TNameInputKey.Kind.PAGE:
			_clear_message()
			switch_page(key.page_index)


## Leaves without a text when `allow_cancel` is on (`cancel_button`).
func cancel() -> void:
	if allow_cancel and not is_closing:
		_play(sound_delete)
		close(null)


func _action(action_name: StringName) -> bool:
	if is_switching:
		return true
	match action_name:
		&"cancel":
			if text.is_empty() and allow_cancel:
				close(null)
				return true
			_flash(key_of_kind(TNameInputKey.Kind.DELETE))
			delete_last()
			return true
		&"menu":
			_clear_message()
			var target: int = (page_index + 1) % maxi(1, offered.size())
			if next_page() and target < tab_keys.size():
				select_item(tab_keys[target])
			return true
		&"pause":
			_clear_message()
			var key: TNameInputKey = key_of_kind(TNameInputKey.Kind.CONFIRM)
			if key != null:
				select_item(key)
				_play(sound_cursor)
			return true
	if REPEATING.has(action_name):
		_typing = false
		_clear_message()
	return super._action(action_name)


func _dispatch(action_name: StringName) -> bool:
	match action_name:
		&"move_up":
			_move(Vector2i.UP)
		&"move_down":
			_move(Vector2i.DOWN)
		&"move_left":
			_move(Vector2i.LEFT)
		&"move_right":
			_move(Vector2i.RIGHT)
		&"interact":
			var item: Control = selected_item()
			if item != null:
				_item_activate(item)
		_:
			return false
	return true


func _selection_changed() -> void:
	if not _keep_column:
		_column_x = NAN
	_blink = 0.0


func _item_selected(item: Control, on: bool) -> void:
	var key: TNameInputKey = item as TNameInputKey
	if key != null and not on:
		key.set_glow(_base_glow(key))


func _unhandled_input(event: InputEvent) -> void:
	super._unhandled_input(event)
	if is_closing or not is_top():
		return
	if TGameInput.is_event_pressed(CASE_ACTION, event):
		accept_event()
		toggle_last_case()


func _input(event: InputEvent) -> void:
	super._input(event)
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or not keyboard_typing or is_closing or not is_top():
		return
	if key.ctrl_pressed or key.alt_pressed or key.meta_pressed:
		return
	var used: bool = false
	if key.keycode == KEY_BACKSPACE:
		if not is_switching:
			_flash(key_of_kind(TNameInputKey.Kind.DELETE))
			delete_last()
		used = true
	elif key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
		if _typing and not key.echo:
			confirm()
			used = true
	elif key.unicode >= 32 and key.unicode != 127:
		var character: String = String.chr(key.unicode)
		if offers(character):
			_typing = true
			if not is_switching:
				_flash(key_of(character))
				type_character(character)
			used = true
	if used and is_inside_tree():
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	super._process(delta)
	_blink = fmod(_blink + delta * BLINK_SPEED, 1.0)
	var selected_key: TNameInputKey = selected_item() as TNameInputKey
	if _flash_key != null:
		_flash_left -= delta
		if _flash_left <= 0.0 or not is_instance_valid(_flash_key):
			var done: TNameInputKey = _flash_key
			_flash_key = null
			if is_instance_valid(done):
				done.set_glow(_base_glow(done))
		else:
			_flash_key.set_glow(_pulse((FLASH_TIME - _flash_left) * FLASH_SPEED))
	if selected_key != null and selected_key != _flash_key:
		selected_key.set_glow(_pulse(_blink))


func _pulse(phase: float) -> float:
	return (cos(phase * TAU) + 1.0) / 2.0


func _base_glow(key: TNameInputKey) -> float:
	if key.kind == TNameInputKey.Kind.PAGE:
		return 1.0 if key.page_index == page_index else 0.0
	if key.kind == TNameInputKey.Kind.SHIFT:
		return 1.0 if shifted else 0.0
	return 0.0


func _refresh_glow() -> void:
	for item: Control in items:
		var key: TNameInputKey = item as TNameInputKey
		if key != null and key != _flash_key:
			key.set_glow(_base_glow(key))


func _flash(key: TNameInputKey) -> void:
	if key == null:
		return
	if _flash_key != null and _flash_key != key and is_instance_valid(_flash_key):
		_flash_key.set_glow(_base_glow(_flash_key))
	_flash_key = key
	_flash_left = FLASH_TIME


func _move(direction: Vector2i) -> void:
	var item: Control = selected_item()
	if item == null:
		return
	var lines: Array[Array] = _lines()
	var line_index: int = -1
	for index: int in lines.size():
		if lines[index].has(item):
			line_index = index
	if line_index < 0:
		return
	var line: Array = lines[line_index]
	var target: Control = null
	if direction.x != 0:
		target = line[posmod(line.find(item) + direction.x, line.size())]
	else:
		if is_nan(_column_x):
			_column_x = item.get_global_rect().get_center().x
		target = _nearest(lines[posmod(line_index + direction.y, lines.size())], _column_x)
		_keep_column = true
	if target != null and target != item:
		select_item(target)
		_play(sound_cursor)
	_keep_column = false


## The selectable items in rows, top to bottom, each from left to right, by where they are.
func _lines() -> Array[Array]:
	var shown: Array[Control] = []
	for item: Control in items:
		if is_instance_valid(item) and item.is_visible_in_tree():
			shown.append(item)
	shown.sort_custom(_above)
	var lines: Array[Array] = []
	var line_y: float = 0.0
	for item: Control in shown:
		var y: float = item.get_global_rect().get_center().y
		if lines.is_empty() or y - line_y > ROW_TOLERANCE:
			lines.append([])
			line_y = y
		lines[lines.size() - 1].append(item)
	for line: Array in lines:
		line.sort_custom(_before)
	return lines


func _above(a: Control, b: Control) -> bool:
	return a.get_global_rect().get_center().y < b.get_global_rect().get_center().y


func _before(a: Control, b: Control) -> bool:
	return a.get_global_rect().position.x < b.get_global_rect().position.x


func _nearest(line: Array, x: float) -> Control:
	var best: Control = null
	var best_distance: float = INF
	for entry: Variant in line:
		var item: Control = entry as Control
		var rect: Rect2 = item.get_global_rect()
		if x >= rect.position.x and x < rect.end.x:
			return item
		var distance: float = absf(rect.get_center().x - x)
		if distance < best_distance:
			best_distance = distance
			best = item
	return best


func _show_message(key: String, message_args: Dictionary = {}) -> void:
	message = key
	_message_args = message_args
	_refresh_prompt()


func _clear_message() -> void:
	if message.is_empty():
		return
	message = ""
	_refresh_prompt()


func _refresh_prompt() -> void:
	if prompt_label == null:
		return
	prompt_label.text = tr(message).format(_message_args) if not message.is_empty() else tr(_prompt).format(_prompt_args)


func _refresh_text() -> void:
	for index: int in slot_nodes.size():
		slot_nodes[index].show_slot(text[index] if index < text.length() else "", index == text.length())
	if counter_label != null:
		counter_label.text = str(text.length()) if is_unlimited() else "%d/%d" % [text.length(), max_length]
	if field == null or field_label == null or uses_slots():
		return
	field_label.text = text
	var width: float = field_label.get_minimum_size().x if not text.is_empty() else 0.0
	field_label.size = Vector2(width, field_label.size.y)
	var caret_width: float = field_caret.size.x if field_caret != null else 0.0
	var scroll_to: float = maxf(0.0, width + caret_width - field.size.x)
	field_label.position.x = -scroll_to
	if field_caret != null:
		field_caret.position.x = width - scroll_to
		field_caret.visible = has_room()
	if field_overflow != null:
		field_overflow.visible = scroll_to > 0.0


func _play(stream: AudioStream) -> void:
	if stream == null or sound_player == null or not sound_player.is_inside_tree():
		return
	sound_player.stream = stream
	sound_player.play()


func _enter_tree() -> void:
	TTouchControls.hide_for(get_tree(), HIDES_PAD)


func _exit_tree() -> void:
	TTouchControls.show_for(get_tree(), HIDES_PAD)
