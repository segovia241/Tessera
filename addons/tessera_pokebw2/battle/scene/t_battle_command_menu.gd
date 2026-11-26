class_name TBattleCommandMenu
extends Control
## Fight / Bag / Pokémon / Run. Run asks once more before forfeiting (its text turns into
## `run_confirm_text`). `back_button` shows when the player can go back to the previous Pokémon's
## choice (doubles).

signal fight_pressed
signal bag_pressed
signal party_pressed
signal run_pressed
signal back_pressed

@export var fight_button: Button
@export var bag_button: Button
@export var party_button: Button
@export var run_button: Button
@export var back_button: Button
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


func open(can_switch: bool, can_run: bool, can_back: bool, allow_bag: bool) -> void:
	visible = true
	_disarm()
	if party_button != null:
		party_button.disabled = not can_switch
	if run_button != null:
		run_button.disabled = not can_run
	if bag_button != null:
		bag_button.disabled = not allow_bag
	if back_button != null:
		back_button.visible = can_back
	if fight_button != null:
		fight_button.grab_focus()


func close() -> void:
	visible = false
	_disarm()


func is_run_armed() -> bool:
	return _run_armed


func _on_run() -> void:
	if confirm_run and not _run_armed:
		_run_armed = true
		run_button.text = run_confirm_text
		return
	_disarm()
	run_pressed.emit()


func _disarm() -> void:
	_run_armed = false
	if run_button != null:
		run_button.text = run_text


func _connect(button: Button, callable: Callable) -> void:
	if button != null:
		button.pressed.connect(callable)
