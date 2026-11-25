class_name TScriptedBattleBackend
extends TBattleBackend
## A tiny deterministic simulator for tests, speaking Showdown's protocol: `|split|` private and
## public pairs for switches and damage (exact HP for the owner, percent for everyone else), Showdown
## shaped request JSON (moves with targets, forced switches, waits, team preview), choice validation
## with Showdown's error texts, rqids, undo and a winner. Damage comes from a RNG seeded by the battle
## seed. Like the real engine it emits requests before the turn's update. It counts calls made off
## the worker thread and can sleep per turn to stand in for a real turn's cost.

const MOVE_TARGET_DOUBLES: String = "normal"

var turn_delay_ms: int = 0
var team_preview: bool = false
var main_thread_calls: int = 0
var calls: int = 0

var _log: PackedStringArray = PackedStringArray()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _sides: Dictionary[String, SideState] = {}
var _turn: int = 0
var _rqid: int = 0
var _slots: int = 1
var _phase: String = ""


class Mon:
	extends RefCounted
	var name: String = ""
	var species: String = ""
	var item: String = ""
	var ability: String = ""
	var moves: PackedStringArray = PackedStringArray()
	var hp: int = 0
	var max_hp: int = 0
	var level: int = 50

	func details() -> String:
		return "%s, L%d" % [species, level]

	func condition() -> String:
		return "0 fnt" if hp <= 0 else "%d/%d" % [hp, max_hp]

	func public_condition() -> String:
		return "0 fnt" if hp <= 0 else "%d/100" % ceili(hp * 100.0 / max_hp)


class SideState:
	extends RefCounted
	var id: String = ""
	var name: String = ""
	var mons: Array[Mon] = []
	var choice: PackedStringArray = PackedStringArray()
	var chose: bool = false
	var request: Dictionary = {}


func start(p_format: String, teams: Dictionary[String, String], p_seed: String = "", options: Dictionary = {}) -> void:
	_enter()
	format = p_format
	battle_seed = p_seed if not p_seed.is_empty() else TBattleSetup.random_seed()
	_rng.seed = battle_seed.hash()
	_slots = 2 if format == DOUBLES else 1
	_log.clear()
	_turn = 0
	winner = ""
	is_ended = false
	var names: Dictionary = options.get("names", {})
	for id: String in ["p1", "p2"]:
		var state: SideState = SideState.new()
		state.id = id
		state.name = String(names.get(id, id.to_upper()))
		state.mons = parse_team(String(teams.get(id, "")))
		_sides[id] = state
	var lines: PackedStringArray = PackedStringArray(["|init|battle", "|gametype|" + format])
	for id: String in ["p1", "p2"]:
		lines.append("|player|%s|%s||" % [id, _sides[id].name])
		lines.append("|teamsize|%s|%d" % [id, _sides[id].mons.size()])
	lines.append("|gen|9")
	if team_preview:
		lines.append("|clearpoke")
		for id: String in ["p1", "p2"]:
			for mon: Mon in _sides[id].mons:
				lines.append("|poke|%s|%s|" % [id, mon.details()])
		lines.append("|teampreview")
		_phase = "preview"
		for id: String in ["p1", "p2"]:
			_send_request(id, {"teamPreview": true, "maxChosenTeamSize": _sides[id].mons.size()})
		_emit(lines)
		return
	_begin(lines)


func choose(side: String, choice: String) -> void:
	_enter()
	var state: SideState = _sides.get(side)
	if state == null or is_ended:
		return
	if state.request.is_empty() or state.request.get("wait", false) == true:
		choice_rejected.emit(side, "[Invalid choice] Can't do anything: It's not your turn")
		return
	if state.chose:
		choice_rejected.emit(side, "[Invalid choice] Can't do anything: You already chose; undo first")
		return
	var error: String = _validate(state, choice)
	if not error.is_empty():
		choice_rejected.emit(side, error)
		return
	state.chose = true
	var other: SideState = _sides[_other(side)]
	if other.chose or other.request.get("wait", false) == true:
		_resolve()


func undo(side: String) -> void:
	_enter()
	var state: SideState = _sides.get(side)
	if state != null and state.chose and not is_ended:
		state.chose = false
		state.choice = PackedStringArray()


## Ends the battle as Showdown's `>forfeit` does. Not part of the contract: subclasses expose it as
## `forfeit` to test backends that have one.
func scripted_forfeit(side: String) -> void:
	_enter()
	if is_ended:
		return
	var lines: PackedStringArray = PackedStringArray(["|message|%s forfeited." % _sides[side].name])
	_win(_other(side), lines)
	_emit(lines)


