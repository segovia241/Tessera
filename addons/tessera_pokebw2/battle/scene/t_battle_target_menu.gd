class_name TBattleTargetMenu
extends Control
## Target selection in doubles: one button per slot, the far side's on top. `target_chosen` gives
## the Showdown target number (foes 1, 2; own side -1, -2). Each button is a card whose optional
## children show the Pokémon: `Icon` (its menu icon, from the provider given to `open`), `Gender`,
## `Name`, `Effect` (how well the chosen move works on it, from the battle dex's type chart; empty
## for status moves) and `Cursor` (shown while the card has focus). Without `Name` the button's
## own text is the name; the name is always its tooltip.

signal target_chosen(target: int)
signal back_pressed

@export var far_buttons: Array[Button] = []
@export var near_buttons: Array[Button] = []
@export var back_button: Button
@export var male_texture: Texture2D
@export var female_texture: Texture2D

var _provider: TBattleSpriteProvider = null
var _move_type: String = ""
var _move_category: String = ""


func _ready() -> void:
	for i: int in far_buttons.size():
		far_buttons[i].pressed.connect(target_chosen.emit.bind(i + 1))
		far_buttons[i].text = tr(StringName(far_buttons[i].text))
		far_buttons[i].auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for i: int in near_buttons.size():
		near_buttons[i].pressed.connect(target_chosen.emit.bind(-(i + 1)))
		near_buttons[i].text = tr(StringName(near_buttons[i].text))
		near_buttons[i].auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var with_cursor: Array[Button] = far_buttons + near_buttons
	if back_button != null:
		with_cursor.append(back_button)
	for button: Button in with_cursor:
		var cursor: CanvasItem = button.get_node_or_null(^"Cursor") as CanvasItem
		if cursor != null:
			button.focus_entered.connect(cursor.show)
			button.focus_exited.connect(cursor.hide)
	if back_button != null:
		back_button.pressed.connect(back_pressed.emit)


func open(state: TBattleState, foe_side: String, per_side: int, user_index: int, target_type: String,
		provider: TBattleSpriteProvider = null, move_type: String = "", move_category: String = "") -> void:
	visible = true
	_provider = provider
	_move_type = move_type
	_move_category = move_category.to_lower()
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
		button.disabled = not alive or not allows(target_type, near, i, user_index)
		var label: String = mon.name if mon != null else "-"
		button.tooltip_text = label
		button.modulate = Color(1, 1, 1, 0.5) if button.disabled else Color.WHITE
		var name_label: Label = button.get_node_or_null(^"Name") as Label
		button.text = "" if name_label != null else label
		if name_label != null:
			name_label.text = label
		var icon: TextureRect = button.get_node_or_null(^"Icon") as TextureRect
		if icon != null:
			icon.texture = _provider.icon_or_placeholder(mon.species, mon.shiny, mon.gender == "F") if mon != null and _provider != null else null
		var gender: TextureRect = button.get_node_or_null(^"Gender") as TextureRect
		if gender != null:
			gender.texture = _gender_texture(mon)
		var effect: Label = button.get_node_or_null(^"Effect") as Label
		if effect != null:
			effect.text = effect_text(_move_type, _move_category, mon)


func _gender_texture(mon: TBattleState.Mon) -> Texture2D:
	if mon == null:
		return null
	match mon.gender:
		"M":
			return male_texture
		"F":
			return female_texture
	return null


## How a move of `move_type` works on `mon` ("" for status moves or an unknown type or species).
static func effect_text(move_type: String, move_category: String, mon: TBattleState.Mon) -> String:
	if mon == null or move_type.is_empty() or move_category == "status":
		return ""
	var species: BattleSpecies = BattleDex.get_species(mon.species)
	if species == null or species.types.is_empty():
		return ""
	if not BattleType.get_immunity(move_type, species.types):
		return TranslationServer.translate(&"BATTLE_EFFECT_NONE")
	var effectiveness: int = BattleType.get_effectiveness(move_type, species.types)
	if effectiveness > 0:
		return TranslationServer.translate(&"BATTLE_EFFECT_SUPER")
	if effectiveness < 0:
		return TranslationServer.translate(&"BATTLE_EFFECT_WEAK")
	return TranslationServer.translate(&"BATTLE_EFFECT_NORMAL")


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
