class_name TBw2WildAI
extends TBattleAI
## A wild Pokémon's choices as Black 2 / White 2 makes them. `GetClientAIFlags` (pokebw2
## `src/ov167/btl_main.c`) gives a wild Pokémon no AI script in a single battle (and only the
## double battle script, flag 0x80, in a double one), so `TrAI_ChooseMove` (`src/ov170/tr_ai.c`) finds
## every usable move with the same score and picks one of them at random. Usable: not disabled
## and with PP (`initialScores` 0 for the rest). In a double battle the target is a random foe
## (the double script's preferences are not ported). It never switches and never runs. The same
## seed and requests give the same choices.
##
## `mechanic` (a trainer's, `TBw2Trainers`: B2W2 has none, it is for games that show the newer
## generations' mechanics) is used the first time a Pokémon of the side can: `MEGA` (Mega Evolution,
## the Mega Stone held), `ZMOVE` (a Z-Move: one of the moves its Z-Crystal powers is chosen),
## `DYNAMAX` (the battle must allow it: context `dynamax`) or `TERASTALLIZE` (context `terastal`).
## Empty: no mechanic, as B2W2.

const FOE_TARGETS: PackedStringArray = ["normal", "any", "adjacentFoe"]
const MEGA: String = "mega"
const ZMOVE: String = "zmove"
const DYNAMAX: String = "dynamax"
const TERASTALLIZE: String = "terastallize"
const MECHANICS: PackedStringArray = [MEGA, ZMOVE, DYNAMAX, TERASTALLIZE]

var mechanic: String = ""

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(seed_text: String = "", p_mechanic: String = "") -> void:
	_rng.seed = seed_text.hash() if not seed_text.is_empty() else randi()
	mechanic = p_mechanic if MECHANICS.has(p_mechanic) else ""


func choose(request: TBattleRequest) -> String:
	match request.kind:
		TBattleRequest.Kind.WAIT:
			return ""
		TBattleRequest.Kind.TEAM_PREVIEW, TBattleRequest.Kind.SWITCH:
			return "default"
	var parts: PackedStringArray = PackedStringArray()
	var doubles: bool = request.active.size() > 1
	var mechanic_used: bool = false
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
		var word: String = ""
		if not mechanic_used:
			word = mechanic_word(active)
			if word == ZMOVE:
				index = z_move_index(active, usable)
			mechanic_used = not word.is_empty()
		var text: String = "move %d" % index
		if doubles and FOE_TARGETS.has(active.moves[index - 1].target):
			text += " %d" % _rng.randi_range(1, request.active.size())
		if not word.is_empty():
			text += " " + word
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


## The choice word of `mechanic` when the slot can use it now, else empty.
func mechanic_word(active: TBattleRequest.ActiveSlot) -> String:
	match mechanic:
		MEGA:
			if active.can_mega_evolve:
				return MEGA
			if active.can_mega_evolve_x:
				return MEGA + "x"
			return MEGA + "y" if active.can_mega_evolve_y else ""
		ZMOVE:
			return ZMOVE if active.can_z_move() else ""
		DYNAMAX:
			return DYNAMAX if active.can_dynamax else ""
		TERASTALLIZE:
			return TERASTALLIZE if active.can_terastallize_now() else ""
	return ""


## A usable move (1-based) its Z-Crystal turns into a Z-Move, chosen at random.
func z_move_index(active: TBattleRequest.ActiveSlot, usable: Array[int]) -> int:
	var powered: Array[int] = []
	for index: int in usable:
		if index - 1 < active.z_moves.size() and active.z_moves[index - 1] != null:
			powered.append(index)
	return powered[_rng.randi_range(0, powered.size() - 1)] if not powered.is_empty() else usable[0]
