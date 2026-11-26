class_name TBw2WildAI
extends TBattleAI
## A wild Pokémon's choices as Black 2 / White 2 makes them. `GetClientAIFlags` (pokebw2
## `src/ov167/btl_main.c`) gives a wild Pokémon no AI script in a single battle (and only the
## double battle script, flag 0x80, in a double one), so `TrAI_ChooseMove` (`src/ov170/tr_ai.c`) finds
## every usable move with the same score and picks one of them at random. Usable: not disabled
## and with PP (`initialScores` 0 for the rest). In a double battle the target is a random foe
## (the double script's preferences are not ported). It never switches, never uses a mechanic and
## never runs. The same seed and requests give the same choices.

const FOE_TARGETS: PackedStringArray = ["normal", "any", "adjacentFoe"]

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(seed_text: String = "") -> void:
	_rng.seed = seed_text.hash() if not seed_text.is_empty() else randi()


func choose(request: TBattleRequest) -> String:
	match request.kind:
		TBattleRequest.Kind.WAIT:
			return ""
		TBattleRequest.Kind.TEAM_PREVIEW, TBattleRequest.Kind.SWITCH:
			return "default"
	var parts: PackedStringArray = PackedStringArray()
	var doubles: bool = request.active.size() > 1
	for slot: int in request.active.size():
		var active: TBattleRequest.ActiveSlot = request.active[slot]
		var member: TBattleRequest.TeamMember = request.team[slot] if slot < request.team.size() else null
		if member != null and (member.fainted or member.commanding):
			parts.append("pass")
			continue
		var usable: Array[int] = usable_moves(active)
		if usable.is_empty():
			parts.append("move 1")
			continue
		var index: int = usable[_rng.randi_range(0, usable.size() - 1)]
		var text: String = "move %d" % index
		if doubles and FOE_TARGETS.has(active.moves[index - 1].target):
			text += " %d" % _rng.randi_range(1, request.active.size())
		parts.append(text)
	return ", ".join(parts) if not parts.is_empty() else "default"


## The 1-based numbers of the moves the slot can use: not disabled, with PP left.
static func usable_moves(active: TBattleRequest.ActiveSlot) -> Array[int]:
	var result: Array[int] = []
	for i: int in active.moves.size():
		var option: TBattleRequest.MoveOption = active.moves[i]
		if option.disabled or (option.max_pp > 0 and option.pp <= 0):
			continue
		result.append(i + 1)
	return result
