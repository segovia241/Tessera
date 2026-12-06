class_name TBattleMoveMenu
extends Control
## The four moves of one active Pokémon with their type and PP, and a toggle for each mechanic the
## request allows (Mega Evolution, Z-Move, Dynamax, Terastallization). Only one mechanic can be on;
## with Z-Move or Dynamax on, the buttons show the Z-Moves or Max Moves. `move_chosen` gives the
## move index (0-based) and the Showdown flag of the mechanic ("" when none). Type and category come
## from the battle dex, else `data`; with an `effect_target` (the lone foe of a single battle) each
## button says how well its move works on it.

signal move_chosen(index: int, mechanic: String)
signal back_pressed

const MEGA: String = "mega"
const MEGA_X: String = "megax"
const MEGA_Y: String = "megay"
const ULTRA: String = "ultra"
const ZMOVE: String = "zmove"
const DYNAMAX: String = "dynamax"
const TERASTALLIZE: String = "terastallize"

@export var move_buttons: Array[TBattleMoveButton] = []
@export var mega_toggle: Button
@export var z_toggle: Button
@export var dynamax_toggle: Button
@export var tera_toggle: Button
@export var back_button: Button
## The details of the focused move: its type's sprite (its icon when it has no sprite), its
## category's icon and its accuracy.
@export var type_icon: TextureRect
@export var category_icon: TextureRect
@export var accuracy_label: Label
## What `accuracy_label` says (`{value}` replaced; `accuracy_none` for a move that never misses).
@export var accuracy_text: String = "BATTLE_MOVE_ACCURACY"
@export var accuracy_none: String = "-"
## The focused move's type in words, in its colour, and one line with its category, power and
## accuracy ("Special / 90 BP / Acc. 100").
@export var type_name_label: Label
@export var info_label: Label
@export var info_joiner: String = " / "
@export var category_icon_dir: String = "res://addons/tessera_pokebw2/art/bw2/ui/summary/categories/"
@export var data: TBattleData
@export var style: TBattleStyle
## Type colours, before `style`'s.
@export var types: TTypeSet

var active: TBattleRequest.ActiveSlot = null
var effect_target: TBattleState.Mon = null
var _mega_flag: String = MEGA
## The toggles of the mechanics the Pokémon can use now; only one of them is on screen.
var _available: Array[Button] = []


func _ready() -> void:
	for i: int in move_buttons.size():
		move_buttons[i].pressed.connect(_on_move.bind(i))
		move_buttons[i].focus_entered.connect(_show_details.bind(i))
	for label: Label in [accuracy_label, type_name_label, info_label]:
		if label != null:
			label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for toggle: Button in _toggles():
		toggle.toggle_mode = true
		toggle.toggled.connect(_on_toggled.bind(toggle))
	if back_button != null:
		back_button.pressed.connect(back_pressed.emit)
		var cursor: CanvasItem = back_button.get_node_or_null(^"Cursor") as CanvasItem
		if cursor != null:
			back_button.focus_entered.connect(cursor.show)
			back_button.focus_exited.connect(cursor.hide)
	if tera_toggle != null:
		tera_toggle.text = tr(StringName(tera_toggle.text))
		tera_toggle.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED


