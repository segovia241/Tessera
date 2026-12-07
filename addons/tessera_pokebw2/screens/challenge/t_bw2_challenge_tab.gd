class_name TBw2ChallengeTab
extends Control
## One tab of the New Game rules screen (`TBw2ChallengeScreen`): a flag section's name, drawn as the
## scene says when it is the current tab (`selected_mark`) and when it is not (`normal_mark`). A touch or
## a click on `button` emits `chosen`.

signal chosen(tab: TBw2ChallengeTab)

## Every label that shows the section's name (the one of each look).
@export var name_labels: Array[Label] = []
@export var selected_mark: CanvasItem
@export var normal_mark: CanvasItem
## Covers the tab so it can be touched. Optional.
@export var button: BaseButton


func show_section(text: String) -> void:
	for label: Label in name_labels:
		if label != null:
			label.text = text


func set_selected(value: bool) -> void:
	if selected_mark != null:
		selected_mark.visible = value
	if normal_mark != null:
		normal_mark.visible = not value


func _ready() -> void:
	if button != null and not button.pressed.is_connected(_on_pressed):
		button.pressed.connect(_on_pressed)


func _on_pressed() -> void:
	chosen.emit(self)