func is_waiting_for(side: String) -> bool:
	var state: SideState = _sides.get(side)
	return state != null and not state.chose and not state.request.is_empty() and state.request.get("wait", false) != true


func turn() -> int:
	return _turn


func raw_log() -> PackedStringArray:
	return _log.duplicate()


static func parse_team(text: String) -> Array[Mon]:
	var result: Array[Mon] = []
	for block: String in text.strip_edges().split("\n\n", false):
		var lines: PackedStringArray = block.strip_edges().split("\n", false)
		if lines.is_empty():
			continue
		var mon: Mon = Mon.new()
		var head: String = lines[0].strip_edges()
		var at: int = head.find(" @ ")
		if at >= 0:
			mon.item = head.substr(at + 3).strip_edges()
			head = head.substr(0, at).strip_edges()
		var paren: int = head.find(" (")
		if paren >= 0:
			mon.name = head.substr(0, paren)
			mon.species = head.substr(paren + 2).trim_suffix(")")
		else:
			mon.name = head
			mon.species = head
		for i: int in range(1, lines.size()):
			var line: String = lines[i].strip_edges()
			if line.begins_with("- "):
				mon.moves.append(line.substr(2))
			elif line.begins_with("Ability: "):
				mon.ability = line.substr(9)
			elif line.begins_with("Level: "):
				mon.level = int(line.substr(7))
		mon.max_hp = 150 + absi(mon.species.hash()) % 200
		if mon.max_hp == 100:
			mon.max_hp = 101
		mon.hp = mon.max_hp
		if mon.moves.is_empty():
			mon.moves.append("Tackle")
		result.append(mon)
	return result


func _enter() -> void:
	calls += 1
	if OS.get_thread_caller_id() == OS.get_main_thread_id():
		main_thread_calls += 1


func _other(side: String) -> String:
	return "p2" if side == "p1" else "p1"


func _begin(lines: PackedStringArray) -> void:
	_phase = "battle"
	lines.append("|start")
	for id: String in ["p1", "p2"]:
		for slot: int in mini(_slots, _sides[id].mons.size()):
			_switch_lines(id, slot, lines, "switch")
	_next_turn(lines)


func _slot_ident(side: String, slot: int, mon: Mon) -> String:
	return "%s%s: %s" % [side, "ab"[slot], mon.name]


func _switch_lines(side: String, slot: int, lines: PackedStringArray, kind: String) -> void:
	var mon: Mon = _sides[side].mons[slot]
	var head: String = "|%s|%s|%s|" % [kind, _slot_ident(side, slot, mon), mon.details()]
	lines.append("|split|" + side)
	lines.append(head + mon.condition())
	lines.append(head + mon.public_condition())


func _validate(state: SideState, choice: String) -> String:
	var request: Dictionary = state.request
	var parts: PackedStringArray = PackedStringArray()
	if choice == "default":
		parts = _default_choice(state)
	else:
		for part: String in choice.split(","):
			parts.append(part.strip_edges())
	if request.get("teamPreview", false) == true:
		if parts.size() != 1 or not parts[0].begins_with("team "):
			return "[Invalid choice] Can't choose for Team Preview: You must choose a team order"
		state.choice = parts
		return ""
	if parts.size() > _slots:
		return "[Invalid choice] Can't make choices: You sent more choices than unfainted Pokémon."
	var force: Array = request.get("forceSwitch", [])
	var switched: Array[int] = []
	var result: PackedStringArray = PackedStringArray()
	for slot: int in _slots:
		var part: String = parts[slot] if slot < parts.size() else "pass"
		var words: PackedStringArray = part.split(" ", false)
		var mon: Mon = state.mons[slot] if slot < state.mons.size() else null
		var action: String = words[0] if not words.is_empty() else ""
		if not force.is_empty():
			if action == "pass" and (slot >= force.size() or force[slot] != true or _bench(state).is_empty()):
				result.append("pass")
				continue
			if action != "switch":
				return "[Invalid choice] Can't move: You need a switch response"
		elif mon == null or mon.hp <= 0:
			if action != "pass":
				return "[Invalid choice] Can't do anything: Your Pokémon in slot %d has fainted" % (slot + 1)
			result.append("pass")
			continue
		match action:
			"move":
				if words.size() < 2 or not words[1].is_valid_int():
					return "[Invalid choice] Can't move: Missing move number"
				var index: int = int(words[1])
				if index < 1 or index > mon.moves.size():
					return "[Invalid choice] Can't move: Your %s doesn't have a move %d" % [mon.name, index]
				var target: int = 0
				for w: int in range(2, words.size()):
					if words[w].is_valid_int():
						target = int(words[w])
					elif words[w] != "terastallize" and words[w] != "mega" and words[w] != "dynamax":
						return "[Invalid choice] Can't move: Unrecognized word %s" % words[w]
				if _slots == 2:
					if target == 0:
						return "[Invalid choice] Can't move: %s needs a target" % mon.moves[index - 1]
					if target == -(slot + 1) or absi(target) > 2:
						return "[Invalid choice] Can't move: Invalid target for %s" % mon.moves[index - 1]
				elif target != 0:
					return "[Invalid choice] Can't move: You can't choose a target for %s" % mon.moves[index - 1]
				result.append("move %d %d" % [index, target])
			"switch":
				if words.size() < 2 or not words[1].is_valid_int():
					return "[Invalid choice] Can't switch: Missing switch target"
				var to: int = int(words[1])
				if to < 1 or to > state.mons.size():
					return "[Invalid choice] Can't switch: You do not have a Pokémon in slot %d to switch to" % to
				if to <= _slots:
					return "[Invalid choice] Can't switch: You can't switch to an active Pokémon"
				if state.mons[to - 1].hp <= 0:
					return "[Invalid choice] Can't switch: You can't switch to a fainted Pokémon"
				if switched.has(to):
					return "[Invalid choice] Can't switch: The Pokémon in slot %d can only switch in once" % to
				switched.append(to)
				result.append("switch %d" % to)
			"pass":
				return "[Invalid choice] Can't pass: Your Pokémon must act"
			_:
				return "[Invalid choice] Unrecognized choice: %s" % part
	state.choice = result
	return ""


