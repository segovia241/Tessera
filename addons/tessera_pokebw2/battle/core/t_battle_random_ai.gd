class_name TBattleRandomAI
extends TBattleAI
## Picks a random legal option of the request, like Showdown's random player: usable moves with a
## target when doubles needs one, switches to healthy benched members (fainted ones for Revival
## Blessing), "pass" for empty slots and a shuffled order at team preview. The same seed and
## requests give the same choices. For a partner seat it chooses only for the request's `slots`
## ("pass" for the partner's) and never picks the partner's Pokémon.

const FOE_TARGETS: PackedStringArray = ["normal", "any", "adjacentFoe"]

var move_chance: float = 0.9
var mechanics_chance: float = 0.0

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(seed_text: String = "", p_move_chance: float = 0.9, p_mechanics_chance: float = 0.0) -> void:
	move_chance = p_move_chance
	mechanics_chance = p_mechanics_chance
	_rng.seed = seed_text.hash() if not seed_text.is_empty() else randi()


func choose(request: TBattleRequest) -> String:
	match request.kind:
		TBattleRequest.Kind.WAIT:
			return ""
		TBattleRequest.Kind.TEAM_PREVIEW:
			return _team_order(request)
		TBattleRequest.Kind.SWITCH:
			return _forced_switches(request)
	return _moves(request)


func _team_order(request: TBattleRequest) -> String:
	var order: Array[int] = []
	for i: int in request.team.size():
		if not request.team[i].partner:
			order.append(i + 1)
	for i: int in range(order.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var swap: int = order[i]
		order[i] = order[j]
		order[j] = swap
	var size: int = request.max_team_size if request.max_team_size > 0 else order.size()
	var picked: PackedStringArray = PackedStringArray()
	for i: int in mini(size, order.size()):
		picked.append(str(order[i]))
	if picked.is_empty():
		return "default"
	return "team " + (",".join(picked) if request.team.size() > 9 else "".join(picked))


func _forced_switches(request: TBattleRequest) -> String:
	var chosen: Array[int] = []
	var parts: PackedStringArray = PackedStringArray()
	for slot: int in request.force_switch.size():
		if not request.force_switch[slot] or not request.owns(slot):
			parts.append("pass")
			continue
		var reviving: bool = slot < request.team.size() and request.team[slot].reviving
		var options: Array[int] = []
		for j: int in range(request.force_switch.size(), request.team.size()):
			var member: TBattleRequest.TeamMember = request.team[j]
			if member.fainted == reviving and not chosen.has(j + 1) and not member.partner:
				options.append(j + 1)
		if options.is_empty():
			parts.append("pass")
			continue
		var pick: int = options[_rng.randi_range(0, options.size() - 1)]
		chosen.append(pick)
		parts.append("switch %d" % pick)
	return ", ".join(parts) if not parts.is_empty() else "default"


func _moves(request: TBattleRequest) -> String:
	var doubles: bool = request.active.size() > 1
	var chosen: Array[int] = []
	var mechanic_used: bool = false
	var parts: PackedStringArray = PackedStringArray()
	for slot: int in request.active.size():
		var active: TBattleRequest.ActiveSlot = request.active[slot]
		var member: TBattleRequest.TeamMember = request.team[slot] if slot < request.team.size() else null
		if member != null and (member.fainted or member.commanding) or not request.owns(slot):
			parts.append("pass")
			continue
		var usable: Array[int] = []
		for i: int in active.moves.size():
			if not active.moves[i].disabled:
				usable.append(i + 1)
		var switches: Array[int] = []
		if not active.trapped and not active.maybe_trapped:
			for j: int in range(request.active.size(), request.team.size()):
				if not request.team[j].fainted and not chosen.has(j + 1) and not request.team[j].partner:
					switches.append(j + 1)
		if not switches.is_empty() and (usable.is_empty() or _rng.randf() >= move_chance):
			var pick: int = switches[_rng.randi_range(0, switches.size() - 1)]
			chosen.append(pick)
			parts.append("switch %d" % pick)
			continue
		if usable.is_empty():
			parts.append("move 1")
			continue
		var index: int = usable[_rng.randi_range(0, usable.size() - 1)]
		var text: String = "move %d" % index
		if doubles:
			var target: int = _target(active.moves[index - 1].target, slot, request.active.size())
			if target != 0:
				text += " %d" % target
		if not mechanic_used and mechanics_chance > 0.0 and _rng.randf() < mechanics_chance:
			var mechanic: String = _mechanic(active)
			if not mechanic.is_empty():
				text += " " + mechanic
				mechanic_used = true
		parts.append(text)
	return ", ".join(parts) if not parts.is_empty() else "default"


func _target(kind: String, slot: int, slots: int) -> int:
	if FOE_TARGETS.has(kind):
		return _rng.randi_range(1, slots)
	if kind == "adjacentAlly":
		return -(2 - slot) if slots == 2 else -((slot + 1) % slots + 1)
	if kind == "adjacentAllyOrSelf":
		return -_rng.randi_range(1, slots)
	return 0


func _mechanic(active: TBattleRequest.ActiveSlot) -> String:
	if active.can_terastallize_now():
		return "terastallize"
	if active.can_mega_evolve:
		return "mega"
	if active.can_dynamax:
		return "dynamax"
	return ""
