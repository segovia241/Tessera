class_name TSegmented
extends PanelContainer
## Segmented control: a row of mutually exclusive options in a pill-shaped track. Also used as a
## compact tab bar.

signal selected_changed(index: int)

## Labels of the options, left to right.
@export var options: PackedStringArray = PackedStringArray(): set = set_options
## Index of the chosen option.
@export var selected: int = 0: set = set_selected
## Makes every option share the available width.
@export var expand: bool = true: set = set_expand
## Leaves the height to the theme (the dense theme's tabs) instead of the touch height.
@export var compact: bool = false: set = set_compact
## Lets the options go on to a second line when they do not fit in the width (a picker with long or
## many names on a phone), instead of widening whatever holds the control.
@export var wrap_options: bool = false: set = set_wrap_options

var buttons: Array[Button] = []
var _row: Container
var _group: ButtonGroup


func _init() -> void:
	theme_type_variation = TTokens.SEGMENTED_BAR
	_row = TUi.hbox(2)
	add_child(_row)
	_group = ButtonGroup.new()


func set_options(value: PackedStringArray) -> void:
	options = value
	for b: Button in buttons:
		b.queue_free()
	buttons.clear()
	for i: int in value.size():
		var b: Button = Button.new()
		b.text = value[i]
		b.theme_type_variation = TTokens.SEGMENT_BUTTON
		b.toggle_mode = true
		b.button_group = _group
		b.custom_minimum_size.y = 0 if compact else TTokens.TOUCH_MIN - 6
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL if expand else Control.SIZE_FILL
		b.button_pressed = i == selected
		b.pressed.connect(_on_pressed.bind(i))
		_row.add_child(b)
		buttons.append(b)


func set_selected(value: int) -> void:
	selected = clampi(value, 0, maxi(0, options.size() - 1))
	for i: int in buttons.size():
		buttons[i].set_pressed_no_signal(i == selected)


func set_wrap_options(value: bool) -> void:
	if value == wrap_options and _row != null:
		return
	wrap_options = value
	var row: Container = null
	if value:
		var flow: HFlowContainer = HFlowContainer.new()
		flow.add_theme_constant_override(&"h_separation", 2)
		flow.add_theme_constant_override(&"v_separation", 2)
		row = flow
	else:
		row = TUi.hbox(2)
	if _row != null:
		for b: Button in buttons:
			_row.remove_child(b)
			row.add_child(b)
		_row.queue_free()
	_row = row
	add_child(_row)


func set_compact(value: bool) -> void:
	compact = value
	for b: Button in buttons:
		b.custom_minimum_size.y = 0 if value else TTokens.TOUCH_MIN - 6


func set_expand(value: bool) -> void:
	expand = value
	for b: Button in buttons:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL if value else Control.SIZE_FILL


func _on_pressed(index: int) -> void:
	if index == selected:
		return
	selected = index
	selected_changed.emit(index)
