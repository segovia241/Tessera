class_name TProjectControlsScreen
extends TScreen
## Default controls of the open project: the keys and gamepad inputs of every virtual controller
## button, the gamepad layout, which button each game action uses, which buttons the on-screen
## controller shows and how the in-game menus are drawn.
## Edits stay in memory until Save writes them to the project's project.godot.

const PAGE_NAMES: PackedStringArray = ["APP_CONTROLS_PAGE_BUTTONS", "APP_CONTROLS_PAGE_ACTIONS", "APP_CONTROLS_PAGE_TOUCH"]
const KIND_NAMES: PackedStringArray = ["APP_CONTROLS_KEYBOARD", "APP_CONTROLS_GAMEPAD"]
const LAYOUT_NAMES: PackedStringArray = ["APP_CONTROLS_LAYOUT_NINTENDO", "APP_CONTROLS_LAYOUT_XBOX"]
const RENDER_MODE_NAMES: PackedStringArray = ["APP_CONTROLS_RENDER_HD", "APP_CONTROLS_RENDER_PIXEL"]
const SLOT_WIDTH: int = 120
const ROW_STACK_BELOW: int = 520
const AXIS_THRESHOLD: float = 0.6

var project: Dictionary = {}
var input: TProjectInput = TProjectInput.new()
var dirty: bool = false
var app_bar: TAppBar
var page_tabs: TSegmented
var kind_tabs: TSegmented
var layout_tabs: TSegmented
var render_tabs: TSegmented
var layout_box: VBoxContainer
var slot_buttons: Array[Button] = []
var reset_buttons: Array[TIconButton] = []
var action_pickers: Dictionary[StringName, Array] = {}
var touch_checks: Array[CheckBox] = []
var name_labels: Array[Label] = []
var message_label: Label
var save_button: Button
var revert_button: Button
var capture_dialog: TDialog

var _pages: Array[Control] = []
var _action_list: VBoxContainer
var _capture_id: int = -1
var _capture_slot: int = 0


func _init(p_app: TesseraApp = null, p_project: Dictionary = {}) -> void:
	super(p_app)
	project = p_project
	var column: VBoxContainer = TUi.vbox(0)
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(column)
	app_bar = TAppBar.new()
	app_bar.show_back = true
	app_bar.title = "APP_CONTROLS_TITLE"
	app_bar.subtitle = String(project.get("name", ""))
	app_bar.back_pressed.connect(_on_back)
	column.add_child(app_bar)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var page: TContentColumn = TContentColumn.new()
	page.max_width = 820
	scroll.add_child(page)
	var body: VBoxContainer = TUi.vbox(TTokens.SPACE_L)
	page.add_child(body)
	page_tabs = TSegmented.new()
	page_tabs.options = PAGE_NAMES
	page_tabs.selected_changed.connect(show_page)
	body.add_child(page_tabs)
	_pages.append(_build_buttons_page(body))
	_pages.append(_build_actions_page(body))
	_pages.append(_build_touch_page(body))
	var footer_bar: PanelContainer = PanelContainer.new()
	footer_bar.theme_type_variation = TTokens.TOOLBAR
	column.add_child(footer_bar)
	var footer: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	footer_bar.add_child(footer)
	message_label = TUi.wrapped_label("", TTokens.SECONDARY_TEXT)
	message_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer.add_child(message_label)
	revert_button = TUi.button("APP_CONTROLS_REVERT", TTokens.SECONDARY_BUTTON)
	revert_button.pressed.connect(revert)
	footer.add_child(revert_button)
	save_button = TUi.button("APP_CONTROLS_SAVE", TTokens.PRIMARY_BUTTON)
	save_button.pressed.connect(save)
	footer.add_child(save_button)
	load_project()
	show_page(0)