func _default_choice(state: SideState) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	if state.request.get("teamPreview", false) == true:
		result.append("team 123456")
		return result
	var force: Array = state.request.get("forceSwitch", [])
	var bench: Array[int] = _bench(state)
	for slot: int in _slots:
		if not force.is_empty():
			if slot < force.size() and force[slot] == true and not bench.is_empty():
				result.append("switch %d" % bench.pop_front())
			else:
				result.append("pass")
		elif slot < state.mons.size() and state.mons[slot].hp > 0:
			result.append("move 1 1" if _slots == 2 else "move 1")
		else:
			result.append("pass")
	return result


func _bench(state: SideState) -> Array[int]:
	var result: Array[int] = []
	for i: int in range(_slots, state.mons.size()):
		if state.mons[i].hp > 0:
			result.append(i + 1)
	return result


func _resolve() -> void:
	if turn_delay_ms > 0:
		OS.delay_msec(turn_delay_ms)
	var lines: PackedStringArray = PackedStringArray()
	if _phase == "preview":
		for id: String in ["p1", "p2"]:
			var state: SideState = _sides[id]
			var order: String = state.choice[0].substr(5)
			var reordered: Array[Mon] = []
			for c: String in order.split(""):
				var index: int = int(c) - 1
				if index >= 0 and index < state.mons.size() and not reordered.has(state.mons[index]):
					reordered.append(state.mons[index])
			for mon: Mon in state.mons:
				if not reordered.has(mon):
					reordered.append(mon)
			state.mons = reordered
			_reset(state)
		_begin(lines)
		return
	var forced: bool = false
	for id: String in ["p1", "p2"]:
		forced = forced or not (_sides[id].request.get("forceSwitch", []) as Array).is_empty()
	for id: String in ["p1", "p2"]:
		var state: SideState = _sides[id]
		for slot: int in state.choice.size():
			if state.choice[slot].begins_with("switch "):
				var to: int = int(state.choice[slot].substr(7)) - 1
				var swap: Mon = state.mons[slot]
				state.mons[slot] = state.mons[to]
				state.mons[to] = swap
				_switch_lines(id, slot, lines, "switch")
	if not forced:
		var order: Array[String] = ["p1", "p2"]
		if _rng.randi_range(0, 1) == 1:
			order.reverse()
		for id: String in order:
			var state: SideState = _sides[id]
			for slot: int in state.choice.size():
				if state.choice[slot].begins_with("move ") and not is_ended:
					_use_move(id, slot, state.choice[slot], lines)
	for id: String in ["p1", "p2"]:
		_reset(_sides[id])
	if is_ended:
		_emit(lines)
		return
	var needs: Dictionary[String, Array] = {}
	for id: String in ["p1", "p2"]:
		var state: SideState = _sides[id]
		var flags: Array = []
		var any: bool = false
		var bench: int = _bench(state).size()
		for slot: int in _slots:
			var empty: bool = slot < state.mons.size() and state.mons[slot].hp <= 0 and bench > 0
			if empty:
				bench -= 1
			flags.append(empty)
			any = any or empty
		if any:
			needs[id] = flags
	if needs.is_empty():
		_next_turn(lines)
		return
	lines.append("|upkeep")
	for id: String in ["p1", "p2"]:
		if needs.has(id):
			_send_request(id, {"forceSwitch": needs[id]})
		else:
			_send_request(id, {"wait": true})
	_emit(lines)


