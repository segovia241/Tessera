class_name TBattlePartners
extends RefCounted
## The two partner seats of one doubles side ("p1a", "p1b"): two players sharing a side against
## the computer. The simulator sees one side; this splits each of its requests into one reduced
## request per partner and merges their per-slot choices back into one side choice
## ("move 1 1, switch 5"). Each Pokémon belongs to the partner who brought it and is followed through
## switches by its ident; a slot is played by the owner of the Pokémon in it. A forced switch goes
## to the owner of the Pokémon that left the slot when it has a Pokémon on the bench, else to the
## other partner, since Showdown does not let a slot stay empty while the side can fill it. A
## partner may only choose for its slots and only switch in its own Pokémon. Runs on the session's
## worker thread.

const PUBLIC_KEYS: PackedStringArray = ["ident", "details", "condition", "active"]
const MECHANICS: PackedStringArray = ["mega", "megax", "megay", "ultra", "zmove", "dynamax", "terastallize"]

var side: String = ""
var seats: PackedStringArray = PackedStringArray()
## The side's latest request, as the simulator sent it.
var request: TBattleRequest
## The partner seat owning each team position (0-based, Showdown's current order).
var owners: PackedStringArray = PackedStringArray()
## Active slots each seat chooses for in the current request.
var owed: Dictionary[String, PackedInt32Array] = {}
## Each seat's submitted choice, one part per slot ("pass" for the slots it does not choose for), or
## its own team positions in order at team preview.
var parts: Dictionary[String, PackedStringArray] = {}
var reduced: Dictionary[String, TBattleRequest] = {}
## True while the simulator holds the merged choice of the current request.
var sent: bool = false

var _idents: PackedStringArray = PackedStringArray()


func _init(p_side: String, p_seats: PackedStringArray, initial_owners: PackedStringArray) -> void:
	side = p_side
	seats = p_seats
	owners = initial_owners
	for seat: String in seats:
		owed[seat] = PackedInt32Array()


func update(value: TBattleRequest) -> void:
	request = value
	parts.clear()
	sent = false
	var team: Array = _team_data(value)
	if not team.is_empty():
		_follow(team)
	for seat: String in seats:
		owed[seat] = PackedInt32Array()
	match value.kind:
		TBattleRequest.Kind.TEAM_PREVIEW:
			for i: int in seats.size():
				if owners.has(seats[i]):
					owed[seats[i]].append(i)
		TBattleRequest.Kind.MOVE:
			for slot: int in value.active.size():
				if slot < value.team.size() and (value.team[slot].fainted or value.team[slot].commanding):
					continue
				owed[owner_at(slot)].append(slot)
		TBattleRequest.Kind.SWITCH:
			_assign_switches()
	for seat: String in seats:
		reduced[seat] = _reduce(seat, team)


func owner_at(position: int) -> String:
	return owners[position] if position >= 0 and position < owners.size() else seats[0]


func owes(seat: String) -> bool:
	return request != null and not request.is_wait() and not owed.get(seat, PackedInt32Array()).is_empty()


## True when every seat that owes a choice has made it.
func ready() -> bool:
	if request == null or request.is_wait() or sent:
		return false
	for seat: String in seats:
		if owes(seat) and not parts.has(seat):
			return false
	return true


func contributors() -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for seat: String in seats:
		if parts.has(seat):
			result.append(seat)
	return result


