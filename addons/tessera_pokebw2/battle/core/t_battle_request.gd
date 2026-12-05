class_name TBattleRequest
extends RefCounted
## A Showdown request for one side, typed: what it may choose this turn (moves and mechanics of each
## active slot, forced switches, team preview) or that it must wait. `raw` keeps the original JSON.
## A partner seat (two players sharing a doubles side) gets the side's request reduced to it:
## `slots` lists the active slots it chooses for now, `partner_slots` the ones its partner still
## chooses, and the partner's team members are marked `partner` (shown, never choosable).

enum Kind { MOVE, SWITCH, TEAM_PREVIEW, WAIT }

var side: String = ""
var kind: Kind = Kind.WAIT
var rqid: int = 0
var raw: Dictionary = {}
var active: Array[ActiveSlot] = []
var force_switch: Array[bool] = []
var team: Array[TeamMember] = []
var max_team_size: int = 0
var no_cancel: bool = false
## Active slots (0-based) this seat chooses for in this request; empty means every slot of the side.
var slots: PackedInt32Array = PackedInt32Array()
## Active slots the partner of this seat chooses for in this request (partner seats only).
var partner_slots: PackedInt32Array = PackedInt32Array()


class MoveOption:
	extends RefCounted
	var id: String = ""
	var name: String = ""
	var pp: int = 0
	var max_pp: int = 0
	var target: String = ""
	var disabled: bool = false
	## The engine names the move without its PP: it is the one the Pokémon is held to.
	var held: bool = false

	static func from_dict(data: Dictionary) -> MoveOption:
		var option: MoveOption = MoveOption.new()
		option.name = TBattleRequest._text(data.get("move", ""))
		option.id = TBattleRequest._text(data.get("id", option.name))
		option.pp = int(data.get("pp", 0))
		option.held = not data.has("pp")
		option.max_pp = int(data.get("maxpp", 0))
		option.target = TBattleRequest._text(data.get("target", ""))
		var value: Variant = data.get("disabled", false)
		option.disabled = value is bool and value or value is String and not String(value).is_empty()
		return option


class ActiveSlot:
	extends RefCounted
	var moves: Array[MoveOption] = []
	var can_mega_evolve: bool = false
	var can_mega_evolve_x: bool = false
	var can_mega_evolve_y: bool = false
	var can_ultra_burst: bool = false
	var z_moves: Array[MoveOption] = []
	var can_dynamax: bool = false
	var max_moves: Array[MoveOption] = []
	var gigantamax: String = ""
	var can_terastallize: String = ""
	var trapped: bool = false
	var maybe_trapped: bool = false
	var maybe_disabled: bool = false
	var maybe_locked: bool = false

	static func from_dict(data: Dictionary) -> ActiveSlot:
		var slot: ActiveSlot = ActiveSlot.new()
		for move: Variant in data.get("moves", []):
			if move is Dictionary:
				slot.moves.append(MoveOption.from_dict(move as Dictionary))
		slot.can_mega_evolve = data.get("canMegaEvo", false) == true
		slot.can_mega_evolve_x = data.get("canMegaEvoX", false) == true
		slot.can_mega_evolve_y = data.get("canMegaEvoY", false) == true
		slot.can_ultra_burst = data.get("canUltraBurst", false) == true
		var z: Variant = data.get("canZMove", null)
		if z is Array:
			for entry: Variant in z as Array:
				slot.z_moves.append(MoveOption.from_dict(entry as Dictionary) if entry is Dictionary else null)
		slot.can_dynamax = data.get("canDynamax", false) == true
		var max_data: Variant = data.get("maxMoves", null)
		if max_data is Dictionary:
			for move: Variant in (max_data as Dictionary).get("maxMoves", []):
				if move is Dictionary:
					slot.max_moves.append(MoveOption.from_dict(move as Dictionary))
			slot.gigantamax = TBattleRequest._text((max_data as Dictionary).get("gigantamax", ""))
		var tera: Variant = data.get("canTerastallize", null)
		slot.can_terastallize = TBattleRequest._text(tera)
		slot.trapped = data.get("trapped", false) == true
		slot.maybe_trapped = data.get("maybeTrapped", false) == true
		slot.maybe_disabled = data.get("maybeDisabled", false) == true
		slot.maybe_locked = data.get("maybeLocked", false) == true
		return slot

	## The Pokémon has nothing to choose: it goes on with the move it is held to (the second turn
	## of Fly or Dig, Hyper Beam's recharge, Outrage). B2W2 does not open the menu for it.
	func is_locked() -> bool:
		return trapped and moves.size() == 1 and moves[0].held and moves[0].id != "struggle"

	func can_z_move() -> bool:
		for entry: MoveOption in z_moves:
			if entry != null:
				return true
		return false

	func can_terastallize_now() -> bool:
		return not can_terastallize.is_empty()


