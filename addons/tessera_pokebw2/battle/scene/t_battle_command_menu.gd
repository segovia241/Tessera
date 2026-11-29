class_name TBattleCommandMenu
extends Control
## Fight / Bag / Pokémon / Run. Each button's label is its child Label `Caption` (greyed with the
## button) or, without one, its own text; a child `Cursor` shows while the button has focus. Run asks
## once more before forfeiting (its caption turns into `run_confirm_text`). `back_button` shows when
## the player can go back to the previous Pokémon's choice (doubles).

signal fight_pressed
signal bag_pressed
signal party_pressed
signal run_pressed
signal back_pressed
## The player asked for the status screen.
signal info_pressed

const DISABLED_CAPTION: Color = Color(0.55, 0.55, 0.55, 1.0)
const DISABLED_PLATE: Color = Color(1.0, 1.0, 1.0, 0.5)

@export var fight_button: Button
@export var bag_button: Button
@export var party_button: Button
@export var run_button: Button
@export var back_button: Button
@export var info_button: Button
## Where "What will … do?" is written (BBCode), next to the row.
@export var prompt_label: RichTextLabel
@export var run_text: String = "BATTLE_COMMAND_RUN"
@export var run_confirm_text: String = "BATTLE_COMMAND_RUN_CONFIRM"
## Run asks once more before acting (a forfeit); off, it acts at once (running from a wild Pokémon).
@export var confirm_run: bool = true

var _run_armed: bool = false


func _ready() -> void:
	_connect(fight_button, fight_pressed.emit)
	_connect(bag_button, bag_pressed.emit)
	_connect(party_button, party_pressed.emit)
	_connect(back_button, back_pressed.emit)
	_connect(run_button, _on_run)
	_connect(info_button, info_pressed.emit)
	for button: Button in [fight_button, bag_button, party_button, run_button, back_button]:
		var cursor: CanvasItem = button.get_node_or_null(^"Cursor") as CanvasItem if button != null else null
		if cursor != null:
			button.focus_entered.connect(cursor.show)
			button.focus_exited.connect(cursor.hide)


func open(can_switch: bool, can_run: bool, can_back: bool, allow_bag: bool) -> void:
	visible = true
	_disarm()
	if party_button != null:
		party_button.disabled = not can_switch
	if run_button != null:
		run_button.disabled = not can_run
	if bag_button != null:
		bag_button.disabled = not allow_bag
	for button: Button in [fight_button, bag_button, party_button, run_button]:
		var label: Label = caption(button)
		if label != null:
			label.modulate = DISABLED_CAPTION if button.disabled else Color.WHITE
		if button != null:
			button.modulate = DISABLED_PLATE if button.disabled else Color.WHITE
	if back_button != null:
		back_button.visible = can_back
	if fight_button != null:
		fight_button.grab_focus()


## Writes the question next to the row; `text` is BBCode (the Pokémon's name coloured).
func set_prompt(text: String) -> void:
	if prompt_label != null:
		prompt_label.text = text


func close() -> void:
	visible = false
	_disarm()


func is_run_armed() -> bool:
	return _run_armed


func _on_run() -> void:
	if confirm_run and not _run_armed:
		_run_armed = true
		_set_caption(run_button, run_confirm_text)
		return
	_disarm()
	run_pressed.emit()


func _disarm() -> void:
	_run_armed = false
	if run_button != null:
		_set_caption(run_button, run_text)


func _connect(button: Button, callable: Callable) -> void:
	if button != null:
		button.pressed.connect(callable)


## The label written on `button` (its child `Caption`), or null.
static func caption(button: Button) -> Label:
	return button.get_node_or_null(^"Caption") as Label if button != null else null


func _set_caption(button: Button, text: String) -> void:
	var label: Label = caption(button)
	if label != null:
		label.text = text
	elif button != null:
		button.text = text
