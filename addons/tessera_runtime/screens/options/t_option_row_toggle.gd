class_name TOptionRowToggle
extends TOptionRow
## An option that is on or off: a toggle button, flipped by a click or by interact, set by left
## (off) and right (on).

## The on/off button (a `CheckButton`, a `CheckBox` or any toggle button).
@export var toggle: BaseButton
## Shows the state in words.
@export var value_label: Label
## Text of `value_label` when the option is on.
@export var on_key: String = "OPTIONS_ON"
## Text of `value_label` when the option is off.
@export var off_key: String = "OPTIONS_OFF"


func _ready() -> void:
	if toggle != null:
		toggle.toggle_mode = true
		toggle.toggled.connect(_on_toggled)


func adjust(direction: int) -> void:
	if option != null:
		TSettings.set_value(option.key, direction > 0)


func activate() -> void:
	if option != null:
		TSettings.set_value(option.key, not bool(current()))


func _refresh() -> void:
	if option == null:
		return
	var on: bool = bool(current())
	if toggle != null:
		toggle.set_pressed_no_signal(on)
	if value_label != null:
		value_label.text = on_key if on else off_key


func _on_toggled(on: bool) -> void:
	if option != null:
		TSettings.set_value(option.key, on)
