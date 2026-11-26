class_name TMessageScreen
extends TGameScreen
## The message box (screen id `message`): a window that prints a text letter by letter at the
## player's text speed, waits with a bouncing arrow when it is full, and can ask a question with a
## list of choices. The interact and cancel actions, or a click or tap anywhere, move it on;
## holding them after a press prints faster. The scene is the design: this script only reaches the
## exported nodes and dresses them with a `TMessageStyle`.
## Arguments: `text`, `hold` (stay open when the text ends), `style` (a `TMessageStyle`), `speed`
## (text speed, instead of the player's option).

## The last page is printed and, without `hold`, waits for the press that closes the box.
signal printed
## A press arrived after the text was printed while the box is held open.
signal pressed
## The player picked a choice (or cancelled: the cancel value).
signal chosen(value: int)

## Window around the text.
@export var frame: TMessageFrame
## The text printer.
@export var text: TMessageText
## Arrow shown while the box waits to go on.
@export var arrow: TextureRect
## Put the arrow after the last letter, as the GBA games do. Off keeps it where the scene has it.
@export var arrow_follows_text: bool = true
## Window around the choices.
@export var choice_frame: TMessageFrame
## The choices are added here, one `choice_scene` each.
@export var choice_list: Container
## One row of the choices.
@export var choice_scene: PackedScene
## A click or tap anywhere moves the text on.
@export var tap_advances: bool = true
@export_group("Sounds")
@export var advance_player: AudioStreamPlayer
@export var cursor_player: AudioStreamPlayer
@export var select_player: AudioStreamPlayer
@export var letter_player: AudioStreamPlayer

var style: TMessageStyle = null
var hold: bool = false
var speed_override: int = -1
var presses: int = 0

var _press_pending: bool = false
var _pointer_held: bool = false
var _announced: bool = false
var _choices: Array[TMessageChoice] = []
var _cursor: int = 0
var _cancel_value: int = -1
var _choosing: bool = false
var _arrow_step: int = 0
var _arrow_delay: int = 0
var _arrow_home: Vector2 = Vector2.ZERO
var _host_state: Array[Variant] = []


func _opened() -> void:
	_show_world(true)
	if arrow != null:
		_arrow_home = arrow.position
		arrow.visible = false
	if choice_frame != null:
		choice_frame.visible = false
	var wanted: TMessageStyle = args.get("style") as TMessageStyle
	apply_style(wanted if wanted != null else TMessage.style())
	speed_override = int(args.get("speed", -1))
	if args.has("text"):
		say(str(args["text"]), bool(args.get("hold", false)))


func _closing() -> void:
	_show_world(false)


func apply_style(new_style: TMessageStyle) -> void:
	style = new_style
	if style == null:
		return
	if frame != null:
		frame.apply_style(style)
	if choice_frame != null:
		choice_frame.apply_style(style, true)
	if text != null:
		text.apply_style(style)
	if arrow != null:
		arrow.texture = style.arrow
		if style.arrow != null:
			arrow.size = style.arrow.get_size() * style.pixel_scale
	_set_stream(advance_player, style.advance_sound)
	_set_stream(cursor_player, style.cursor_sound)
	_set_stream(select_player, style.select_sound)
	_set_stream(letter_player, style.letter_sound)


## Prints `message`. With `keep_open` the box stays when the text ends, for a question under it
## or until `close()`; otherwise the next press closes it.
func say(message: String, keep_open: bool = false) -> void:
	hold = keep_open
	_announced = false
	_press_pending = false
	presses = 0
	end_choice()
	if frame != null:
		frame.visible = not message.is_empty()
		frame.fit_children()
	if text != null:
		text.set_message(TMessage.format(message))
	_refresh_arrow()


func is_printed() -> bool:
	return text == null or text.is_finished()


func is_choosing() -> bool:
	return _choosing


func text_speed() -> int:
	if speed_override >= 0:
		return speed_override
	return int(TSettings.value(TSettings.TEXT_SPEED, 1))


## Shows the choices. `chosen` fires with the index of the one picked, or with `cancel_value`
## when cancel is pressed; a negative `cancel_value` makes cancel do nothing.
func ask(options: PackedStringArray, default_index: int = 0, cancel_value: int = -1) -> void:
	end_choice()
	if choice_list == null or choice_scene == null or options.is_empty():
		return
	for i: int in options.size():
		var row: TMessageChoice = choice_scene.instantiate() as TMessageChoice
		if row == null:
			push_warning("TMessageScreen: the choice scene's root is not a TMessageChoice")
			return
		choice_list.add_child(row)
		row.setup(i, TMessage.format(options[i]), style)
		row.hovered.connect(_on_choice_hovered)
		row.picked.connect(_on_choice_picked)
		_choices.append(row)
	_cancel_value = cancel_value
	_choosing = true
	_press_pending = false
	if choice_frame != null:
		choice_frame.visible = true
	_select(clampi(default_index, 0, _choices.size() - 1), false)