## `blocked` lists mechanics another Pokémon of this side already uses this turn.
func open(slot: TBattleRequest.ActiveSlot, blocked: PackedStringArray, keep_mechanic: String = "") -> void:
	active = slot
	visible = true
	_available.clear()
	_mega_flag = MEGA
	if slot.can_mega_evolve_x:
		_mega_flag = MEGA_X
	elif slot.can_mega_evolve_y:
		_mega_flag = MEGA_Y
	elif slot.can_ultra_burst and not slot.can_mega_evolve:
		_mega_flag = ULTRA
	var can_mega: bool = slot.can_mega_evolve or slot.can_mega_evolve_x or slot.can_mega_evolve_y or slot.can_ultra_burst
	_show_toggle(mega_toggle, can_mega and not blocked.has(MEGA))
	if mega_toggle != null:
		mega_toggle.text = _mega_text(_mega_flag)
	_show_toggle(z_toggle, slot.can_z_move() and not blocked.has(ZMOVE))
	_show_toggle(dynamax_toggle, slot.can_dynamax and not blocked.has(DYNAMAX))
	_show_toggle(tera_toggle, slot.can_terastallize_now() and not blocked.has(TERASTALLIZE))
	if tera_toggle != null and slot.can_terastallize_now():
		tera_toggle.text = tr(&"BATTLE_MECH_TERA").format({"type": tr(StringName("BATTLE_TYPE_" + slot.can_terastallize.to_upper()))})
	var keep: Button = _toggle_for(keep_mechanic)
	if keep != null and _available.has(keep):
		keep.set_pressed_no_signal(true)
	_show_one(keep if keep != null and _available.has(keep) else null)
	_refresh()
	var first: Button = _first_enabled()
	if first != null:
		first.grab_focus()
	elif back_button != null:
		back_button.grab_focus()


func close() -> void:
	visible = false


func mechanic() -> String:
	if mega_toggle != null and mega_toggle.visible and mega_toggle.button_pressed:
		return _mega_flag
	if z_toggle != null and z_toggle.visible and z_toggle.button_pressed:
		return ZMOVE
	if dynamax_toggle != null and dynamax_toggle.visible and dynamax_toggle.button_pressed:
		return DYNAMAX
	if tera_toggle != null and tera_toggle.visible and tera_toggle.button_pressed:
		return TERASTALLIZE
	return ""


func set_mechanic(flag: String) -> void:
	for toggle: Button in _toggles():
		toggle.set_pressed_no_signal(false)
	var on: Button = _toggle_for(flag)
	if on != null and _available.has(on):
		on.set_pressed_no_signal(true)
		_show_one(on)
	_refresh()


## Moves the buttons show now: the Z-Moves or Max Moves when that mechanic is on (or the Pokémon is
## already Dynamaxed), else the regular ones. Entries may be null (a move with no Z-Move).
func shown_moves() -> Array[TBattleRequest.MoveOption]:
	var result: Array[TBattleRequest.MoveOption] = []
	if active == null:
		return result
	var flag: String = mechanic()
	if flag == ZMOVE:
		for i: int in active.moves.size():
			result.append(active.z_moves[i] if i < active.z_moves.size() else null)
		return result
	if (flag == DYNAMAX or (not active.can_dynamax and not active.max_moves.is_empty())) and active.max_moves.size() == active.moves.size():
		result.append_array(active.max_moves)
		return result
	result.append_array(active.moves)
	return result


func target_of(index: int) -> String:
	var moves: Array[TBattleRequest.MoveOption] = shown_moves()
	if index < moves.size() and moves[index] != null and not moves[index].target.is_empty():
		return moves[index].target
	return active.moves[index].target if active != null and index < active.moves.size() else ""


func _refresh() -> void:
	var moves: Array[TBattleRequest.MoveOption] = shown_moves()
	for i: int in move_buttons.size():
		var button: TBattleMoveButton = move_buttons[i]
		if active == null or i >= active.moves.size():
			button.show_empty()
			continue
		var base: TBattleRequest.MoveOption = active.moves[i]
		var shown: TBattleRequest.MoveOption = moves[i] if i < moves.size() else null
		var entry: BattleMove = BattleDex.get_move(base.id)
		var type_name: String = entry.get_type_name() if entry != null else (data.move_type(base.id) if data != null else "")
		var category: String = entry.category.to_lower() if entry != null else ""
		var color: Color = types.color(type_name) if types != null else (style.type_color(type_name) if style != null else Color.WHITE)
		var enabled: bool = not base.disabled and shown != null
		var label: String = TPokemonText.move_label(base.name)
		if shown != null:
			label = TPokemonText.move_label(data.move_name(TBattleSpriteProvider.to_id(shown.name), shown.name) if data != null else shown.name)
		button.show_move(label, type_name, color, base.pp, base.max_pp, enabled, category)
		button.accuracy = entry.accuracy if entry != null and not entry.always_hits else 0
		button.power = entry.base_power if entry != null else 0
		button.set_effect(TBattleTargetMenu.effect_text(type_name, category, effect_target))
	var focused: int = move_buttons.find(get_viewport().gui_get_focus_owner() as TBattleMoveButton) if is_inside_tree() else -1
	_show_details(maxi(focused, 0))


