class_name TBattlePartyMenu
extends Control
## The team: switching, forced switches after a faint and choosing leads at team preview.
## `member_chosen` gives the 1-based team position Showdown uses ("switch 3", "team 312"). A
## partner's Pokémon (two players sharing a side) is shown, tagged and never choosable.
## When switching (SWITCH and FORCED), touching a Pokémon opens its options in a column at the
## bottom right, the team still in view, the Pokémon still drawn as chosen: HEAL first, then SHIFT
## switches it in (when it cannot, the reason shows in the band:
## in battle, cannot battle, already chosen), SUMMARY and CHECK MOVES ask for the summary screen
## on its stats or moves page (`summary_requested`, offered when `summary_available` says someone
## answers) and HEAL asks for the medicine to use on it (`heal_requested`, when switching by
## choice and `heal_available` says someone answers). Back, or touching the same Pokémon again,
## closes the options.

signal member_chosen(position: int)
signal back_pressed
## SUMMARY (`moves` false) or CHECK MOVES (true) for the member at `position` (1-based).
signal summary_requested(position: int, moves: bool)
## HEAL for the member at `position` (1-based).
signal heal_requested(position: int)

## PICK chooses any member (for an item): only a partner's Pokémon cannot be chosen.
enum Mode { SWITCH, FORCED, PREVIEW, PICK }

@export var buttons: Array[TBattlePartyButton] = []
@export var back_button: Button
@export var title_label: Label
## The touched Pokémon's options (SWITCH and FORCED), always in the same place.
@export var grid: Control
@export var actions: Control
@export var shift_button: Button
@export var summary_button: Button
@export var moves_button: Button
@export var heal_button: Button

var mode: Mode = Mode.SWITCH
var _team: Array[TBattleRequest.TeamMember] = []
var _reasons: PackedStringArray = PackedStringArray()
var _selected: int = -1
var _title: String = ""
## Whether SUMMARY and CHECK MOVES are offered: someone opens the summary screen.
var summary_available: Callable = func() -> bool: return summary_requested.has_connections()
## Whether HEAL is offered: someone opens the medicine.
var heal_available: Callable = func() -> bool: return heal_requested.has_connections()


func _ready() -> void:
	for i: int in buttons.size():
		buttons[i].pressed.connect(_on_member_pressed.bind(i))
	if back_button != null:
		back_button.pressed.connect(_on_back)
	if shift_button != null:
		shift_button.pressed.connect(_on_shift)
	if summary_button != null:
		summary_button.pressed.connect(_request_summary.bind(false))
	if moves_button != null:
		moves_button.pressed.connect(_request_summary.bind(true))
	if heal_button != null:
		heal_button.pressed.connect(_request_heal)
	if actions != null:
		actions.visible = false


## Whether the Pokémon at `index` (0-based) can be switched in now.
func can_switch(index: int) -> bool:
	return index >= 0 and index < _reasons.size() and _reasons[index].is_empty()


## The options are open for a Pokémon.
func is_showing_actions() -> bool:
	return actions != null and actions.visible


## The Pokémon whose options are open (0-based), or -1.
func selected() -> int:
	return _selected if is_showing_actions() else -1


func _on_member_pressed(index: int) -> void:
	if (mode == Mode.SWITCH or mode == Mode.FORCED) and actions != null:
		if is_showing_actions() and _selected == index:
			close_options()
		else:
			show_options(index)
	else:
		member_chosen.emit(index + 1)


func _on_back() -> void:
	if is_showing_actions():
		close_options()
		return
	back_pressed.emit()


func _on_shift() -> void:
	if _selected >= 0 and _reasons[_selected].is_empty():
		member_chosen.emit(_selected + 1)


