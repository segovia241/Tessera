class_name TCursorScreen
extends TGameScreen
## A screen that is a list of selectable items (rows, buttons) with one cursor: the pad moves the
## selection, the mouse or a tap selects what it points at, and the `cursor` node is placed over
## the selected item. Nothing takes keyboard focus, so every device behaves the same. Subclasses
## fill `items` with `set_items` and override `_item_adjust`, `_item_activate` and
## `_selection_changed`.

const REPEAT_DELAY: float = 0.4
const REPEAT_INTERVAL: float = 0.08
const REPEATING: Array[StringName] = [&"move_up", &"move_down", &"move_left", &"move_right"]

## The frame drawn over the selected item. Keep it outside containers: the script moves and
## resizes it.
@export var cursor: Control
## The scroll area that holds the list, scrolled to keep the selected item in view.
@export var scroll: ScrollContainer
## Moving up from the first item goes to the last one, and the other way round.
@warning_ignore("shadowed_global_identifier")
@export var wrap: bool = true
## Played when the pad or the mouse moves the selection, and when an item is chosen with A.
@export var move_sound: AudioStream
@export var choose_sound: AudioStream
## Pixels the cursor grows around the selected item.
@export var cursor_margin: int = 2

var items: Array[Control] = []
var selected: int = -1

var _held: StringName = &""
var _held_time: float = 0.0


## The selection moved to another item.
func _selection_changed() -> void:
	pass


## An item became the selected one (`on`) or stopped being it.
func _item_selected(_item: Control, _on: bool) -> void:
	pass


## Whether `cursor` is placed over this item when it is selected. False for an item that shows
## the selection itself.
func _shows_cursor(_item: Control) -> bool:
	return true


## Left (-1) or right (1) on an item. Return true when the item used it.
func _item_adjust(_item: Control, _direction: int) -> bool:
	return false


## Interact (A) on an item. By default a button is pressed.
func _item_activate(item: Control) -> void:
	var button: BaseButton = item as BaseButton
	if button != null and not button.disabled:
		button.pressed.emit()


func set_items(list: Array[Control], select_index: int = 0) -> void:
	items = list
	for item: Control in list:
		var button: BaseButton = item as BaseButton
		if button != null and not button.pressed.is_connected(_on_item_touched):
			button.pressed.connect(_on_item_touched)
	selected = -1
	select(select_index)


func selected_item() -> Control:
	return items[selected] if selected >= 0 and selected < items.size() else null


func select(index: int, reveal: bool = true) -> void:
	if items.is_empty():
		selected = -1
		_place_cursor()
		return
	var target: int = clampi(index, 0, items.size() - 1)
	var changed: bool = target != selected
	var before: Control = selected_item()
	selected = target
	if changed:
		if before != null and is_instance_valid(before):
			_item_selected(before, false)
		_item_selected(items[selected], true)
	if reveal:
		_reveal.call_deferred()
	_place_cursor()
	if changed:
		_selection_changed()


func select_item(item: Control, reveal: bool = true) -> void:
	var index: int = items.find(item)
	if index >= 0:
		select(index, reveal)


func move_selection(delta: int, wrapping: bool = true) -> void:
	if items.is_empty():
		return
	var target: int = selected + delta
	if wrapping and wrap:
		target = posmod(target, items.size())
	var before: int = selected
	select(target)
	if selected != before:
		TAudio.play_ui(move_sound)


func _action(action_name: StringName) -> bool:
	if not _dispatch(action_name):
		return false
	if REPEATING.has(action_name):
		_held = action_name
		_held_time = -REPEAT_DELAY
	return true


func _dispatch(action_name: StringName) -> bool:
	match action_name:
		&"move_up":
			move_selection(-1)
		&"move_down":
			move_selection(1)
		&"move_left":
			_adjust(-1)
		&"move_right":
			_adjust(1)
		&"interact":
			var item: Control = selected_item()
			if item != null:
				TAudio.play_ui(choose_sound)
				_pressing_selected = true
				_item_activate(item)
				_pressing_selected = false
		_:
			return false
	return true


## An item chosen by touching it (or clicking it) sounds as one chosen with A.
func _on_item_touched() -> void:
	if not _pressing_selected:
		TAudio.play_ui(choose_sound)


func _adjust(direction: int) -> void:
	var item: Control = selected_item()
	if item != null and not _item_adjust(item, direction):
		move_selection(direction, false)


