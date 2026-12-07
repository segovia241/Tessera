class_name TesseraControlsMenu
extends CanvasLayer
## In-game settings menu: two keys and two gamepad inputs for each button of the virtual
## controller, the gamepad layout, the language and the on-screen controls (when they show and how
## big they are). The pause action (+ on the controller) or the small corner button opens it;
## Escape or Close hides it. While it is open the local player stands still. Changes are saved at
## once.
@warning_ignore_start("integer_division")

enum Tab { KEYBOARD, GAMEPAD, OPTIONS }
enum TouchMode { AUTO, ALWAYS, NEVER }

signal opened
signal closed
signal bindings_changed

const TOUCH_CONFIG_PATH: String = "user://tessera_touch.cfg"
const TOUCH_SECTION: String = "touch"
const TOUCH_MODE_NAMES: PackedStringArray = ["CONTROLS_TOUCH_AUTO", "CONTROLS_TOUCH_ALWAYS", "CONTROLS_TOUCH_NEVER"]
const TOUCH_SIZE_NAMES: PackedStringArray = ["CONTROLS_TOUCH_SIZE_S", "CONTROLS_TOUCH_SIZE_M", "CONTROLS_TOUCH_SIZE_L"]
const TAB_NAMES: PackedStringArray = ["CONTROLS_TAB_KEYBOARD", "CONTROLS_TAB_GAMEPAD", "CONTROLS_TAB_OPTIONS"]
const CAPTURE_SECONDS: float = 5.0
const AXIS_THRESHOLD: float = 0.6
const EMPTY_SLOT: String = "-"

## Game action that opens and closes the menu (see TGameInput).
@export var toggle_action: StringName = &"pause"
## Show the small button that opens the menu (needed on touch screens).
@export var show_open_button: bool = true
## Smallest text size in pixels of the game's viewport.
@export_range(4, 64) var min_font_size: int = 8
## On-screen controller to configure. Empty uses the first TesseraTouchPad of the scene.
@export var touch_pad: TesseraTouchPad

var bindings: TInputBindings
var metrics: TRuntimeTheme
var touch_config_path: String = TOUCH_CONFIG_PATH
var touch_mode: TouchMode = TouchMode.AUTO
var touch_size: int = 1
var current_tab: Tab = Tab.KEYBOARD
var selected_id: int = TPad.A

var root_control: Control
var open_button: Button
var overlay: Control
var close_button: Button
var tab_buttons: Array[Button] = []
var status_label: Label
var diagram: TControllerDiagram
var list_scroll: ScrollContainer
var slot_buttons: Array[Button] = []
var name_labels: Array[Label] = []
var action_labels: Array[Label] = []
var layout_button: Button
var reset_button: Button
var reset_all_button: Button
var options_box: ScrollContainer
var language_box: HFlowContainer
var language_buttons: Array[Button] = []
var language_codes: PackedStringArray = PackedStringArray()
var touch_mode_buttons: Array[Button] = []
var touch_size_buttons: Array[Button] = []
var prompt: Control
var prompt_label: Label
var prompt_confirm: Button
var prompt_cancel: Button

var _margin: MarginContainer
var _body: BoxContainer
var _footer: HBoxContainer
var _prompt_panel: PanelContainer
var _list: VBoxContainer
var _rows: Array[HBoxContainer] = []
var _name_columns: Array[VBoxContainer] = []
var _sized: Array[Control] = []
var _locked_controller: TPlayerController
var _previous_focus: Control
var _capture_id: int = -1
var _capture_slot: int = 0
var _capture_kind: int = 0
var _capture_serial: int = 0
var _pending: InputEvent
var _pending_conflicts: PackedInt32Array = PackedInt32Array()
var _keyed: Array[Control] = []
var _keys: PackedStringArray = PackedStringArray()
var _language_group: ButtonGroup = ButtonGroup.new()


