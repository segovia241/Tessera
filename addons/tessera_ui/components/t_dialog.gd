class_name TDialog
extends Control
## Modal dialog drawn inside the app (not a separate window). On screens narrower than
## [constant TTokens.PHONE_MAX_WIDTH] it becomes a full-screen sheet; on wider screens it is a
## centered card over a dimmed scrim. Hosts route the Android back button to [method close].
## Put fields in [member content] and buttons with
## [method add_action], then call [method open].

signal opened
signal closed

## Text shown in the header.
@export var title: String = "": set = set_title
## Lets the scrim, the close button, Escape and the Android back button close the dialog.
@export var dismissable: bool = true: set = set_dismissable
## Width of the centered card on wide screens.
@export var max_width: int = TTokens.DIALOG_MAX_WIDTH
## Frees the dialog when it closes.
@export var free_on_close: bool = true

var panel: PanelContainer
var content: VBoxContainer
var actions: HBoxContainer
var initial_focus: Control
var is_sheet: bool = false
var is_open: bool = false

var _scrim: PanelContainer
var _title_label: Label
var _close_button: TIconButton
var _scroll: ScrollContainer
var _layout_queued: bool = false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_scrim = PanelContainer.new()
	_scrim.theme_type_variation = TTokens.SCRIM
	_scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_scrim.gui_input.connect(_on_scrim_input)
	add_child(_scrim)
	panel = PanelContainer.new()
	panel.theme_type_variation = TTokens.DIALOG_PANEL
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)
	var column: VBoxContainer = TUi.vbox(TTokens.SPACE_L)
	panel.add_child(column)
	var header: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	column.add_child(header)
	_title_label = TUi.label("", TTokens.DIALOG_TITLE)
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title_label.custom_minimum_size.x = 80
	header.add_child(_title_label)
	_close_button = TIconButton.new(&"close", "UI_CLOSE")
	_close_button.pressed.connect(close)
	header.add_child(_close_button)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_scroll)
	content = TUi.vbox(TTokens.SPACE_L)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.minimum_size_changed.connect(_queue_layout)
	_scroll.add_child(content)
	actions = TUi.hbox(TTokens.SPACE_S)
	actions.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(actions)
	resized.connect(_queue_layout)


func set_title(value: String) -> void:
	title = value
	_title_label.text = value


func set_dismissable(value: bool) -> void:
	dismissable = value
	_close_button.visible = value


func add_action(text: String, variation: StringName = &"", closes: bool = false) -> Button:
	var b: Button = TUi.button(text, variation)
	if closes:
		b.pressed.connect(close)
	actions.add_child(b)
	_queue_layout()
	return b


func open(from: Node) -> void:
	if not is_inside_tree():
		var host: Control = TUi.overlay_host(from)
		if host == null:
			host = from as Control
		if host == null:
			push_error("TDialog.open: no overlay host for %s" % from)
			return
		host.add_child(self)
	visible = true
	is_open = true
	move_to_front()
	_layout()
	modulate.a = 0.0
	var tween: Tween = create_tween()
	tween.tween_property(self, ^"modulate:a", 1.0, 0.12)
	if initial_focus != null:
		initial_focus.grab_focus.call_deferred()
	opened.emit()


func close() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	closed.emit()
	if free_on_close:
		queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if is_open and dismissable and event.is_action_pressed(&"ui_cancel") and is_topmost():
		get_viewport().set_input_as_handled()
		close()


func is_topmost() -> bool:
	var parent: Node = get_parent()
	if parent == null:
		return true
	for i: int in range(get_index() + 1, parent.get_child_count()):
		var other: TDialog = parent.get_child(i) as TDialog
		if other != null and other.is_open:
			return false
	return true


func _on_scrim_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if dismissable and mb != null and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
		close()


func _queue_layout() -> void:
	if _layout_queued:
		return
	_layout_queued = true
	_layout.call_deferred()


func _layout() -> void:
	_layout_queued = false
	if not is_inside_tree():
		return
	var area: Vector2 = size
	is_sheet = area.x < TTokens.PHONE_MAX_WIDTH
	panel.theme_type_variation = TTokens.SHEET_PANEL if is_sheet else TTokens.DIALOG_PANEL
	_scrim.visible = not is_sheet
	actions.alignment = BoxContainer.ALIGNMENT_CENTER if is_sheet else BoxContainer.ALIGNMENT_END
	for child: Node in actions.get_children():
		var c: Control = child as Control
		if c != null:
			c.size_flags_horizontal = Control.SIZE_EXPAND_FILL if is_sheet else Control.SIZE_FILL
	if is_sheet:
		panel.position = Vector2.ZERO
		panel.size = area
		return
	var margin: float = float(TTokens.SPACE_XL)
	var width: float = minf(max_width, area.x - margin * 2.0)
	panel.size = Vector2(width, 0)
	var desired: float = panel.get_combined_minimum_size().y + content.get_combined_minimum_size().y
	var height: float = minf(desired, area.y - margin * 2.0)
	panel.size = Vector2(width, height)
	panel.position = ((area - panel.size) / 2.0).round()