func _build_buttons_page(body: VBoxContainer) -> Control:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_M)
	body.add_child(box)
	box.add_child(TUi.wrapped_label("APP_CONTROLS_BUTTONS_HINT", TTokens.SECONDARY_TEXT))
	kind_tabs = TSegmented.new()
	kind_tabs.options = KIND_NAMES
	kind_tabs.selected_changed.connect(func(_i: int) -> void: refresh())
	box.add_child(kind_tabs)
	layout_box = TUi.vbox(TTokens.SPACE_S)
	box.add_child(layout_box)
	layout_box.add_child(TUi.label("APP_CONTROLS_LAYOUT", TTokens.BODY_STRONG))
	layout_box.add_child(TUi.wrapped_label("APP_CONTROLS_LAYOUT_HINT", TTokens.SECONDARY_TEXT))
	layout_tabs = TSegmented.new()
	layout_tabs.options = LAYOUT_NAMES
	layout_tabs.selected_changed.connect(set_joypad_layout)
	layout_box.add_child(layout_tabs)
	var card: TCard = TCard.new()
	card.set_variations(TTokens.CARD_FLUSH, TTokens.CARD_FLUSH, TTokens.CARD_FLUSH)
	box.add_child(card)
	var rows: VBoxContainer = TUi.vbox(0)
	card.add_child(rows)
	for id: int in TPad.COUNT:
		if id > 0:
			rows.add_child(HSeparator.new())
		var row: TResponsiveContainer = TResponsiveContainer.new()
		row.stack_below = ROW_STACK_BELOW
		row.separation = TTokens.SPACE_XS
		var pad: MarginContainer = TUi.margin(TTokens.SPACE_S)
		pad.add_child(row)
		rows.add_child(pad)
		var name_label: Label = TUi.label(TPad.label(id), TTokens.BODY_STRONG)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.size_flags_stretch_ratio = 0.7
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_label.clip_text = true
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_label.custom_minimum_size.x = 1
		name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		row.add_child(name_label)
		name_labels.append(name_label)
		var slots: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
		slots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(slots)
		for slot: int in TProjectInput.SLOTS:
			var b: Button = TUi.button("-", TTokens.SECONDARY_BUTTON)
			b.custom_minimum_size.x = SLOT_WIDTH
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.clip_text = true
			b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			b.pressed.connect(start_capture.bind(id, slot))
			slots.add_child(b)
			slot_buttons.append(b)
		var reset: TIconButton = TIconButton.new(&"reset", "APP_CONTROLS_RESET_TOOLTIP")
		reset.pressed.connect(reset_button_defaults.bind(id))
		slots.add_child(reset)
		reset_buttons.append(reset)
	return box


func _build_actions_page(body: VBoxContainer) -> Control:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_M)
	body.add_child(box)
	box.add_child(TUi.wrapped_label("APP_CONTROLS_ACTIONS_HINT", TTokens.SECONDARY_TEXT))
	var card: TCard = TCard.new()
	card.set_variations(TTokens.CARD_FLUSH, TTokens.CARD_FLUSH, TTokens.CARD_FLUSH)
	box.add_child(card)
	_action_list = TUi.vbox(0)
	card.add_child(_action_list)
	return box


func _build_touch_page(body: VBoxContainer) -> Control:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_M)
	body.add_child(box)
	box.add_child(TUi.label("APP_CONTROLS_RENDER", TTokens.BODY_STRONG))
	box.add_child(TUi.wrapped_label("APP_CONTROLS_RENDER_HINT", TTokens.SECONDARY_TEXT))
	render_tabs = TSegmented.new()
	render_tabs.options = RENDER_MODE_NAMES
	render_tabs.selected_changed.connect(func(i: int) -> void: set_render_mode(TesseraWorldView.MODES[i]))
	box.add_child(render_tabs)
	box.add_child(TUi.label("APP_CONTROLS_TOUCH_BUTTONS", TTokens.BODY_STRONG))
	box.add_child(TUi.wrapped_label("APP_CONTROLS_TOUCH_HINT", TTokens.SECONDARY_TEXT))
	var card: TCard = TCard.new()
	box.add_child(card)
	var grid: TAdaptiveGrid = TAdaptiveGrid.new()
	grid.min_column_width = 150
	grid.max_columns = 4
	grid.gap = TTokens.SPACE_S
	card.add_child(grid)
	for id: int in TPad.COUNT:
		var check: CheckBox = CheckBox.new()
		check.text = TPad.label(id)
		check.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		check.custom_minimum_size.y = TTokens.TOUCH_MIN
		check.toggled.connect(func(on: bool) -> void:
			input.set_touch_visible(id, on)
			_mark_dirty())
		grid.add_child(check)
		touch_checks.append(check)
	return box


func slot_text(id: int, slot: int) -> String:
	return slot_buttons[id * TProjectInput.SLOTS + slot].text


func project_path() -> String:
	return String(project.get("path", ""))


func kind() -> int:
	return TInputBindings.JOYPAD if kind_tabs.selected == 1 else TInputBindings.KEYBOARD


func load_project() -> Error:
	var err: Error = input.load_project(project_path())
	dirty = false
	_rebuild_actions()
	refresh()
	_show_message(input.last_error if err != OK else "", err != OK)
	return err


func show_page(index: int) -> void:
	for i: int in _pages.size():
		_pages[i].visible = i == index
	if page_tabs.selected != index:
		page_tabs.selected = index