## Opens the options of the Pokémon at `index` (0-based) beside its card.
func show_options(index: int) -> void:
	if actions == null or index < 0 or index >= _team.size():
		return
	if _selected >= 0 and _selected < buttons.size():
		TBattleFocus.hold(buttons[_selected], false)
	_selected = index
	TBattleFocus.hold(buttons[index], true)
	var reason: String = _reasons[index]
	shift_button.disabled = not reason.is_empty()
	var summaries: bool = summary_available.call()
	summary_button.visible = summaries
	moves_button.visible = summaries
	if heal_button != null:
		heal_button.visible = mode == Mode.SWITCH and not _team[index].partner and heal_available.call()
	if title_label != null:
		title_label.text = reason if not reason.is_empty() else _title
	actions.visible = true
	for option: Button in [heal_button, shift_button, summary_button, moves_button]:
		if option != null and option.visible and not option.disabled:
			option.grab_focus()
			break


## Closes the options, back on the Pokémon they were for.
func close_options() -> void:
	var was: int = _selected
	_hide_actions()
	if was >= 0 and was < buttons.size():
		buttons[was].grab_focus()


func _hide_actions() -> void:
	for button: TBattlePartyButton in buttons:
		TBattleFocus.hold(button, false)
	if actions != null:
		actions.visible = false
	if title_label != null and not _title.is_empty():
		title_label.text = _title


func _request_summary(moves: bool) -> void:
	if _selected >= 0:
		summary_requested.emit(_selected + 1, moves)


func _request_heal() -> void:
	if _selected >= 0:
		heal_requested.emit(_selected + 1)


## `chosen` holds positions already taken this turn (or picked as leads); they are shown and
## disabled, tagged with their pick order in team preview.
func open(team: Array[TBattleRequest.TeamMember], open_mode: Mode, chosen: Array[int], can_back: bool,
		title_key: String, provider: TBattleSpriteProvider, style: TBattleStyle, trapped: bool = false) -> void:
	mode = open_mode
	visible = true
	_team = team
	_selected = -1
	_reasons = PackedStringArray()
	_title = title_key
	_hide_actions()
	if title_label != null:
		title_label.text = title_key
	if back_button != null:
		back_button.visible = can_back
	var first: Button = null
	for i: int in buttons.size():
		var button: TBattlePartyButton = buttons[i]
		if i >= team.size():
			button.visible = false
			continue
		var member: TBattleRequest.TeamMember = team[i]
		var texture: Texture2D = null
		var tint: Color = Color.WHITE
		if provider != null:
			var species_id: String = TBattleSpriteProvider.to_id(member.species)
			texture = provider.icon_or_placeholder(member.species, member.shiny, member.gender == "F")
			if texture == null:
				texture = provider.still(member.species, false, member.shiny, member.gender == "F")
			tint = provider.tint(species_id, texture)
		var tag: String = ""
		var reason: String = ""
		var pick: int = chosen.find(i + 1)
		if member.partner:
			tag = tr(&"BATTLE_PARTY_PARTNER")
			button.disabled = true
		elif mode == Mode.PICK:
			button.disabled = false
		elif mode == Mode.PREVIEW:
			tag = str(pick + 1) if pick >= 0 else ""
			button.disabled = pick >= 0
		else:
			if member.active and mode == Mode.SWITCH:
				tag = tr(&"BATTLE_PARTY_ACTIVE")
			elif pick >= 0:
				tag = tr(&"BATTLE_PARTY_CHOSEN")
			if member.fainted:
				reason = tr(&"BATTLE_PARTY_CANNOT_BATTLE")
			elif member.active:
				reason = tr(&"BATTLE_PARTY_ACTIVE")
			elif pick >= 0:
				reason = tr(&"BATTLE_PARTY_CHOSEN")
			elif trapped:
				reason = tr(&"BATTLE_PARTY_TRAPPED")
			button.disabled = actions == null and not reason.is_empty()
		_reasons.append(reason if not member.partner else tr(&"BATTLE_PARTY_PARTNER"))
		button.show_member(member, texture, tint, style, tag)
		if first == null and not button.disabled and (_reasons[i].is_empty() or mode == Mode.PICK or mode == Mode.PREVIEW):
			first = button
	if first != null:
		first.grab_focus()
	elif back_button != null and back_button.visible:
		back_button.grab_focus()


func close() -> void:
	_hide_actions()
	visible = false
