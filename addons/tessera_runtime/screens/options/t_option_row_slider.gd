class_name TOptionRowSlider
extends TOptionRow
## An option with a range, such as a volume: a slider the pointer drags and left and right move by
## one step.

const PERCENT_KEY: StringName = &"OPTIONS_PERCENT"

## The slider. Its range and step come from the option.
@export var slider: Range
## Shows the value: a percentage for a 0 to 1 range, else the number.
@export var value_label: Label

var _dragging: bool = false


func _ready() -> void:
	if slider == null:
		return
	slider.value_changed.connect(_on_slider_changed)
	var draggable: Slider = slider as Slider
	if draggable != null:
		draggable.drag_started.connect(_on_drag_started)
		draggable.drag_ended.connect(_on_drag_ended)


func adjust(direction: int) -> void:
	if option == null:
		return
	var next: float = snappedf(float(current()) + option.step * direction, option.step)
	TSettings.set_value(option.key, clampf(next, option.min_value, option.max_value))


func activate() -> void:
	pass


func _refresh() -> void:
	if option == null:
		return
	var level: float = float(current())
	if slider != null:
		slider.min_value = option.min_value
		slider.max_value = option.max_value
		slider.step = option.step
		slider.set_value_no_signal(level)
	if value_label != null:
		value_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		value_label.text = value_text(level)


func value_text(level: float) -> String:
	if is_zero_approx(option.min_value) and is_equal_approx(option.max_value, 1.0):
		return tr(PERCENT_KEY).format({"value": roundi(level * 100.0)})
	return str(snappedf(level, option.step))


func _on_slider_changed(level: float) -> void:
	if option != null:
		TSettings.set_value(option.key, level, not _dragging)


func _on_drag_started() -> void:
	_dragging = true


func _on_drag_ended(_changed: bool) -> void:
	_dragging = false
	TSettings.save_user()
