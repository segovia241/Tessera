class_name TOptionRowChoice
extends TOptionRow
## An option with a few named values: the current one between a previous and a next button. Left
## and right, the buttons and interact go through the values, around the ends.

## Goes to the previous value.
@export var previous_button: BaseButton
## Goes to the next value.
@export var next_button: BaseButton
## Shows the current value.
@export var value_label: Label


func _ready() -> void:
	if previous_button != null:
		previous_button.pressed.connect(adjust.bind(-1))
	if next_button != null:
		next_button.pressed.connect(adjust.bind(1))


func adjust(direction: int) -> void:
	if option == null:
		return
	var list: Array[TSettings.Choice] = option.choice_list()
	if list.is_empty():
		return
	var index: int = option.choice_index(current())
	var next: int = posmod(index + direction, list.size()) if index >= 0 else 0
	TSettings.set_value(option.key, list[next].value)


func _refresh() -> void:
	if option == null or value_label == null:
		return
	var list: Array[TSettings.Choice] = option.choice_list()
	var index: int = option.choice_index(current())
	value_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	value_label.text = list[index].text() if index >= 0 else str(current())