## Checks and keeps `seat`'s choice. Returns "" or a rejection key. A choice may name every slot
## of the side ("pass" for the partner's) or only the seat's own slots, in order.
func submit(seat: String, choice: String) -> String:
	if not owes(seat):
		return TBattleSession.REJECT_NOT_YOUR_SLOT
	if sent:
		return TBattleSession.REJECT_STALE
	if request.kind == TBattleRequest.Kind.TEAM_PREVIEW:
		return _submit_team(seat, choice)
	var count: int = slot_count()
	var mine: PackedInt32Array = owed[seat]
	var given: PackedStringArray = PackedStringArray()
	if choice.strip_edges() == "default":
		given = _default_parts(seat)
	else:
		for part: String in choice.split(","):
			given.append(" ".join(part.strip_edges().split(" ", false)))
	var full: PackedStringArray = PackedStringArray()
	if given.size() == count:
		full = given
	elif given.size() == mine.size():
		for slot: int in count:
			full.append("pass")
		for k: int in mine.size():
			full[mine[k]] = given[k]
	else:
		return TBattleSession.REJECT_MALFORMED
	for slot: int in count:
		if not mine.has(slot):
			if full[slot] != "pass":
				return TBattleSession.REJECT_NOT_YOUR_SLOT
			continue
		var words: PackedStringArray = full[slot].split(" ", false)
		if words.size() < 2 or words[0] != "switch":
			continue
		var target: int = _switch_target(words)
		if target < 1:
			return TBattleSession.REJECT_MALFORMED
		if owner_at(target - 1) != seat:
			return TBattleSession.REJECT_NOT_YOUR_POKEMON
		full[slot] = "switch %d" % target
	for mechanic: String in _mechanics_of(full):
		for other: String in seats:
			if other != seat and parts.has(other) and _mechanics_of(parts[other]).has(mechanic):
				return TBattleSession.REJECT_MECHANIC_TAKEN
	parts[seat] = full
	return ""


## The side's choice from every seat's parts.
func merged() -> String:
	if request.kind == TBattleRequest.Kind.TEAM_PREVIEW:
		var order: PackedStringArray = PackedStringArray()
		for seat: String in seats:
			if parts.has(seat):
				order.append(parts[seat][0])
		for seat: String in seats:
			if parts.has(seat):
				order.append_array(parts[seat].slice(1))
		var wide: bool = false
		for position: String in order:
			wide = wide or int(position) > 9
		return "team " + (",".join(order) if wide else "".join(order))
	var result: PackedStringArray = PackedStringArray()
	for slot: int in slot_count():
		var part: String = "pass"
		for seat: String in seats:
			if owed[seat].has(slot) and parts.has(seat):
				part = parts[seat][slot]
		result.append(part)
	return ", ".join(result)


## `choice` goes to the simulator: follow the switches it makes and the team preview order. Called
## before sending it, since the simulator answers with the next request during the call.
func on_accepted(choice: String) -> void:
	sent = true
	if request.kind == TBattleRequest.Kind.TEAM_PREVIEW:
		var body: String = choice.substr(5)
		var order: Array[int] = []
		for token: String in (body.split(",") if body.contains(",") else body.split("")):
			if token.strip_edges().is_valid_int():
				order.append(int(token.strip_edges()) - 1)
		for i: int in owners.size():
			if not order.has(i):
				order.append(i)
		var new_owners: PackedStringArray = PackedStringArray()
		var new_idents: PackedStringArray = PackedStringArray()
		for index: int in order:
			if index >= 0 and index < owners.size():
				new_owners.append(owners[index])
				new_idents.append(_idents[index] if index < _idents.size() else "")
		owners = new_owners
		_idents = new_idents
		return
	var choices: PackedStringArray = choice.split(", ")
	for slot: int in choices.size():
		if not choices[slot].begins_with("switch "):
			continue
		var to: int = int(choices[slot].substr(7)) - 1
		if to < 0 or to >= owners.size() or slot >= owners.size():
			continue
		var owner: String = owners[slot]
		owners[slot] = owners[to]
		owners[to] = owner
		if to < _idents.size() and slot < _idents.size():
			var ident: String = _idents[slot]
			_idents[slot] = _idents[to]
			_idents[to] = ident


## The ownership state, to put back with `restore_order` when the simulator refuses a choice
## `on_accepted` was applied for.
func save_order() -> Array:
	return [owners.duplicate(), _idents.duplicate()]


func restore_order(saved: Array) -> void:
	owners = saved[0]
	_idents = saved[1]


