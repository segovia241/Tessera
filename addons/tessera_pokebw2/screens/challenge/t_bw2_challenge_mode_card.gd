class_name TBw2ChallengeModeCard
extends Control
## One mode of the New Game rules screen's first step (`TBw2ChallengeScreen.mode_cards`): the mode's
## name and text, a look while the cursor is on it (`selected_mark`) and one while it is not
## (`normal_mark`). A touch or a click on `button` emits `chosen`; a mouse moving over it emits
## `hovered`. The design is the card's scene.

signal chosen(card: TBw2ChallengeModeCard)
signal hovered(card: TBw2ChallengeModeCard)

@export var title_labels: Array[Label] = []
@export var description_label: Label
@export var selected_mark: CanvasItem
@export var normal_mark: CanvasItem
## Covers the card so it can be touched. Optional.
@export var button: BaseButton

var mode: TBw2ChallengeMode = null


func _ready() -> void:
	if button != null and not button.pressed.is_connected(_on_pressed):
		button.pressed.connect(_on_pressed)
	if button != null and not button.gui_input.is_connected(_on_button_input):
		button.gui_input.connect(_on_button_input)


func show_mode(value: TBw2ChallengeMode) -> void:
	mode = value
	for label: Label in title_labels:
		if label != null:
			label.text = value.title_key if value != null else ""
	if description_label != null:
		description_label.text = value.description_key if value != null else ""


func set_selected(value: bool) -> void:
	if selected_mark != null:
		selected_mark.visible = value
	if normal_mark != null:
		normal_mark.visible = not value


func _on_pressed() -> void:
	chosen.emit(self)


func _on_button_input(event: InputEvent) -> void:
	if TBw2Pointer.is_hover(event):
		hovered.emit(self)
