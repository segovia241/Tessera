class_name TBattleTargetMenu
extends Control
## Target selection in doubles: one button per slot, the far side's on top. `target_chosen` gives
## the Showdown target number (foes 1, 2; own side -1, -2).

signal target_chosen(target: int)
signal back_pressed

@export var far_buttons: Array[Button] = []
@export var near_buttons: Array[Button] = []
@export var back_button: Button


func _ready() -> void:
	for i: int in far_buttons.size():
		far_buttons[i].pressed.connect(target_chosen.emit.bind(i + 1))
		far_buttons[i].text = tr(StringName(far_buttons[i].text))
		far_buttons[i].auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for i: int in near_buttons.size():
		near_buttons[i].pressed.connect(target_chosen.emit.bind(-(i + 1)))
		near_buttons[i].text = tr(StringName(near_buttons[i].text))
		near_buttons[i].auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	if back_button != null:
		back_button.pressed.connect(back_pressed.emit)


func open(state: TBattleState, foe_side: String, per_side: int, user_index: int, target_type: String) -> void:
	visible = true
	_fill(far_buttons, state, foe_side, per_side, false, user_index, target_type)
	_fill(near_buttons, state, state.viewer, per_side, true, user_index, target_type)
	var first: Button = _first_enabled(far_buttons)
	if first == null:
		first = _first_enabled(near_buttons)
	if first != null:
		first.grab_focus()


func close() -> void:
	visible = false


func _first_enabled(buttons: Array[Button]) -> Button:
	for button: Button in buttons:
		if button.visible and not button.disabled:
			return button
	return null


func _fill(buttons: Array[Button], state: TBattleState, side: String, per_side: int, near: bool, user_index: int, target_type: String) -> void:
	for i: int in buttons.size():
		var button: Button = buttons[i]
		button.visible = i < per_side
		var mon: TBattleState.Mon = state.mon_at(side + char(97 + i))
		var alive: bool = mon != null and not mon.fainted
		button.text = mon.name if mon != null else "-"
		button.disabled = not alive or not allows(target_type, near, i, user_index)


static func allows(target_type: String, near: bool, index: int, user_index: int) -> bool:
	match target_type:
		"adjacentFoe":
			return not near
		"adjacentAlly":
			return near and index != user_index
		"adjacentAllyOrSelf":
			return near
	return not (near and index == user_index)


static func needs_target(target_type: String, per_side: int) -> bool:
	if per_side < 2:
		return false
	return target_type in ["normal", "any", "adjacentAlly", "adjacentFoe", "adjacentAllyOrSelf"]
