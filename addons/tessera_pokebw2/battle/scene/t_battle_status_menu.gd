class_name TBattleStatusMenu
extends Control
## What is known of the Pokémon on the field, one at a time: icon, name, gender, level, HP (the
## numbers only for the player's own), types, the stage of each stat as marks in two blocks, and
## the ability and held item (the player's own, and a foe's once the battle has shown them). `effects_button` swaps the stats for
## the active effects (status, weather, terrain) and back; `next_button` (and left / right) goes to
## the next Pokémon (`previous_button`, optional, to the one before). `closed` is emitted when the
## player backs out.

signal closed

## The stats in the order of `stage_marks`, as Showdown names their stages.
const STATS: PackedStringArray = ["atk", "def", "spa", "spd", "spe", "accuracy", "evasion"]

@export var icon_rect: TextureRect
@export var name_label: Label
@export var gender_icon: TextureRect
@export var male_texture: Texture2D
@export var female_texture: Texture2D
@export var level_label: Label
@export var hp_bar: ProgressBar
@export var hp_text: Label
## The status condition's icon, by the HP.
@export var status_icon: TextureRect
@export var status_icons: TPartyTextureSet
@export var type_rects: Array[TextureRect] = []
@export var stage_marks: Array[TBattleStageMarks] = []
@export var ability_label: Label
@export var item_label: Label
## The two views `effects_button` swaps: the stat stages and the active effects.
@export var stats_view: Control
@export var effects_view: Control
@export var effects_label: Label
@export var effects_button: Button
@export var previous_button: Button
@export var next_button: Button
@export var back_button: Button
@export var types: TTypeSet
@export var style: TBattleStyle

var _mons: Array[TBattleState.Mon] = []
var _state: TBattleState = null
var _provider: TBattleSpriteProvider = null
var _index: int = 0
var _team: Array[TBattleRequest.TeamMember] = []


func _ready() -> void:
	for label: Label in [name_label, level_label, hp_text, effects_label, ability_label, item_label]:
		if label != null:
			label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	if previous_button != null:
		previous_button.pressed.connect(turn.bind(-1))
	if next_button != null:
		next_button.pressed.connect(turn.bind(1))
	if back_button != null:
		back_button.pressed.connect(closed.emit)
	if effects_button != null:
		effects_button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		effects_button.pressed.connect(toggle_effects)


## Shows `mons` (those on the field), starting with the one at `start`.
func open(mons: Array[TBattleState.Mon], state: TBattleState, provider: TBattleSpriteProvider, start: int = 0,
		team: Array[TBattleRequest.TeamMember] = []) -> void:
	_mons = mons
	_team = team
	_show_effects(false)
	_state = state
	_provider = provider
	visible = true
	for arrow: Button in [previous_button, next_button]:
		if arrow != null:
			arrow.visible = mons.size() > 1
	_show(clampi(start, 0, maxi(mons.size() - 1, 0)))
	if back_button != null:
		back_button.grab_focus()


func close() -> void:
	visible = false


## Swaps the stat stages for the active effects, or back.
func toggle_effects() -> void:
	_show_effects(effects_view != null and not effects_view.visible)


func _show_effects(on: bool) -> void:
	if effects_view != null:
		effects_view.visible = on
	if stats_view != null:
		stats_view.visible = not on
	if effects_button != null:
		effects_button.text = tr(&"BATTLE_INFO_STATS_SHORT") if on else tr(&"BATTLE_INFO_EFFECTS_SHORT")


## Goes `step` Pokémon forward (or back), around the list.
func turn(step: int) -> void:
	if _mons.size() > 1:
		_show(posmod(_index + step, _mons.size()))


