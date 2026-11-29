class_name TBattlePartyMenu
extends Control
## The team: switching, forced switches after a faint and choosing leads at team preview.
## `member_chosen` gives the 1-based team position Showdown uses ("switch 3", "team 312"). A
## partner's Pokémon (two players sharing a side) is shown, tagged and never choosable.

signal member_chosen(position: int)
signal back_pressed

## PICK chooses any member (for an item): only a partner's Pokémon cannot be chosen.
enum Mode { SWITCH, FORCED, PREVIEW, PICK }

@export var buttons: Array[TBattlePartyButton] = []
@export var back_button: Button
@export var title_label: Label

var mode: Mode = Mode.SWITCH


func _ready() -> void:
	for i: int in buttons.size():
		buttons[i].pressed.connect(member_chosen.emit.bind(i + 1))
	if back_button != null:
		back_button.pressed.connect(back_pressed.emit)


## `chosen` holds positions already taken this turn (or picked as leads); they are shown and
## disabled, tagged with their pick order in team preview.
func open(team: Array[TBattleRequest.TeamMember], open_mode: Mode, chosen: Array[int], can_back: bool,
		title_key: String, provider: TBattleSpriteProvider, style: TBattleStyle, trapped: bool = false) -> void:
	mode = open_mode
	visible = true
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
			button.disabled = member.active or member.fainted or pick >= 0 or trapped
		button.show_member(member, texture, tint, style, tag)
		if first == null and not button.disabled:
			first = button
	if first != null:
		first.grab_focus()
	elif back_button != null and back_button.visible:
		back_button.grab_focus()


func close() -> void:
	visible = false