func refresh() -> void:
	var loaded: bool = input.is_loaded()
	var k: int = kind()
	for id: int in TPad.COUNT:
		for slot: int in TProjectInput.SLOTS:
			var e: InputEvent = input.event_at(id, k, slot)
			var b: Button = slot_buttons[id * TProjectInput.SLOTS + slot]
			b.text = TInputBindings.event_text(e) if e != null else "-"
			b.disabled = not loaded
		reset_buttons[id].disabled = not loaded
		touch_checks[id].set_pressed_no_signal(input.touch_visible.has(id))
		touch_checks[id].disabled = not loaded
	for action: StringName in action_pickers:
		var ids: PackedInt32Array = input.game_actions.get(action, PackedInt32Array())
		var pickers: Array = action_pickers[action]
		for s: int in pickers.size():
			var picker: OptionButton = pickers[s] as OptionButton
			picker.select(ids[s] + 1 if s < ids.size() else 0)
	layout_box.visible = k == TInputBindings.JOYPAD
	layout_tabs.selected = input.joypad_layout
	render_tabs.selected = maxi(0, TesseraWorldView.MODES.find(input.render_mode))
	save_button.disabled = not dirty or not loaded
	revert_button.disabled = not dirty


func _rebuild_actions() -> void:
	for child: Node in _action_list.get_children():
		child.queue_free()
	action_pickers.clear()
	var names: Array[StringName] = []
	for action: StringName in input.game_actions:
		names.append(action)
	names.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for i: int in names.size():
		var action: StringName = names[i]
		if i > 0:
			_action_list.add_child(HSeparator.new())
		var pad: MarginContainer = TUi.margin(TTokens.SPACE_S)
		_action_list.add_child(pad)
		var row: TResponsiveContainer = TResponsiveContainer.new()
		row.stack_below = 480
		row.separation = TTokens.SPACE_S
		pad.add_child(row)
		var title: Label = TUi.label(action_title(action), TTokens.BODY_STRONG)
		title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(title)
		var pickers_row: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
		row.add_child(pickers_row)
		var pickers: Array = []
		for s: int in TProjectInput.SLOTS:
			var picker: OptionButton = OptionButton.new()
			picker.custom_minimum_size = Vector2(150, TTokens.TOUCH_MIN)
			picker.add_item("APP_CONTROLS_NONE", 0)
			for id: int in TPad.COUNT:
				picker.add_item(TPad.label(id), id + 1)
				picker.set_item_auto_translate_mode(id + 1, Node.AUTO_TRANSLATE_MODE_DISABLED)
			picker.item_selected.connect(func(_index: int) -> void: _on_action_picked(action))
			pickers_row.add_child(picker)
			pickers.append(picker)
		action_pickers[action] = pickers


func action_title(action: StringName) -> String:
	var key: String = "CONTROLS_ACTION_" + String(action).to_upper()
	var text: String = tr(key)
	return text if text != key else String(action).capitalize()


func _on_action_picked(action: StringName) -> void:
	var ids: PackedInt32Array = PackedInt32Array()
	for picker: Variant in action_pickers[action]:
		var id: int = (picker as OptionButton).get_selected_id() - 1
		if id >= 0 and not ids.has(id):
			ids.append(id)
	input.set_action_buttons(action, ids)
	_mark_dirty()


func set_action_buttons(action: StringName, ids: PackedInt32Array) -> void:
	input.set_action_buttons(action, ids)
	_mark_dirty()


func set_joypad_layout(value: int) -> void:
	if not input.is_loaded() or input.joypad_layout == value:
		return
	input.set_joypad_layout(value)
	_mark_dirty()


func set_render_mode(value: String) -> void:
	if not input.is_loaded() or input.render_mode == value:
		return
	input.set_render_mode(value)
	_mark_dirty()


func set_touch_visible(id: int, shown: bool) -> void:
	input.set_touch_visible(id, shown)
	_mark_dirty()


func start_capture(id: int, slot: int) -> void:
	if not input.is_loaded():
		return
	_capture_id = id
	_capture_slot = slot
	capture_dialog = TDialog.new()
	capture_dialog.title = TPad.label(id)
	var key: String = "APP_CONTROLS_PRESS_KEY" if kind() == TInputBindings.KEYBOARD else "APP_CONTROLS_PRESS_BUTTON"
	capture_dialog.content.add_child(TUi.wrapped_label(tr(key)))
	capture_dialog.add_action(tr("APP_CONTROLS_CLEAR"), TTokens.SECONDARY_BUTTON).pressed.connect(func() -> void:
		input.unbind(_capture_id, kind(), _capture_slot)
		_mark_dirty()
		capture_dialog.close())
	capture_dialog.initial_focus = capture_dialog.add_action(tr("APP_CONTROLS_CANCEL"), TTokens.FLAT_BUTTON, true)
	capture_dialog.closed.connect(func() -> void:
		_capture_id = -1
		capture_dialog = null)
	capture_dialog.open(self)