class TeamMember:
	extends RefCounted
	var ident: String = ""
	var name: String = ""
	var details: String = ""
	var species: String = ""
	var level: int = 100
	var gender: String = ""
	var shiny: bool = false
	var condition: String = ""
	var hp: int = 0
	var max_hp: int = 0
	var status: String = ""
	var fainted: bool = false
	var active: bool = false
	var stats: Dictionary[String, int] = {}
	var moves: PackedStringArray = PackedStringArray()
	var base_ability: String = ""
	var ability: String = ""
	var item: String = ""
	var pokeball: String = ""
	var tera_type: String = ""
	var terastallized: String = ""
	var commanding: bool = false
	var reviving: bool = false
	## Belongs to this seat's partner: visible, but never a switch target or a lead for this seat.
	var partner: bool = false

	static func from_dict(data: Dictionary) -> TeamMember:
		var member: TeamMember = TeamMember.new()
		member.ident = TBattleRequest._text(data.get("ident", ""))
		var colon: int = member.ident.find(": ")
		member.name = member.ident.substr(colon + 2) if colon >= 0 else member.ident
		member.details = TBattleRequest._text(data.get("details", ""))
		var parsed_details: PackedStringArray = member.details.split(", ")
		member.species = parsed_details[0] if not parsed_details.is_empty() else ""
		for i: int in range(1, parsed_details.size()):
			var part: String = parsed_details[i]
			if part.begins_with("L") and part.substr(1).is_valid_int():
				member.level = int(part.substr(1))
			elif part == "M" or part == "F":
				member.gender = part
			elif part == "shiny":
				member.shiny = true
		member.condition = TBattleRequest._text(data.get("condition", ""))
		var parsed_condition: PackedStringArray = member.condition.split(" ")
		var parsed_hp: PackedStringArray = parsed_condition[0].split("/")
		member.hp = int(parsed_hp[0])
		member.max_hp = int(parsed_hp[1]) if parsed_hp.size() > 1 else 0
		member.status = parsed_condition[1] if parsed_condition.size() > 1 else ""
		member.fainted = member.status == "fnt"
		if member.fainted:
			member.status = ""
		member.active = data.get("active", false) == true
		var parsed_stats: Variant = data.get("stats", {})
		if parsed_stats is Dictionary:
			for key: Variant in (parsed_stats as Dictionary).keys():
				member.stats[str(key)] = int((parsed_stats as Dictionary)[key])
		for move: Variant in data.get("moves", []):
			member.moves.append(TBattleRequest._text(move))
		member.base_ability = TBattleRequest._text(data.get("baseAbility", ""))
		member.ability = TBattleRequest._text(data.get("ability", member.base_ability))
		member.item = TBattleRequest._text(data.get("item", ""))
		member.pokeball = TBattleRequest._text(data.get("pokeball", ""))
		member.tera_type = TBattleRequest._text(data.get("teraType", ""))
		member.terastallized = TBattleRequest._text(data.get("terastallized", ""))
		member.commanding = data.get("commanding", false) == true
		member.reviving = data.get("reviving", false) == true
		member.partner = data.get("partner", false) == true
		return member


static func _text(value: Variant) -> String:
	if value is String or value is StringName:
		return String(value)
	if value is int or value is float or value is bool:
		return str(value)
	return ""


static func from_dict(side_id: String, data: Dictionary) -> TBattleRequest:
	var request: TBattleRequest = TBattleRequest.new()
	request.side = side_id
	request.raw = data
	request.rqid = int(data.get("rqid", 0))
	request.no_cancel = data.get("noCancel", false) == true
	request.max_team_size = int(data.get("maxChosenTeamSize", 0))
	for entry: Variant in data.get("active", []):
		if entry is Dictionary:
			request.active.append(ActiveSlot.from_dict(entry as Dictionary))
	for entry: Variant in data.get("forceSwitch", []):
		request.force_switch.append(entry == true)
	for entry: Variant in data.get("slots", []):
		request.slots.append(int(entry))
	for entry: Variant in data.get("partnerSlots", []):
		request.partner_slots.append(int(entry))
	var side_data: Variant = data.get("side", {})
	if side_data is Dictionary:
		for entry: Variant in (side_data as Dictionary).get("pokemon", []):
			if entry is Dictionary:
				request.team.append(TeamMember.from_dict(entry as Dictionary))
	if data.get("wait", false) == true:
		request.kind = Kind.WAIT
	elif data.get("teamPreview", false) == true:
		request.kind = Kind.TEAM_PREVIEW
	elif not request.force_switch.is_empty():
		request.kind = Kind.SWITCH
	else:
		request.kind = Kind.MOVE
	return request


func is_wait() -> bool:
	return kind == Kind.WAIT


func must_switch(slot: int) -> bool:
	return slot < force_switch.size() and force_switch[slot]


## True when this seat chooses for active slot `slot` (always, unless it is a partner seat).
func owns(slot: int) -> bool:
	return slots.is_empty() or slots.has(slot)


func switch_targets() -> Array[int]:
	var result: Array[int] = []
	for i: int in team.size():
		if not team[i].active and not team[i].fainted and not team[i].partner:
			result.append(i + 1)
	return result