func _show_details(index: int) -> void:
	var button: TBattleMoveButton = move_buttons[index] if index < move_buttons.size() else null
	var known: bool = button != null and button.max_pp > 0
	if accuracy_label != null:
		var value: String = str(button.accuracy) if known and button.accuracy > 0 else accuracy_none
		accuracy_label.text = tr(accuracy_text).format({"value": value})
	if type_name_label != null:
		type_name_label.text = tr(StringName("BATTLE_TYPE_" + button.type_name.to_upper())) if known and not button.type_name.is_empty() else ""
		if types != null and known:
			type_name_label.add_theme_color_override(&"font_color", types.color(button.type_name))
	if info_label != null:
		var parts: PackedStringArray = PackedStringArray()
		if known and not button.category.is_empty():
			parts.append(TPokemonText.category_name(button.category))
			if button.power > 0:
				parts.append(tr(&"BATTLE_MOVE_POWER").format({"value": button.power}))
			parts.append(tr(accuracy_text).format({"value": button.accuracy}) if button.accuracy > 0 else tr(&"BATTLE_MOVE_NEVER_MISSES"))
		info_label.text = info_joiner.join(parts)
	if type_icon != null:
		var sprite: Texture2D = types.sprite(button.type_name) if known and types != null else null
		type_icon.texture = sprite if sprite != null or not known or types == null else types.icon(button.type_name)
	if category_icon != null:
		var path: String = category_icon_dir.path_join(button.category.to_lower() + ".png") if known else ""
		category_icon.texture = load(path) as Texture2D if known and not button.category.is_empty() and ResourceLoader.exists(path) else null


func _on_move(index: int) -> void:
	move_chosen.emit(index, mechanic())


func _on_toggled(on: bool, toggle: Button) -> void:
	if on:
		for other: Button in _toggles():
			if other != toggle:
				other.set_pressed_no_signal(false)
	elif _available.size() > 1:
		var next: Button = _available[(_available.find(toggle) + 1) % _available.size()]
		var focused: bool = toggle.has_focus()
		_show_one(next)
		if focused:
			next.grab_focus()
	_refresh()


## Leaves one mechanic's toggle on screen: `toggle`, or the first the Pokémon can use. With several
## to choose from, turning the shown one off brings the next.
func _show_one(toggle: Button) -> void:
	var shown: Button = toggle if toggle != null else (_available[0] if not _available.is_empty() else null)
	for other: Button in _toggles():
		other.visible = other == shown


func _show_toggle(toggle: Button, on: bool) -> void:
	if toggle == null:
		return
	toggle.visible = on
	toggle.set_pressed_no_signal(false)
	if on:
		_available.append(toggle)


func _toggle_for(flag: String) -> Button:
	match flag:
		MEGA, MEGA_X, MEGA_Y, ULTRA:
			return mega_toggle
		ZMOVE:
			return z_toggle
		DYNAMAX:
			return dynamax_toggle
		TERASTALLIZE:
			return tera_toggle
	return null


func _toggles() -> Array[Button]:
	var result: Array[Button] = []
	for toggle: Button in [mega_toggle, z_toggle, dynamax_toggle, tera_toggle]:
		if toggle != null:
			result.append(toggle)
	return result


func _first_enabled() -> Button:
	for button: TBattleMoveButton in move_buttons:
		if button.visible and not button.disabled:
			return button
	return null


static func _mega_text(flag: String) -> String:
	match flag:
		MEGA_X:
			return "BATTLE_MECH_MEGA_X"
		MEGA_Y:
			return "BATTLE_MECH_MEGA_Y"
		ULTRA:
			return "BATTLE_MECH_ULTRA_BURST"
	return "BATTLE_MECH_MEGA"


static func blocked_key(flag: String) -> String:
	match flag:
		MEGA_X, MEGA_Y, ULTRA:
			return MEGA
	return flag