func is_capturing() -> bool:
	return _capture_id >= 0


func _input(event: InputEvent) -> void:
	if not is_capturing() or event.is_echo():
		return
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion:
		get_viewport().set_input_as_handled()
		capture_event(event)


func capture_event(event: InputEvent) -> bool:
	if not is_capturing():
		return false
	var k: int = kind()
	var captured: InputEvent = null
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo:
		var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		if code == KEY_ESCAPE:
			_close_capture()
			return false
		if k == TInputBindings.KEYBOARD:
			var e: InputEventKey = InputEventKey.new()
			e.physical_keycode = code
			captured = e
	elif k == TInputBindings.JOYPAD and event is InputEventJoypadButton and event.is_pressed():
		var b: InputEventJoypadButton = InputEventJoypadButton.new()
		b.button_index = (event as InputEventJoypadButton).button_index
		b.device = -1
		captured = b
	elif k == TInputBindings.JOYPAD and event is InputEventJoypadMotion:
		var motion: InputEventJoypadMotion = event as InputEventJoypadMotion
		if absf(motion.axis_value) >= AXIS_THRESHOLD:
			var m: InputEventJoypadMotion = InputEventJoypadMotion.new()
			m.axis = motion.axis
			m.axis_value = signf(motion.axis_value)
			m.device = -1
			captured = m
	if captured == null:
		return false
	assign(_capture_id, k, _capture_slot, captured)
	_close_capture()
	return true


func assign(id: int, k: int, slot: int, event: InputEvent) -> void:
	var old: InputEvent = input.event_at(id, k, slot)
	var swapped: PackedStringArray = PackedStringArray()
	var own: int = input.slot_of(id, k, event)
	if own >= 0 and own != slot:
		input.bind(id, k, old, own)
	for other: int in input.conflicts(event, k, id):
		var s: int = input.slot_of(other, k, event)
		input.bind(other, k, old, s)
		swapped.append(TPad.label(other))
	input.bind(id, k, event, slot)
	_mark_dirty()
	if not swapped.is_empty() and input.validate().is_empty():
		_show_message(tr("APP_CONTROLS_SWAPPED").format({"input": TInputBindings.event_text(event), "buttons": ", ".join(swapped)}), false)


func reset_button_defaults(id: int) -> void:
	input.reset(id)
	_mark_dirty()


func save() -> Error:
	var err: Error = input.save()
	if err != OK:
		_show_message(input.last_error, true)
		return err
	dirty = false
	refresh()
	_show_message(tr("APP_CONTROLS_SAVED"), false)
	if is_inside_tree() and app != null:
		TToast.show_message(self, tr("APP_CONTROLS_SAVED_TOAST"), TToast.KIND_SUCCESS)
	return OK


func revert() -> void:
	load_project()


func handle_back() -> bool:
	if is_capturing():
		_close_capture()
		return true
	if dirty:
		_confirm_discard()
		return true
	return false


func _on_back() -> void:
	if not handle_back() and app != null:
		app.pop_screen()


func _confirm_discard() -> void:
	var d: TConfirmDialog = TConfirmDialog.ask(self, tr("APP_CONTROLS_DISCARD_TITLE"), tr("APP_CONTROLS_DISCARD_MESSAGE"), tr("APP_CONTROLS_DISCARD"), true)
	d.confirmed.connect(func() -> void:
		dirty = false
		if app != null:
			app.pop_screen())


func _close_capture() -> void:
	if capture_dialog != null:
		capture_dialog.close()
	_capture_id = -1


func _mark_dirty() -> void:
	dirty = true
	_show_validation()
	refresh()


func _show_validation() -> void:
	var errors: PackedStringArray = input.validate()
	_show_message(errors[0] if not errors.is_empty() else tr("APP_CONTROLS_NOT_SAVED"), not errors.is_empty())


func retranslate() -> void:
	for id: int in TPad.COUNT:
		name_labels[id].text = TPad.label(id)
		touch_checks[id].text = TPad.label(id)
	_rebuild_actions()
	refresh()
	if dirty:
		_show_validation()


func _show_message(text: String, is_error: bool) -> void:
	message_label.text = text
	message_label.theme_type_variation = TTokens.ERROR_TEXT if is_error else TTokens.SECONDARY_TEXT