func _use_move(side: String, slot: int, choice: String, lines: PackedStringArray) -> void:
	var state: SideState = _sides[side]
	var mon: Mon = state.mons[slot]
	if mon.hp <= 0:
		return
	var words: PackedStringArray = choice.split(" ")
	var move: String = mon.moves[int(words[1]) - 1]
	var target_side: String = _other(side)
	var target_slot: int = 0
	if _slots == 2:
		var target: int = int(words[2])
		if target < 0:
			target_side = side
			target_slot = -target - 1
		else:
			target_slot = target - 1
	var foe: SideState = _sides[target_side]
	if foe.mons[target_slot].hp <= 0 and target_side != side:
		target_slot = 1 - target_slot if _slots == 2 else 0
	var victim: Mon = foe.mons[target_slot]
	if victim.hp <= 0:
		lines.append("|move|%s|%s||[notarget]" % [_slot_ident(side, slot, mon), move])
		return
	lines.append("|move|%s|%s|%s" % [_slot_ident(side, slot, mon), move, _slot_ident(target_side, target_slot, victim)])
	victim.hp = maxi(0, victim.hp - _rng.randi_range(victim.max_hp / 5, victim.max_hp * 3 / 5))
	var head: String = "|-damage|%s|" % _slot_ident(target_side, target_slot, victim)
	lines.append("|split|" + target_side)
	lines.append(head + victim.condition())
	lines.append(head + victim.public_condition())
	if victim.hp <= 0:
		lines.append("|faint|" + _slot_ident(target_side, target_slot, victim))
		var alive: bool = false
		for m: Mon in foe.mons:
			alive = alive or m.hp > 0
		if not alive:
			_win(side if target_side != side else _other(side), lines)


func _win(side: String, lines: PackedStringArray) -> void:
	is_ended = true
	winner = _sides[side].name
	lines.append("|win|" + winner)
	for id: String in ["p1", "p2"]:
		_sides[id].request = {}


func _reset(state: SideState) -> void:
	state.chose = false
	state.choice = PackedStringArray()


func _next_turn(lines: PackedStringArray) -> void:
	_turn += 1
	lines.append("|upkeep")
	lines.append("|turn|%d" % _turn)
	for id: String in ["p1", "p2"]:
		var state: SideState = _sides[id]
		var active: Array = []
		for slot: int in _slots:
			var moves: Array = []
			if slot < state.mons.size():
				for move: String in state.mons[slot].moves:
					moves.append({"move": move, "id": move.to_lower().replace(" ", ""), "pp": 16, "maxpp": 16,
						"target": MOVE_TARGET_DOUBLES if _slots == 2 else "normal", "disabled": false})
			active.append({"moves": moves, "canTerastallize": "Normal"})
		_send_request(id, {"active": active})
	_emit(lines)


func _send_request(side: String, data: Dictionary) -> void:
	var state: SideState = _sides[side]
	_rqid += 1
	data["rqid"] = _rqid
	var pokemon: Array = []
	for i: int in state.mons.size():
		var mon: Mon = state.mons[i]
		var moves: Array = []
		for move: String in mon.moves:
			moves.append(move.to_lower().replace(" ", ""))
		pokemon.append({"ident": "%s: %s" % [side, mon.name], "details": mon.details(), "condition": mon.condition(),
			"active": i < _slots and _phase == "battle", "stats": {"atk": 100, "def": 100, "spa": 100, "spd": 100, "spe": 100},
			"moves": moves, "baseAbility": mon.ability.to_lower(), "item": mon.item.to_lower().replace(" ", ""),
			"pokeball": "pokeball", "teraType": "Normal"})
	data["side"] = {"name": state.name, "id": side, "pokemon": pokemon}
	state.request = data
	request.emit(side, TBattleRequest.from_dict(side, data))


func _emit(lines: PackedStringArray) -> void:
	_log.append_array(lines)
	var events: Array[TBattleEvent] = []
	var i: int = 0
	while i < lines.size():
		var text: String = lines[i]
		if text.begins_with("|split|") and i + 2 < lines.size():
			var secret: TBattleEvent = TBattleEvent.parse(lines[i + 1])
			secret.private_side = text.substr(7)
			secret.public_event = TBattleEvent.parse(lines[i + 2])
			events.append(secret)
			i += 3
			continue
		events.append(TBattleEvent.parse(text))
		i += 1
	update.emit(events)
	if is_ended:
		ended.emit(winner)