func _init() -> void:
	layer = 21
	root_control = Control.new()
	root_control.name = "Root"
	root_control.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_control.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_child(root_control, false, Node.INTERNAL_MODE_FRONT)
	open_button = _keyed_button("CONTROLS_OPEN", &"")
	open_button.focus_mode = Control.FOCUS_NONE
	open_button.set_anchors_preset(Control.PRESET_TOP_LEFT)
	open_button.pressed.connect(open)
	root_control.add_child(open_button)
	overlay = Control.new()
	overlay.name = "Overlay"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.visible = false
	root_control.add_child(overlay)
	var scrim: ColorRect = ColorRect.new()
	scrim.color = TRuntimeTheme.SCRIM
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(scrim)
	_margin = MarginContainer.new()
	_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(_margin)
	var panel: PanelContainer = PanelContainer.new()
	_margin.add_child(panel)
	var column: VBoxContainer = VBoxContainer.new()
	panel.add_child(column)
	var header: HBoxContainer = HBoxContainer.new()
	column.add_child(header)
	var title: Label = _keyed_label("CONTROLS_TITLE", TRuntimeTheme.TITLE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	header.add_child(title)
	close_button = _keyed_button("CONTROLS_CLOSE", &"")
	close_button.pressed.connect(close)
	header.add_child(close_button)
	var tabs: HBoxContainer = HBoxContainer.new()
	column.add_child(tabs)
	var group: ButtonGroup = ButtonGroup.new()
	for i: int in TAB_NAMES.size():
		var b: Button = _keyed_button(TAB_NAMES[i], &"")
		b.toggle_mode = true
		b.button_group = group
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(select_tab.bind(i))
		tabs.add_child(b)
		tab_buttons.append(b)
	status_label = _label("", TRuntimeTheme.HINT)
	status_label.visible = false
	column.add_child(status_label)
	_body = BoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_body)
	diagram = TControllerDiagram.new()
	diagram.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	diagram.size_flags_vertical = Control.SIZE_EXPAND_FILL
	diagram.size_flags_stretch_ratio = 0.8
	diagram.button_tapped.connect(_on_diagram_tapped)
	_body.add_child(diagram)
	list_scroll = ScrollContainer.new()
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_scroll.follow_focus = true
	list_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_scroll.size_flags_stretch_ratio = 1.2
	_body.add_child(list_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_scroll.add_child(_list)
	for id: int in TPad.COUNT:
		_build_row(id)
	_build_options(column)
	_footer = HBoxContainer.new()
	column.add_child(_footer)
	layout_button = _button(tr("CONTROLS_LAYOUT_NINTENDO"), &"")
	layout_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ellipsis(layout_button)
	layout_button.pressed.connect(toggle_joypad_layout)
	_footer.add_child(layout_button)
	reset_button = _button(tr("CONTROLS_RESET_BUTTON").format({"button": TPad.label(TPad.A)}), &"")
	reset_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ellipsis(reset_button)
	reset_button.pressed.connect(func() -> void: reset_button_bindings(selected_id))
	_footer.add_child(reset_button)
	reset_all_button = _keyed_button("CONTROLS_RESET_ALL", TRuntimeTheme.DANGER)
	_ellipsis(reset_all_button)
	reset_all_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset_all_button.pressed.connect(reset_all)
	_footer.add_child(reset_all_button)
	_build_prompt()


func _build_row(id: int) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	_list.add_child(row)
	_rows.append(row)
	var names: VBoxContainer = VBoxContainer.new()
	names.add_theme_constant_override(&"separation", 0)
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(names)
	_name_columns.append(names)
	var n: Label = Label.new()
	n.text = TPad.label(id)
	n.clip_text = true
	n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	names.add_child(n)
	name_labels.append(n)
	var a: Label = Label.new()
	a.theme_type_variation = TRuntimeTheme.HINT
	a.clip_text = true
	a.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	names.add_child(a)
	action_labels.append(a)
	for slot: int in 2:
		var b: Button = _button(EMPTY_SLOT, &"")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.pressed.connect(start_capture.bind(id, slot))
		b.focus_entered.connect(_select.bind(id))
		row.add_child(b)
		slot_buttons.append(b)


func _build_options(column: VBoxContainer) -> void:
	options_box = ScrollContainer.new()
	options_box.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	options_box.follow_focus = true
	options_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	options_box.visible = false
	column.add_child(options_box)
	var box: VBoxContainer = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options_box.add_child(box)
	box.add_child(_keyed_label("CONTROLS_LANGUAGE", TRuntimeTheme.SECTION))
	language_box = HFlowContainer.new()
	box.add_child(language_box)
	_build_languages()
	box.add_child(_keyed_label("CONTROLS_TOUCH_SHOW", TRuntimeTheme.SECTION))
	var mode_row: HBoxContainer = HBoxContainer.new()
	box.add_child(mode_row)
	var mode_group: ButtonGroup = ButtonGroup.new()
	for i: int in TOUCH_MODE_NAMES.size():
		var b: Button = _keyed_button(TOUCH_MODE_NAMES[i], &"")
		b.toggle_mode = true
		b.button_group = mode_group
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_ellipsis(b)
		b.pressed.connect(set_touch_mode.bind(i))
		mode_row.add_child(b)
		touch_mode_buttons.append(b)
	box.add_child(_keyed_label("CONTROLS_TOUCH_AUTO_HINT", TRuntimeTheme.HINT))
	box.add_child(_keyed_label("CONTROLS_TOUCH_SIZE", TRuntimeTheme.SECTION))
	var size_row: HBoxContainer = HBoxContainer.new()
	box.add_child(size_row)
	var size_group: ButtonGroup = ButtonGroup.new()
	for i: int in TOUCH_SIZE_NAMES.size():
		var b: Button = _keyed_button(TOUCH_SIZE_NAMES[i], &"")
		b.toggle_mode = true
		b.button_group = size_group
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_ellipsis(b)
		b.pressed.connect(set_touch_size.bind(i))
		size_row.add_child(b)
		touch_size_buttons.append(b)
	box.add_child(_keyed_label("CONTROLS_TOUCH_GAME_HINT", TRuntimeTheme.HINT))


func _build_languages() -> void:
	language_codes = PackedStringArray([TLocale.SYSTEM])
	language_codes.append_array(TLocale.available())
	for i: int in language_codes.size():
		var b: Button = _button(TLocale.language_name(language_codes[i]), &"")
		b.toggle_mode = true
		b.button_group = _language_group
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_ellipsis(b)
		b.pressed.connect(set_language.bind(language_codes[i]))
		language_box.add_child(b)
		language_buttons.append(b)


func _build_prompt() -> void:
	prompt = Control.new()
	prompt.name = "Prompt"
	prompt.set_anchors_preset(Control.PRESET_FULL_RECT)
	prompt.mouse_filter = Control.MOUSE_FILTER_STOP
	prompt.visible = false
	overlay.add_child(prompt)
	var dim: ColorRect = ColorRect.new()
	dim.color = TRuntimeTheme.SCRIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt.add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt.add_child(center)
	_prompt_panel = PanelContainer.new()
	center.add_child(_prompt_panel)
	var box: VBoxContainer = VBoxContainer.new()
	_prompt_panel.add_child(box)
	prompt_label = _label("", &"")
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(prompt_label)
	var actions: HBoxContainer = HBoxContainer.new()
	box.add_child(actions)
	prompt_confirm = _keyed_button("CONTROLS_SWAP", TRuntimeTheme.PRIMARY)
	_ellipsis(prompt_confirm)
	prompt_confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prompt_confirm.pressed.connect(confirm_swap)
	actions.add_child(prompt_confirm)
	prompt_cancel = _keyed_button("CONTROLS_CANCEL", &"")
	_ellipsis(prompt_cancel)
	prompt_cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prompt_cancel.pressed.connect(cancel_capture)
	actions.add_child(prompt_cancel)
	for b: Button in [prompt_confirm, prompt_cancel]:
		var other: Button = prompt_cancel if b == prompt_confirm else prompt_confirm
		b.focus_neighbor_left = b.get_path_to(other)
		b.focus_neighbor_right = b.get_path_to(other)
		b.focus_neighbor_top = NodePath(".")
		b.focus_neighbor_bottom = NodePath(".")
		b.focus_next = b.get_path_to(other)
		b.focus_previous = b.get_path_to(other)


func _ready() -> void:
	if bindings == null:
		bindings = TInputBindings.shared()
	bindings.ensure_actions()
	bindings.changed.connect(_on_bindings_changed)
	_setup_touch.call_deferred()
	get_viewport().size_changed.connect(_apply_metrics)
	_refresh_languages()
	root_control.resized.connect(_layout)
	_apply_metrics()
	select_tab(Tab.KEYBOARD)
	refresh()


func _exit_tree() -> void:
	_unlock_player()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		retranslate()


func retranslate() -> void:
	for i: int in _keyed.size():
		var c: Control = _keyed[i]
		if c is Label:
			(c as Label).text = tr(_keys[i])
		elif c is Button:
			(c as Button).text = tr(_keys[i])
	_refresh_languages()
	_show_status("")
	refresh()


func _input(event: InputEvent) -> void:
	if not overlay.visible:
		return
	if is_capturing():
		if event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion:
			capture_event(event)
			get_viewport().set_input_as_handled()
		return
	if event.is_echo():
		return
	if event.is_action_pressed(&"ui_cancel"):
		if prompt.visible:
			cancel_capture()
		else:
			close()
		get_viewport().set_input_as_handled()
		return
	if prompt.visible:
		return
	if _pad_pressed(event, TPad.L) or _pad_pressed(event, TPad.ZL):
		select_tab(wrapi(current_tab - 1, 0, TAB_NAMES.size()))
		tab_buttons[current_tab].grab_focus()
		get_viewport().set_input_as_handled()
	elif _pad_pressed(event, TPad.R) or _pad_pressed(event, TPad.ZR):
		select_tab(wrapi(current_tab + 1, 0, TAB_NAMES.size()))
		tab_buttons[current_tab].grab_focus()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if _is_toggle(event):
		toggle()
		get_viewport().set_input_as_handled()


func _pad_pressed(event: InputEvent, id: int) -> bool:
	var action: StringName = TPad.action(id)
	return InputMap.has_action(action) and event.is_action_pressed(action)


func _is_toggle(event: InputEvent) -> bool:
	return TGameInput.is_event_pressed(toggle_action, event)


func is_open() -> bool:
	return overlay.visible


func open() -> void:
	if overlay.visible:
		return
	_previous_focus = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	overlay.visible = true
	open_button.visible = false
	_lock_player()
	refresh()
	_focus_first()
	opened.emit()


func close() -> void:
	if not overlay.visible:
		return
	_end_capture()
	overlay.visible = false
	open_button.visible = show_open_button
	if is_inside_tree():
		get_viewport().gui_release_focus()
		if is_instance_valid(_previous_focus) and _previous_focus.is_visible_in_tree():
			_previous_focus.grab_focus()
	_previous_focus = null
	_unlock_player()
	closed.emit()


func toggle() -> void:
	if overlay.visible:
		close()
	else:
		open()


func kind() -> int:
	return TInputBindings.JOYPAD if current_tab == Tab.GAMEPAD else TInputBindings.KEYBOARD


func select_tab(tab: int) -> void:
	_end_capture()
	current_tab = clampi(tab, 0, TAB_NAMES.size() - 1) as Tab
	for i: int in tab_buttons.size():
		tab_buttons[i].set_pressed_no_signal(i == current_tab)
	var options: bool = current_tab == Tab.OPTIONS
	_body.visible = not options
	_footer.visible = not options
	options_box.visible = options
	layout_button.visible = current_tab == Tab.GAMEPAD
	_show_status("")
	refresh()


func slot_event(id: int, slot: int, p_kind: int = -1) -> InputEvent:
	var list: Array[InputEvent] = bindings.events(id, kind() if p_kind < 0 else p_kind)
	return list[slot] if slot < list.size() else null


func slot_text(id: int, slot: int) -> String:
	return slot_buttons[id * 2 + slot].text


func refresh() -> void:
	var k: int = kind()
	var uses: Dictionary[int, PackedStringArray] = {}
	for action: String in TGameInput.actions():
		for id: int in TGameInput.buttons(StringName(action)):
			if not uses.has(id):
				uses[id] = PackedStringArray()
			uses[id].append(action_name(action))
	for id: int in TPad.COUNT:
		for slot: int in 2:
			var e: InputEvent = slot_event(id, slot, k)
			var text: String = TInputBindings.event_text(e) if e != null else ""
			slot_buttons[id * 2 + slot].text = short_text(text) if not text.is_empty() else EMPTY_SLOT
			slot_buttons[id * 2 + slot].tooltip_text = text
		var used: PackedStringArray = uses.get(id, PackedStringArray())
		action_labels[id].text = ", ".join(used)
		action_labels[id].visible = not used.is_empty()
	var nintendo: bool = bindings.joypad_layout == TInputBindings.NINTENDO
	layout_button.text = tr("CONTROLS_LAYOUT_NINTENDO") if nintendo else tr("CONTROLS_LAYOUT_XBOX")
	reset_button.text = tr("CONTROLS_RESET_BUTTON").format({"button": TPad.label(selected_id)})
	diagram.highlighted = selected_id
	for i: int in touch_mode_buttons.size():
		touch_mode_buttons[i].set_pressed_no_signal(i == touch_mode)
	for i: int in touch_size_buttons.size():
		touch_size_buttons[i].set_pressed_no_signal(i == touch_size)
	var chosen: String = TLocale.current()
	for i: int in language_buttons.size():
		language_buttons[i].set_pressed_no_signal(language_codes[i] == chosen)


func short_text(text: String) -> String:
	var prefix: String = tr("INPUT_JOYPAD_BUTTON").format({"name": ""})
	if prefix != "INPUT_JOYPAD_BUTTON" and not prefix.strip_edges().is_empty() and text.begins_with(prefix):
		return text.trim_prefix(prefix)
	return text


func is_capturing() -> bool:
	return _capture_id >= 0 and _pending == null


func is_confirming() -> bool:
	return _capture_id >= 0 and _pending != null


func pending_conflicts() -> PackedInt32Array:
	return _pending_conflicts


func start_capture(id: int, slot: int) -> void:
	if current_tab == Tab.OPTIONS or id < 0 or id >= TPad.COUNT:
		return
	_select(id)
	_capture_id = id
	_capture_slot = clampi(slot, 0, 1)
	_capture_kind = kind()
	_pending = null
	_pending_conflicts = PackedInt32Array()
	_capture_serial += 1
	var key: String = "CONTROLS_PRESS_KEY" if _capture_kind == TInputBindings.KEYBOARD else "CONTROLS_PRESS_BUTTON"
	_show_prompt(tr(key).format({"button": TPad.label(id)}), false)
	if is_inside_tree():
		var serial: int = _capture_serial
		get_tree().create_timer(CAPTURE_SECONDS, true).timeout.connect(func() -> void:
			if serial == _capture_serial and is_capturing():
				cancel_capture()
				_show_status(tr("CONTROLS_TIMEOUT")))


func cancel_capture() -> void:
	var id: int = _capture_id
	_end_capture()
	if id >= 0 and overlay.visible:
		slot_buttons[id * 2].grab_focus()


func capture_event(event: InputEvent) -> bool:
	if not is_capturing() or event.is_echo():
		return false
	var key: InputEventKey = event as InputEventKey
	if key != null:
		if not key.pressed:
			return false
		var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		if code == KEY_ESCAPE:
			cancel_capture()
			return false
		if _capture_kind != TInputBindings.KEYBOARD:
			return false
		var k: InputEventKey = InputEventKey.new()
		k.physical_keycode = code
		_take(k)
		return true
	if _capture_kind != TInputBindings.JOYPAD:
		if event.is_action_pressed(&"ui_cancel"):
			cancel_capture()
		return false
	var button: InputEventJoypadButton = event as InputEventJoypadButton
	if button != null:
		if not button.pressed:
			return false
		var b: InputEventJoypadButton = InputEventJoypadButton.new()
		b.button_index = button.button_index
		b.device = -1
		_take(b)
		return true
	var motion: InputEventJoypadMotion = event as InputEventJoypadMotion
	if motion != null and absf(motion.axis_value) >= AXIS_THRESHOLD:
		var m: InputEventJoypadMotion = InputEventJoypadMotion.new()
		m.axis = motion.axis
		m.axis_value = signf(motion.axis_value)
		m.device = -1
		_take(m)
		return true
	return false


func confirm_swap() -> void:
	if not is_confirming():
		return
	var e: InputEvent = _pending
	var old: InputEvent = slot_event(_capture_id, _capture_slot, _capture_kind)
	var names: PackedStringArray = PackedStringArray()
	for other: int in _pending_conflicts:
		var s: int = _slot_of(other, e, _capture_kind)
		if s < 0:
			continue
		if old != null:
			bindings.bind(other, _capture_kind, old, s)
		else:
			bindings.unbind(other, _capture_kind, s)
		names.append(TPad.label(other))
	var id: int = _capture_id
	bindings.bind(id, _capture_kind, e, _capture_slot)
	_end_capture()
	_commit()
	_show_status(tr("CONTROLS_SWAPPED").format({"buttons": ", ".join(names)}))
	slot_buttons[id * 2].grab_focus()


func reset_button_bindings(id: int) -> void:
	_end_capture()
	bindings.reset(id)
	_commit()
	_show_status(tr("CONTROLS_RESET_DONE").format({"button": TPad.label(id)}))


func reset_all() -> void:
	_end_capture()
	bindings.reset_all()
	_commit()
	_show_status(tr("CONTROLS_RESET_ALL_DONE"))


func toggle_joypad_layout() -> void:
	var nintendo: bool = bindings.joypad_layout == TInputBindings.NINTENDO
	set_joypad_layout(TInputBindings.POSITIONAL_XBOX if nintendo else TInputBindings.NINTENDO)


func set_joypad_layout(value: int) -> void:
	bindings.joypad_layout = value
	_commit()


func set_touch_mode(mode: int) -> void:
	touch_mode = clampi(mode, 0, TOUCH_MODE_NAMES.size() - 1) as TouchMode
	save_touch_settings()
	apply_touch_settings()
	if touch_config_path == TTouchControls.config_path and is_inside_tree():
		TTouchControls.set_forced_mode(get_tree(), int(touch_mode))
	refresh()


func set_touch_size(index: int) -> void:
	touch_size = clampi(index, 0, TesseraTouchPad.SIZE_SCALES.size() - 1)
	save_touch_settings()
	apply_touch_settings()
	refresh()


func set_language(code: String) -> void:
	TLocale.set_locale(code)
	retranslate()


func action_name(action: String) -> String:
	var key: String = "CONTROLS_ACTION_" + action.to_upper()
	var text: String = tr(key)
	return action.capitalize() if text == key else text


func touch_scale() -> float:
	return TesseraTouchPad.scale_for_size(touch_size)


func touch_should_show() -> bool:
	match touch_mode:
		TouchMode.ALWAYS:
			return true
		TouchMode.NEVER:
			return false
	var auto: bool = DisplayServer.is_touchscreen_available()
	return auto or (touch_pad != null and touch_pad.show_without_touchscreen)


func load_touch_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(touch_config_path) == OK:
		touch_mode = clampi(int(cfg.get_value(TOUCH_SECTION, "mode", TouchMode.AUTO)), 0, TOUCH_MODE_NAMES.size() - 1) as TouchMode
		touch_size = clampi(int(cfg.get_value(TOUCH_SECTION, "size", 1)), 0, TesseraTouchPad.SIZE_SCALES.size() - 1)
	apply_touch_settings()


func save_touch_settings() -> Error:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.load(touch_config_path)
	cfg.set_value(TOUCH_SECTION, "mode", int(touch_mode))
	cfg.set_value(TOUCH_SECTION, "size", touch_size)
	var err: Error = cfg.save(touch_config_path)
	if touch_config_path == TTouchControls.config_path:
		TTouchControls.forget_mode()
	return err


func apply_touch_settings() -> void:
	if touch_pad == null:
		return
	touch_pad.touch_scale = touch_scale()
	touch_pad.visible = touch_should_show()


func _setup_touch() -> void:
	if touch_pad == null:
		touch_pad = _find_touch_pad()
	load_touch_settings()


func _find_touch_pad() -> TesseraTouchPad:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group(TesseraTouchPad.GROUP) as TesseraTouchPad


func _take(e: InputEvent) -> void:
	var conflicts: PackedInt32Array = PackedInt32Array()
	for other: int in bindings.conflicts(e):
		if other != _capture_id and not conflicts.has(other):
			conflicts.append(other)
	if conflicts.is_empty():
		var id: int = _capture_id
		var other_slot: int = 1 - _capture_slot
		var other_event: InputEvent = slot_event(id, other_slot, _capture_kind)
		if other_event != null and same_input(other_event, e):
			var old: InputEvent = slot_event(id, _capture_slot, _capture_kind)
			if old != null:
				bindings.bind(id, _capture_kind, old, other_slot)
			else:
				bindings.unbind(id, _capture_kind, other_slot)
		bindings.bind(id, _capture_kind, e, _capture_slot)
		_end_capture()
		_commit()
		_show_status(tr("CONTROLS_BOUND").format({"button": TPad.label(id), "input": TInputBindings.event_text(e)}))
		slot_buttons[id * 2 + mini(_capture_slot, 1)].grab_focus()
		return
	_pending = e
	_pending_conflicts = conflicts
	var names: PackedStringArray = PackedStringArray()
	for other: int in conflicts:
		names.append(TPad.label(other))
	_show_prompt(tr("CONTROLS_CONFLICT").format({"input": TInputBindings.event_text(e), "buttons": ", ".join(names)}), true)


func _slot_of(id: int, e: InputEvent, p_kind: int) -> int:
	var list: Array[InputEvent] = bindings.events(id, p_kind)
	for i: int in list.size():
		if list[i] != null and same_input(list[i], e):
			return i
	return -1


static func same_input(a: InputEvent, b: InputEvent) -> bool:
	if a is InputEventKey and b is InputEventKey:
		var ka: InputEventKey = a as InputEventKey
		var kb: InputEventKey = b as InputEventKey
		var ca: Key = ka.physical_keycode if ka.physical_keycode != KEY_NONE else ka.keycode
		var cb: Key = kb.physical_keycode if kb.physical_keycode != KEY_NONE else kb.keycode
		return ca == cb
	if a is InputEventJoypadButton and b is InputEventJoypadButton:
		return (a as InputEventJoypadButton).button_index == (b as InputEventJoypadButton).button_index
	if a is InputEventJoypadMotion and b is InputEventJoypadMotion:
		var ma: InputEventJoypadMotion = a as InputEventJoypadMotion
		var mb: InputEventJoypadMotion = b as InputEventJoypadMotion
		return ma.axis == mb.axis and signf(ma.axis_value) == signf(mb.axis_value)
	return false


func _commit() -> void:
	bindings.save_user()
	refresh()
	bindings_changed.emit()


func _end_capture() -> void:
	_capture_id = -1
	_pending = null
	_pending_conflicts = PackedInt32Array()
	_capture_serial += 1
	prompt.visible = false


func _show_prompt(text: String, confirm: bool) -> void:
	prompt_label.text = text
	prompt_confirm.visible = confirm
	prompt.visible = true
	if is_inside_tree():
		(prompt_confirm if confirm else prompt_cancel).grab_focus()


func _show_status(text: String) -> void:
	status_label.text = text
	status_label.visible = not text.is_empty()


func _select(id: int) -> void:
	if id < 0 or id >= TPad.COUNT:
		return
	selected_id = id
	diagram.highlighted = id
	reset_button.text = tr("CONTROLS_RESET_BUTTON").format({"button": TPad.label(id)})


func _on_diagram_tapped(id: int) -> void:
	if current_tab == Tab.OPTIONS:
		return
	_select(id)
	var b: Button = slot_buttons[id * 2]
	b.grab_focus()
	list_scroll.ensure_control_visible.call_deferred(b)


func _on_bindings_changed() -> void:
	if overlay.visible and not is_capturing():
		refresh()


func _focus_first() -> void:
	if not is_inside_tree():
		return
	if current_tab == Tab.OPTIONS:
		touch_mode_buttons[touch_mode].grab_focus()
	else:
		slot_buttons[selected_id * 2].grab_focus()


func _find_player() -> TesseraPlayer:
	var network: TesseraNetwork = TesseraNameTags.find_network(self)
	if network != null and network.player != null:
		return network.player
	var top: Node = self
	while top != null and not (top is TesseraMap):
		top = top.get_parent()
	if top is TesseraMap:
		var list: Array[TesseraPlayer] = (top as TesseraMap).get_players()
		if not list.is_empty():
			return list[0]
	return null


func _lock_player() -> void:
	var p: TesseraPlayer = _find_player()
	if p == null or p.player_controller == null:
		return
	p.player_controller.lock(self)
	_locked_controller = p.player_controller


func _unlock_player() -> void:
	if _locked_controller != null:
		_locked_controller.unlock(self)
		_locked_controller = null


func _apply_metrics() -> void:
	if not is_inside_tree():
		return
	metrics = TRuntimeTheme.for_viewport(get_viewport(), min_font_size)
	root_control.theme = metrics.theme
	for c: Control in _sized:
		c.custom_minimum_size.y = metrics.touch
	_layout()


func _layout() -> void:
	if metrics == null:
		return
	var safe: Rect2 = metrics.safe_margins
	var w: float = root_control.size.x
	var h: float = root_control.size.y
	var g: int = metrics.gutter
	var wide_max: float = metrics.max_width * 1.5
	var side: float = maxf(0.0, (w - wide_max) / 2.0)
	_margin.add_theme_constant_override(&"margin_left", int(maxf(g / 2.0 + safe.position.x, side)))
	_margin.add_theme_constant_override(&"margin_right", int(maxf(g / 2.0 + safe.size.x, side)))
	_margin.add_theme_constant_override(&"margin_top", int(g / 2.0 + safe.position.y))
	_margin.add_theme_constant_override(&"margin_bottom", int(g / 2.0 + safe.size.y))
	var landscape: bool = w > h
	_body.vertical = not landscape
	diagram.custom_minimum_size = Vector2(0, 0) if landscape else Vector2(0, roundi(h * 0.22))
	diagram.size_flags_vertical = Control.SIZE_EXPAND_FILL if landscape else Control.SIZE_FILL
	var list_width: float = minf(w, wide_max) * (0.65 if landscape else 1.0)
	for c: VBoxContainer in _name_columns:
		c.custom_minimum_size.x = roundi(list_width * 0.24)
	_list.add_theme_constant_override(&"separation", maxi(1, metrics.spacing / 2))
	_prompt_panel.custom_minimum_size.x = minf(w - g * 2, metrics.max_width * 0.8)
	open_button.visible = show_open_button and not overlay.visible
	open_button.offset_left = g / 2.0 + safe.position.x
	open_button.offset_top = g / 2.0 + safe.position.y
	open_button.offset_right = open_button.offset_left
	open_button.offset_bottom = open_button.offset_top


func _label(text: String, variation: StringName) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.theme_type_variation = variation
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 1
	return l


func _button(text: String, variation: StringName) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.theme_type_variation = variation
	b.custom_minimum_size.y = 48
	_sized.append(b)
	return b


func _keyed_button(key: String, variation: StringName) -> Button:
	var b: Button = _button(tr(key), variation)
	_keyed.append(b)
	_keys.append(key)
	return b


func _keyed_label(key: String, variation: StringName) -> Label:
	var l: Label = _label(tr(key), variation)
	_keyed.append(l)
	_keys.append(key)
	return l


func _ellipsis(b: Button) -> void:
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


func _refresh_languages() -> void:
	for i: int in language_buttons.size():
		language_buttons[i].text = TLocale.language_name(language_codes[i])
		language_buttons[i].set_pressed_no_signal(language_codes[i] == TLocale.current())