func end_choice() -> void:
	_choosing = false
	for row: TMessageChoice in _choices:
		if is_instance_valid(row):
			row.get_parent().remove_child(row)
			row.queue_free()
	_choices.clear()
	if choice_frame != null:
		choice_frame.visible = false


func choice_count() -> int:
	return _choices.size()


func choice(index: int) -> TMessageChoice:
	return _choices[index] if index >= 0 and index < _choices.size() else null


func selected_choice() -> int:
	return _cursor if _choosing else -1


## A press of interact or cancel, or a tap: what a pad press does to the text.
func press() -> void:
	if _choosing:
		return
	_press_pending = true


func _action(action_name: StringName) -> bool:
	if _choosing:
		match action_name:
			&"move_up":
				_select(posmod(_cursor - 1, _choices.size()), true)
			&"move_down":
				_select(posmod(_cursor + 1, _choices.size()), true)
			&"interact":
				_confirm(_cursor)
			&"cancel":
				if _cancel_value >= 0:
					_confirm(_cancel_value)
		return true
	if action_name == &"interact" or action_name == &"cancel":
		press()
	return true


func _gui_input(event: InputEvent) -> void:
	if not tap_advances or is_closing:
		return
	var down: bool = false
	var up: bool = false
	if event is InputEventMouseButton:
		var button: InputEventMouseButton = event as InputEventMouseButton
		if button.button_index != MOUSE_BUTTON_LEFT:
			return
		down = button.pressed
		up = not button.pressed
	elif event is InputEventScreenTouch:
		down = (event as InputEventScreenTouch).pressed
		up = not down
	else:
		return
	if down:
		_pointer_held = true
		press()
	elif up:
		_pointer_held = false
	accept_event()


func _physics_process(_delta: float) -> void:
	if is_closing or text == null or _choosing:
		_press_pending = false
		return
	var was_pressed: bool = _press_pending
	_press_pending = false
	if text.is_finished():
		if not _announced:
			_announce()
		elif was_pressed:
			_play(advance_player)
			if hold:
				presses += 1
				pressed.emit()
			else:
				close()
		return
	var held: bool = _pointer_held or TGameInput.is_pressed(&"interact") or TGameInput.is_pressed(&"cancel")
	var events: int = text.advance(held, was_pressed, text_speed())
	if events & TMessageText.EVENT_LETTER:
		_play(letter_player)
	if events & TMessageText.EVENT_ADVANCED:
		_play(advance_player)
	_refresh_arrow()
	if text.is_finished():
		_announce()


func _announce() -> void:
	_announced = true
	_refresh_arrow()
	printed.emit()


func _refresh_arrow() -> void:
	if arrow == null:
		return
	var waiting: bool = text != null and text.is_prompting()
	if not waiting:
		arrow.visible = false
		_arrow_step = 0
		_arrow_delay = 0
		return
	var offsets: PackedInt32Array = style.arrow_offsets if style != null else PackedInt32Array()
	var step_frames: int = (style.arrow_step_frames if style != null else 9) - 1
	if not arrow.visible:
		arrow.visible = true
		_arrow_step = 0
		_arrow_delay = step_frames
	elif _arrow_delay > 0:
		_arrow_delay -= 1
	else:
		_arrow_step += 1
		_arrow_delay = step_frames
	var base: Vector2 = _arrow_home
	var parent: Control = arrow.get_parent() as Control
	if arrow_follows_text and text != null and parent != null:
		base = text.global_position + text.cursor_position() - parent.global_position
	var lift: int = offsets[_arrow_step % offsets.size()] if not offsets.is_empty() else 0
	arrow.position = base - Vector2(0, lift * (style.pixel_scale if style != null else 1))


func _select(index: int, with_sound: bool) -> void:
	if _choices.is_empty():
		return
	var changed: bool = index != _cursor
	_cursor = index
	for i: int in _choices.size():
		_choices[i].set_selected(i == index)
	if with_sound and changed:
		_play(cursor_player)


func _confirm(value: int) -> void:
	if not _choosing:
		return
	_play(select_player)
	end_choice()
	chosen.emit(value)


func _on_choice_hovered(index: int) -> void:
	if _choosing:
		_select(index, true)


func _on_choice_picked(index: int) -> void:
	_confirm(index)


func _show_world(on: bool) -> void:
	var host: TesseraScreenHost = TGameScreens.host()
	if host == null or host.viewport != get_viewport():
		return
	if on:
		for screen: TGameScreen in TGameScreens.stack():
			if screen != self and (screen.opaque or screen is TMessageScreen):
				return
		_host_state = [host.viewport.transparent_bg, host.letterbox_color]
		host.viewport.transparent_bg = true
		host.letterbox_color = Color(host.letterbox_color, 0.0)
		host.queue_redraw()
	elif not _host_state.is_empty():
		host.viewport.transparent_bg = bool(_host_state[0])
		host.letterbox_color = _host_state[1]
		host.queue_redraw()
		_host_state.clear()


func _set_stream(player: AudioStreamPlayer, stream: AudioStream) -> void:
	if player != null:
		player.stream = stream


func _play(player: AudioStreamPlayer) -> void:
	if player != null and player.stream != null:
		player.play()
