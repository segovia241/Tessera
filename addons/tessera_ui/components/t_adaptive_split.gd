class_name TAdaptiveSplit
extends Control
## Main area plus a side panel. On wide screens the panel is a sidebar on the right; under
## [constant TTokens.PHONE_MAX_WIDTH] it turns into a bottom sheet that slides over the main area.
## On a phone or tablet held sideways (Tessera is meant for landscape) it is a drawer over the right
## of the main area, closed until asked for, so the main view keeps the whole screen.
## Put the main view in [member main_area] and the panel contents in [member side_content].

signal side_toggled(open: bool)
signal breakpoint_changed(new_breakpoint: TTokens.Breakpoint)

## Width of the sidebar on wide screens.
@export var side_width: int = 320: set = set_side_width
## Fraction of the height the bottom sheet takes on phones.
@export_range(0.2, 0.95) var sheet_fraction: float = 0.5
## Whether the side panel is shown.
@export var side_open: bool = true: set = set_side_open
## On mobile, a drawer over the main area instead of a sidebar beside it.
@export var drawer_on_mobile: bool = true

var main_area: Control
var side_panel: PanelContainer
var side_content: VBoxContainer
var is_phone: bool = false
var is_drawer: bool = false
var _drawer_open: bool = false
var current_breakpoint: TTokens.Breakpoint = TTokens.Breakpoint.DESKTOP
var _handle: Button
var _phone_side_open: bool = false


func _init() -> void:
	clip_contents = true
	main_area = Control.new()
	main_area.clip_contents = true
	add_child(main_area)
	side_panel = PanelContainer.new()
	side_panel.theme_type_variation = TTokens.SIDEBAR
	side_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(side_panel)
	var column: VBoxContainer = TUi.vbox(TTokens.SPACE_M)
	side_panel.add_child(column)
	_handle = Button.new()
	_handle.theme_type_variation = TTokens.FLAT_BUTTON
	_handle.icon = TIcons.texture(&"chevron_down")
	_handle.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_handle.tooltip_text = "UI_HIDE_PANEL"
	_handle.custom_minimum_size.y = 32
	_handle.pressed.connect(set_side_open.bind(false))
	column.add_child(_handle)
	side_content = TUi.vbox(TTokens.SPACE_M)
	side_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(side_content)
	resized.connect(_layout)


func set_side_width(value: int) -> void:
	side_width = value
	_layout()


func set_side_open(value: bool) -> void:
	if is_phone:
		_phone_side_open = value
	elif is_drawer:
		_drawer_open = value
	else:
		side_open = value
	_layout()
	side_toggled.emit(value)


func is_side_visible() -> bool:
	if is_phone:
		return _phone_side_open
	return _drawer_open if is_drawer else side_open


func toggle_side() -> void:
	set_side_open(not is_side_visible())


func _layout() -> void:
	if side_panel == null:
		return
	var bp: TTokens.Breakpoint = TTokens.breakpoint_for_width(size.x)
	var phone: bool = bp == TTokens.Breakpoint.PHONE
	if phone != is_phone:
		is_phone = phone
		_phone_side_open = false
	if bp != current_breakpoint:
		current_breakpoint = bp
		breakpoint_changed.emit(bp)
	_handle.visible = is_phone
	if is_phone:
		side_panel.theme_type_variation = TTokens.BOTTOM_SHEET
		main_area.position = Vector2.ZERO
		main_area.size = size
		var h: float = roundf(size.y * sheet_fraction)
		side_panel.visible = _phone_side_open
		side_panel.position = Vector2(0, size.y - h)
		side_panel.size = Vector2(size.x, h)
		return
	side_panel.theme_type_variation = TTokens.SIDEBAR
	var drawer: bool = drawer_on_mobile and OS.has_feature("mobile")
	if drawer != is_drawer:
		is_drawer = drawer
		_drawer_open = false
	if is_drawer:
		main_area.position = Vector2.ZERO
		main_area.size = size
		var dw: float = minf(float(side_width), size.x * 0.5)
		side_panel.visible = _drawer_open
		side_panel.position = Vector2(size.x - dw, 0)
		side_panel.size = Vector2(dw, size.y)
		return
	side_panel.visible = side_open
	var w: float = float(side_width) if side_open else 0.0
	main_area.position = Vector2.ZERO
	main_area.size = Vector2(size.x - w, size.y)
	side_panel.position = Vector2(size.x - w, 0)
	side_panel.size = Vector2(w, size.y)
