class_name TBw2OptionChoice
extends Control
## One value of an option on the Black 2 / White 2 options screen, where every value of an option
## is shown side by side and the current one is framed.

signal chosen

## Shows the value's name.
@export var label: Label
## Shown only while this is the option's current value.
@export var chosen_frame: CanvasItem
## Pressed to pick this value (usually covers the whole part).
@export var button: BaseButton
## Text colour of the current value.
@export var chosen_color: Color = Color(1.0, 1.0, 1.0)
## Text colour of the other values.
@export var other_color: Color = Color(0.55, 0.6, 0.6)

var is_chosen: bool = false


func _ready() -> void:
	if button != null:
		button.pressed.connect(chosen.emit)
	set_chosen(is_chosen)


## Shows a text that is already translated.
func set_text(text: String) -> void:
	if label != null:
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		label.text = text


func set_chosen(on: bool) -> void:
	is_chosen = on
	if chosen_frame != null:
		chosen_frame.visible = on
	if label != null:
		label.add_theme_color_override(&"font_color", chosen_color if on else other_color)
