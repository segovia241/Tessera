class_name TBattleTargetMenu
extends Control
## Target selection in doubles: one button per slot, the far side's on top. `target_chosen` gives
## the Showdown target number (foes 1, 2; own side -1, -2). Each button is a card whose optional
## children show the Pokémon: `Icon` (its menu icon, from the provider given to `open`), `Gender`,
## `LevelRow/Level`, `HpBar`, `Name`, `Effect` (how well the chosen move works on it, from the battle dex's type chart; empty
## for status moves) and `Cursor` (shown while the card has focus). Without `Name` the button's
## own text is the name.

signal target_chosen(target: int)
signal back_pressed

## A target type that lets every Pokémon on the field be chosen (to look at it, not to hit it).
const ANYONE: String = "anyone"

@export var far_buttons: Array[Button] = []
@export var near_buttons: Array[Button] = []
@export var back_button: Button
## The line that says what is being chosen; `open` writes `title_text`, `set_title` another one.
@export var title_label: Label
@export var title_text: String = "BATTLE_CHOOSE_TARGET"
@export var male_texture: Texture2D
@export var female_texture: Texture2D
## Picks the HP bar's colour of a card with an `HpBar`.
@export var style: TBattleStyle
## The status conditions' icons, drawn on the card's `StatusIcon`.
@export var status_icons: TPartyTextureSet

var _provider: TBattleSpriteProvider = null
var _order: Array[Button] = []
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
	if not near_buttons.is_empty():
		for child: Node in near_buttons[0].get_parent().get_children():
			if child is Button:
				_order.append(child as Button)


func open(state: TBattleState, foe_side: String, per_side: int, user_index: int, target_type: String,
		provider: TBattleSpriteProvider = null, move_type: String = "", move_category: String = "") -> void:
	visible = true
	set_title(title_text)
	_provider = provider
	_move_type = move_type
	_move_category = move_category.to_lower()
	_fill(far_buttons, state, foe_side, per_side, false, user_index, target_type)
	_fill(near_buttons, state, state.viewer, per_side, true, user_index, target_type)
	_arrange(per_side)
	var first: Button = _first_enabled(far_buttons)
	if first == null:
		first = _first_enabled(near_buttons)
	if first != null:
		first.grab_focus()


func close() -> void:
	visible = false


## With one Pokémon a side the two cards share a row, the player's on the left; with more, the
## cards keep the scene's order (the foes above, the player's below).
func _arrange(per_side: int) -> void:
	if _order.is_empty() or near_buttons.is_empty():
		return
	var holder: Node = near_buttons[0].get_parent()
	var cards: Array[Button] = []
	if per_side == 1:
		cards.append(near_buttons[0])
	for button: Button in _order:
		if not cards.has(button):
			cards.append(button)
	for i: int in cards.size():
		holder.move_child(cards[i], i)


## Says what is being chosen (a translation key or the text itself).
func set_title(text: String) -> void:
	if title_label != null:
		title_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		title_label.text = tr(text)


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
		button.modulate = Color(1, 1, 1, 0.5) if button.disabled else Color.WHITE
		var name_label: Label = button.find_child("Name", true, false) as Label
		button.text = "" if name_label != null else label
		if name_label != null:
			name_label.text = label
		var icon: TextureRect = button.find_child("Icon", true, false) as TextureRect
		if icon != null:
			icon.texture = _provider.icon_or_placeholder(mon.species, mon.shiny, mon.gender == "F") if mon != null and _provider != null else null
		var gender: TextureRect = button.find_child("Gender", true, false) as TextureRect
		if gender != null:
			gender.texture = _gender_texture(mon)
			gender.visible = gender.texture != null
		var level: Label = button.find_child("Level", true, false) as Label
		if level != null:
			level.text = str(mon.level) if mon != null else ""
		var hp_bar: ProgressBar = button.find_child("HpBar", true, false) as ProgressBar
		if hp_bar != null:
			var max_hp: int = maxi(mon.max_hp, 1) if mon != null else 1
			var hp: int = mon.hp if mon != null and not mon.fainted else 0
			hp_bar.max_value = float(max_hp)
			hp_bar.value = float(hp)
			if style != null:
				hp_bar.theme_type_variation = style.hp_variation(float(hp) / float(max_hp))
		var status_icon: TextureRect = button.find_child("StatusIcon", true, false) as TextureRect
		if status_icon != null:
			status_icon.visible = mon != null and status_icons != null and status_icons.has(mon.status)
			if status_icon.visible:
				status_icon.texture = status_icons.find(mon.status)
		var effect: Label = button.find_child("Effect", true, false) as Label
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
		ANYONE:
			return true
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
