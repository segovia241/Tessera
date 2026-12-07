class_name TBw2ChallengeConfirm
extends Control
## The question the New Game rules screen asks before the game begins (`TBw2ChallengeScreen.confirm`):
## a text with the mode and the rules chosen, and two answers, each a button with a look while the
## cursor is on it. The screen moves the cursor and answers. A mouse over a button puts the cursor
## there; a touch or a click on the button the cursor is on emits `answered`, on the other one moves
## the cursor there first (`cursor_moved`), so a finger taps twice. The design is the dialog's scene.

signal answered(begin: bool)
signal cursor_moved

## Shows the mode chosen: the screen writes its name there.
@export var mode_label: Label
## Shows the rules chosen: the screen writes its summary there.
@export var summary_label: Label
@export var yes_button: BaseButton
@export var no_button: BaseButton
## Shown while the cursor is on each answer.
@export var yes_mark: CanvasItem
@export var no_mark: CanvasItem

## True while the cursor is on the answer that begins the game.
var on_yes: bool = false


func _ready() -> void:
	if yes_button != null and not yes_button.pressed.is_connected(_on_yes):
		yes_button.pressed.connect(_on_yes)
	if no_button != null and not no_button.pressed.is_connected(_on_no):
		no_button.pressed.connect(_on_no)
	if yes_button != null and not yes_button.gui_input.is_connected(_on_yes_input):
		yes_button.gui_input.connect(_on_yes_input)
	if no_button != null and not no_button.gui_input.is_connected(_on_no_input):
		no_button.gui_input.connect(_on_no_input)


func show_choice(mode_text: String, summary_text: String) -> void:
	if mode_label != null:
		mode_label.text = mode_text
	if summary_label != null:
		summary_label.text = summary_text


## Puts the cursor on the answer that begins the game (true) or the one that goes back.
func set_cursor(yes: bool) -> void:
	on_yes = yes
	if yes_mark != null:
		yes_mark.visible = yes
	if no_mark != null:
		no_mark.visible = not yes


func _on_yes() -> void:
	_point(true, true)


func _on_no() -> void:
	_point(false, true)


func _on_yes_input(event: InputEvent) -> void:
	if TBw2Pointer.is_hover(event):
		_point(true, false)


func _on_no_input(event: InputEvent) -> void:
	if TBw2Pointer.is_hover(event):
		_point(false, false)


## A pointer on an answer: moves the cursor there, or answers when it is already there and `press`.
func _point(yes: bool, press: bool) -> void:
	if on_yes != yes:
		set_cursor(yes)
		cursor_moved.emit()
	elif press:
		answered.emit(yes)