## The simulator refused the merged choice: every seat chooses again.
func on_rejected() -> void:
	parts.clear()
	sent = false


## Takes back `seat`'s choice: 0 if it had none, 1 if only kept here, 2 if the simulator held the
## merged choice (the session then undoes it there; the partner's choice stays).
func withdraw(seat: String) -> int:
	if not parts.has(seat):
		return 0
	parts.erase(seat)
	if sent:
		sent = false
		return 2
	return 1


func slot_count() -> int:
	if request == null:
		return 0
	if request.kind == TBattleRequest.Kind.SWITCH:
		return request.force_switch.size()
	return request.active.size()


func _team_data(value: TBattleRequest) -> Array:
	var side_data: Variant = value.raw.get("side", {})
	if side_data is Dictionary:
		var pokemon: Variant = (side_data as Dictionary).get("pokemon", [])
		if pokemon is Array:
			return pokemon as Array
	return []


func _follow(team: Array) -> void:
	var idents: PackedStringArray = PackedStringArray()
	for entry: Variant in team:
		idents.append(TBattleRequest._text((entry as Dictionary).get("ident", "")) if entry is Dictionary else "")
	if _idents.is_empty():
		_idents = idents
		while owners.size() < idents.size():
			owners.append(seats[0])
		return
	var result: PackedStringArray = PackedStringArray()
	var done: Array[bool] = []
	var used: Array[bool] = []
	for i: int in idents.size():
		result.append("")
		done.append(false)
	for j: int in _idents.size():
		used.append(false)
	for i: int in idents.size():
		if i < _idents.size() and _idents[i] == idents[i]:
			result[i] = owner_at(i)
			done[i] = true
			used[i] = true
	for i: int in idents.size():
		if done[i]:
			continue
		for j: int in _idents.size():
			if not used[j] and _idents[j] == idents[i]:
				result[i] = owner_at(j)
				done[i] = true
				used[j] = true
				break
	for i: int in idents.size():
		if not done[i]:
			result[i] = owner_at(i)
	owners = result
	_idents = idents


func _assign_switches() -> void:
	var active_count: int = request.force_switch.size()
	var bench: Dictionary[String, int] = {}
	for seat: String in seats:
		bench[seat] = 0
	for i: int in range(active_count, request.team.size()):
		var member: TBattleRequest.TeamMember = request.team[i]
		if not member.fainted and not member.active:
			bench[owner_at(i)] += 1
	var left: Array[int] = []
	for slot: int in active_count:
		if not request.must_switch(slot):
			continue
		var owner: String = owner_at(slot)
		if slot < request.team.size() and request.team[slot].reviving:
			owed[owner].append(slot)
		elif bench[owner] > 0:
			owed[owner].append(slot)
			bench[owner] -= 1
		else:
			left.append(slot)
	for slot: int in left:
		for seat: String in seats:
			if bench[seat] > 0:
				owed[seat].append(slot)
				owed[seat].sort()
				bench[seat] -= 1
				break


func _reduce(seat: String, team: Array) -> TBattleRequest:
	var data: Dictionary = request.raw.duplicate(true)
	var mine: PackedInt32Array = owed[seat]
	var theirs: PackedInt32Array = PackedInt32Array()
	for other: String in seats:
		if other != seat:
			theirs.append_array(owed[other])
	theirs.sort()
	var side_data: Variant = data.get("side", null)
	if side_data is Dictionary:
		var pokemon: Array = []
		for i: int in team.size():
			var entry: Dictionary = team[i] if team[i] is Dictionary else {}
			if owner_at(i) == seat:
				pokemon.append(entry.duplicate(true))
				continue
			var shown: Dictionary = {}
			for key: String in PUBLIC_KEYS:
				if entry.has(key):
					shown[key] = entry[key]
			shown["partner"] = true
			pokemon.append(shown)
		(side_data as Dictionary)["pokemon"] = pokemon
	if not request.is_wait() and mine.is_empty():
		data = {"wait": true, "rqid": data.get("rqid", 0), "side": side_data}
	else:
		var active: Variant = data.get("active", null)
		if active is Array:
			for slot: int in (active as Array).size():
				if not mine.has(slot):
					(active as Array)[slot] = {}
		var force: Variant = data.get("forceSwitch", null)
		if force is Array:
			for slot: int in (force as Array).size():
				if not mine.has(slot):
					(force as Array)[slot] = false
	data["slots"] = Array(mine)
	data["partnerSlots"] = Array(theirs)
	return TBattleRequest.from_dict(side, data)


