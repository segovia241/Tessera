class_name TBw2ChallengeRow
extends Control
## One rule of the New Game rules screen (`TBw2ChallengeScreen`): its name, its value and the mark of
## the row under the cursor. The design is the row's scene; the screen instances it once per rule.
## The value has a label for each kind, styled in the scene: a switch on (`on_label`), a switch off
## (`off_label`) and any other value (`value_label`); the one that fits is shown, the others hidden.
## A kind without its label uses `value_label`. A touch or a click on `button` emits `chosen`; a mouse
## moving over it emits `hovered`.

signal chosen(row: TBw2ChallengeRow)
signal hovered(row: TBw2ChallengeRow)

@export var name_label: Label
@export var value_label: Label
@export var on_label: Label
@export var off_label: Label
## Shown while the cursor is on the row.
@export var selected_mark: CanvasItem
## Covers the row so it can be touched. Optional.
@export var button: BaseButton

var flag_name: StringName = &""


## `state`: 1 a switch on, 0 a switch off, -1 any other value.
func show_rule(rule_name: String, value: String, state: int = -1) -> void:
	if name_label != null:
		name_label.text = rule_name
	var shown: Label = value_label
	if state == 1 and on_label != null:
		shown = on_label
	elif state == 0 and off_label != null:
		shown = off_label
	for label: Label in [value_label, on_label, off_label]:
		if label != null:
			label.visible = label == shown
	if shown != null:
		shown.text = value


func set_selected(value: bool) -> void:
	if selected_mark != null:
		selected_mark.visible = value


## The value's text as shown (the visible value label's).
func shown_value() -> String:
	for label: Label in [on_label, off_label, value_label]:
		if label != null and label.visible:
			return label.text
	return ""


func _ready() -> void:
	if button != null and not button.pressed.is_connected(_on_pressed):
		button.pressed.connect(_on_pressed)
	if button != null and not button.gui_input.is_connected(_on_button_input):
		button.gui_input.connect(_on_button_input)


func _on_pressed() -> void:
	chosen.emit(self)


func _on_button_input(event: InputEvent) -> void:
	if TBw2Pointer.is_hover(event):
		hovered.emit(self)