func current() -> TBattleState.Mon:
	return _mons[_index] if _index < _mons.size() else null


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed(&"ui_left"):
		turn(-1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_right"):
		turn(1)
		get_viewport().set_input_as_handled()


func _show(index: int) -> void:
	_index = index
	var mon: TBattleState.Mon = current()
	if mon == null:
		return
	if icon_rect != null:
		icon_rect.texture = _provider.icon_or_placeholder(mon.species, mon.shiny, mon.gender == "F") if _provider != null else null
	if name_label != null:
		name_label.text = mon.name
	if gender_icon != null:
		gender_icon.texture = male_texture if mon.gender == "M" else (female_texture if mon.gender == "F" else null)
		gender_icon.visible = gender_icon.texture != null
	if level_label != null:
		level_label.text = str(mon.level)
	var hp: int = 0 if mon.fainted else mon.hp
	if hp_bar != null:
		hp_bar.max_value = float(maxi(mon.max_hp, 1))
		hp_bar.value = float(hp)
		if style != null:
			hp_bar.theme_type_variation = style.hp_variation(mon.hp_ratio())
	if hp_text != null:
		hp_text.visible = _state != null and _state.is_own(mon.side)
		hp_text.text = "%d/%d" % [hp, mon.max_hp]
	var status: String = "fnt" if mon.fainted else mon.status
	if status_icon != null:
		status_icon.visible = status_icons != null and status_icons.has(status)
		if status_icon.visible:
			status_icon.texture = status_icons.find(status)
	var type_names: PackedStringArray = type_names_of(mon)
	for i: int in type_rects.size():
		var shown: bool = i < type_names.size() and types != null
		type_rects[i].visible = shown
		if shown:
			var sprite: Texture2D = types.sprite(type_names[i])
			type_rects[i].texture = sprite if sprite != null else types.icon(type_names[i])
	for i: int in stage_marks.size():
		stage_marks[i].value = int(mon.boosts.get(STATS[i], 0)) if i < STATS.size() else 0
	if effects_label != null:
		effects_label.text = "\n".join(effects_of(mon))
	var member: TBattleRequest.TeamMember = _member_of(mon)
	var ability_id: String = member.ability if member != null and not member.ability.is_empty() else mon.ability
	var item_id: String = member.item if member != null else mon.item
	var item_seen: bool = member != null or mon.item_known
	if ability_label != null:
		var ability: BattleAbility = BattleDex.get_ability(ability_id) if not ability_id.is_empty() else null
		ability_label.text = ability.name if ability != null else (ability_id if not ability_id.is_empty() else tr(&"BATTLE_INFO_UNKNOWN"))
	if item_label != null:
		var item: BattleItem = BattleDex.get_item(item_id) if not item_id.is_empty() else null
		if item != null:
			item_label.text = item.name
		elif not item_id.is_empty():
			item_label.text = item_id
		else:
			item_label.text = tr(&"BATTLE_INFO_NO_ITEM") if item_seen else tr(&"BATTLE_INFO_UNKNOWN")


## The player's team member that is `mon` (its ability and item are known), or null for a foe.
func _member_of(mon: TBattleState.Mon) -> TBattleRequest.TeamMember:
	for member: TBattleRequest.TeamMember in _team:
		if TBattleState.key_of(member.ident) == mon.key:
			return member
	return null


## The types a Pokémon shows: its Tera type once Terastallized, else its species' types.
static func type_names_of(mon: TBattleState.Mon) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	if not mon.tera_type.is_empty():
		result.append(mon.tera_type)
		return result
	var species: BattleSpecies = BattleDex.get_species(mon.species)
	if species != null:
		for type: BattleType in species.types:
			result.append(type.name)
	return result


## The lines of the effects panel: the Pokémon's status, the weather and the terrain, or "None".
func effects_of(mon: TBattleState.Mon) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	if not mon.status.is_empty():
		lines.append(tr(&"BATTLE_INFO_STATUS").format({"status": tr(StringName("BATTLE_STATUS_SHORT_" + mon.status.to_upper()))}))
	if _state != null and not _state.weather.is_empty():
		var key: StringName = StringName("BATTLE_WEATHER_UPKEEP_" + TBattleSpriteProvider.to_id(_state.weather).to_upper())
		var text: String = tr(key)
		lines.append(text if text != String(key) else _state.weather)
	if _state != null and not _state.terrain.is_empty():
		lines.append(_state.terrain)
	if lines.is_empty():
		lines.append(tr(&"BATTLE_INFO_NONE"))
	return lines