func _default_parts(seat: String) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	var taken: Array[int] = []
	for slot: int in slot_count():
		if not owed[seat].has(slot):
			result.append("pass")
			continue
		if request.kind == TBattleRequest.Kind.MOVE:
			result.append(_default_move(slot))
			continue
		var pick: int = 0
		for i: int in range(slot_count(), request.team.size()):
			var member: TBattleRequest.TeamMember = request.team[i]
			if owner_at(i) == seat and not member.fainted and not member.active and not taken.has(i + 1):
				pick = i + 1
				break
		if pick == 0:
			result.append("pass")
		else:
			taken.append(pick)
			result.append("switch %d" % pick)
	return result


func _mechanics_of(choice_parts: PackedStringArray) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for part: String in choice_parts:
		var words: PackedStringArray = part.split(" ", false)
		if words.is_empty() or words[0] != "move":
			continue
		for word: String in words:
			if MECHANICS.has(word):
				result.append("mega" if word.begins_with("mega") else word)
	return result


func _default_move(slot: int) -> String:
	var moves: Array[TBattleRequest.MoveOption] = request.active[slot].moves if slot < request.active.size() else []
	var index: int = 0
	for i: int in moves.size():
		if not moves[i].disabled:
			index = i
			break
	var target: String = moves[index].target if index < moves.size() else ""
	if TBattleRandomAI.FOE_TARGETS.has(target):
		return "move %d 1" % (index + 1)
	if target == "adjacentAlly":
		return "move %d %d" % [index + 1, -(2 - slot)]
	if target == "adjacentAllyOrSelf":
		return "move %d %d" % [index + 1, -(slot + 1)]
	return "move %d" % (index + 1)


func _switch_target(words: PackedStringArray) -> int:
	if words[1].is_valid_int():
		return int(words[1])
	var wanted: String = " ".join(words.slice(1)).to_lower()
	for i: int in request.team.size():
		var member: TBattleRequest.TeamMember = request.team[i]
		if member.name.to_lower() == wanted or member.species.to_lower() == wanted:
			return i + 1
	return 0


func _submit_team(seat: String, choice: String) -> String:
	var text: String = choice.strip_edges()
	var numbers: Array[int] = []
	if text == "default":
		for i: int in owners.size():
			if owners[i] == seat:
				numbers.append(i + 1)
	elif text.begins_with("team "):
		var body: String = text.substr(5).strip_edges()
		for token: String in (body.split(",") if body.contains(",") else body.split("")):
			var trimmed: String = token.strip_edges()
			if trimmed.is_empty():
				continue
			if not trimmed.is_valid_int():
				return TBattleSession.REJECT_MALFORMED
			numbers.append(int(trimmed))
	if numbers.is_empty():
		return TBattleSession.REJECT_MALFORMED
	var own: PackedStringArray = PackedStringArray()
	for number: int in numbers:
		if number < 1 or number > owners.size():
			return TBattleSession.REJECT_MALFORMED
		if owners[number - 1] != seat:
			return TBattleSession.REJECT_NOT_YOUR_POKEMON
		if not own.has(str(number)):
			own.append(str(number))
	for i: int in owners.size():
		if owners[i] == seat and not own.has(str(i + 1)):
			own.append(str(i + 1))
	parts[seat] = own
	return ""