func _process(delta: float) -> void:
	_place_cursor()
	if _held == &"":
		return
	if is_closing or not is_top() or not TGameInput.is_pressed(_held):
		_held = &""
		return
	_held_time += delta
	while _held_time >= 0.0:
		_held_time -= REPEAT_INTERVAL
		_dispatch(_held)


## Pixels a finger moves on the list before it scrolls it instead of pressing an item.
const DRAG_DEADZONE: float = 6.0
const _CANCEL_AT: Vector2 = Vector2(-100000.0, -100000.0)

var _pressing_selected: bool = false
var _drag_index: int = -1
var _drag_moved: float = 0.0
var _dragging: bool = false


func _input(event: InputEvent) -> void:
	if is_closing or not is_top():
		return
	if _drag_scroll(event):
		return
	var mouse: InputEventMouse = event as InputEventMouse
	if mouse == null:
		return
	if mouse is InputEventMouseButton and not (mouse as InputEventMouseButton).pressed:
		return
	var index: int = item_at(mouse.position)
	if index >= 0 and index != selected:
		select(index, false)
		TAudio.play_ui(move_sound)


## A finger (or the mouse) dragged on `scroll` moves the list under it, as touch lists do; once it
## moves past `DRAG_DEADZONE` the press on the item under it is cancelled (the pointer leaves it,
## then lifts, as a button only fires when the pointer is still on it), so lifting it chooses nothing. Touches reach a screen as the mouse events Godot makes from them. The drag lasts from the
## press to the real release (the cancelling release clears Godot's button mask, so the mask is not
## used). True when the event belongs to such a drag.
func _drag_scroll(event: InputEvent) -> bool:
	if scroll == null:
		return false
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.position == _CANCEL_AT:
			return false
		if button.pressed:
			_drag_index = 0 if scroll.get_global_rect().has_point(button.position) else -1
			_drag_moved = 0.0
			_dragging = false
			return false
		var was_dragging: bool = _dragging
		_drag_index = -1
		_dragging = false
		if was_dragging:
			get_viewport().set_input_as_handled()
			return true
		return false
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and motion.position == _CANCEL_AT:
		return false
	if motion != null and _drag_index >= 0:
		_drag_moved += absf(motion.relative.y)
		if not _dragging and _drag_moved > DRAG_DEADZONE:
			_dragging = true
			var away: InputEventMouseMotion = InputEventMouseMotion.new()
			away.position = _CANCEL_AT
			away.global_position = _CANCEL_AT
			away.button_mask = MOUSE_BUTTON_MASK_LEFT
			get_viewport().push_input.call_deferred(away)
			var lift: InputEventMouseButton = InputEventMouseButton.new()
			lift.button_index = MOUSE_BUTTON_LEFT
			lift.pressed = false
			lift.position = _CANCEL_AT
			lift.global_position = _CANCEL_AT
			get_viewport().push_input.call_deferred(lift)
		if _dragging:
			scroll.scroll_vertical -= roundi(motion.relative.y)
			_place_cursor()
			get_viewport().set_input_as_handled()
			return true
	return false


## The item under a point of the screen, -1 when there is none.
func item_at(point: Vector2) -> int:
	for i: int in items.size():
		var item: Control = items[i]
		if not is_instance_valid(item) or not item.is_visible_in_tree():
			continue
		if scroll != null and scroll.is_ancestor_of(item) and not scroll.get_global_rect().has_point(point):
			continue
		if item.get_global_rect().has_point(point):
			return i
	return -1


func _reveal() -> void:
	var item: Control = selected_item()
	if item != null and is_instance_valid(item) and scroll != null and scroll.is_ancestor_of(item):
		scroll.ensure_control_visible(item)


func _place_cursor() -> void:
	if cursor == null:
		return
	var item: Control = selected_item()
	if item == null or not is_instance_valid(item) or not item.is_visible_in_tree() or not _shows_cursor(item):
		cursor.visible = false
		return
	var rect: Rect2 = item.get_global_rect().grow(cursor_margin)
	if scroll != null and scroll.is_ancestor_of(item):
		rect = rect.intersection(scroll.get_global_rect().grow(cursor_margin))
	cursor.visible = rect.has_area()
	cursor.global_position = rect.position
	cursor.size = rect.size
