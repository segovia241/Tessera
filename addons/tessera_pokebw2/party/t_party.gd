class_name TParty
extends RefCounted
## The Pokémon the player carries, up to six, in order. `TParty.current()` is the party of the
## game in progress (the one the save section `pokebw2.party` reads and writes).

signal changed

const MAX_SIZE: int = 6

var members: Array[TPokemon] = []


## The party of the game in progress.
static func current() -> TParty:
	return TPartySection.shared().party


static func from_list(list: Array[TPokemon]) -> TParty:
	var party: TParty = TParty.new()
	for pokemon: TPokemon in list:
		party.add(pokemon)
	return party


## Reads a Showdown packed team ("entry]entry"). Entries that are not valid are skipped.
static func from_packed(team: String) -> TParty:
	var party: TParty = TParty.new()
	for entry: String in team.split("]", false):
		var pokemon: TPokemon = TPokemon.from_packed(entry)
		if pokemon != null:
			party.add(pokemon)
	return party


static func from_data(list: Variant) -> TParty:
	var party: TParty = TParty.new()
	if list is Array:
		for entry: Variant in list as Array:
			if entry is Dictionary:
				var pokemon: TPokemon = TPokemon.from_dict(entry as Dictionary)
				if pokemon != null:
					party.add(pokemon)
	return party


func size() -> int:
	return members.size()


func is_empty() -> bool:
	return members.is_empty()


func is_full() -> bool:
	return members.size() >= MAX_SIZE


func has_index(index: int) -> bool:
	return index >= 0 and index < members.size()


## The Pokémon at `index`, or null.
func at(index: int) -> TPokemon:
	return members[index] if has_index(index) else null


func index_of(pokemon: TPokemon) -> int:
	return members.find(pokemon)


## Adds at the end. False when the party is full, or the Pokémon is null or already in it.
func add(pokemon: TPokemon) -> bool:
	if pokemon == null or is_full() or members.has(pokemon):
		return false
	members.append(pokemon)
	changed.emit()
	return true


## Takes out and returns the Pokémon at `index` (null when there is none).
func remove(index: int) -> TPokemon:
	if not has_index(index):
		return null
	var pokemon: TPokemon = members[index]
	members.remove_at(index)
	changed.emit()
	return pokemon


func swap(a: int, b: int) -> bool:
	if a == b or not has_index(a) or not has_index(b):
		return false
	var pokemon: TPokemon = members[a]
	members[a] = members[b]
	members[b] = pokemon
	changed.emit()
	return true


## Moves the Pokémon at `from` so it ends at `to`, shifting the ones between.
func move(from: int, to: int) -> bool:
	if from == to or not has_index(from) or not has_index(to):
		return false
	var pokemon: TPokemon = members[from]
	members.remove_at(from)
	members.insert(to, pokemon)
	changed.emit()
	return true


func clear() -> void:
	if members.is_empty():
		return
	members.clear()
	changed.emit()


## Index of the first Pokémon that can fight, -1 when none can.
func first_able() -> int:
	for i: int in members.size():
		if members[i].is_able():
			return i
	return -1


func able_count() -> int:
	var count: int = 0
	for pokemon: TPokemon in members:
		if pokemon.is_able():
			count += 1
	return count


func heal_all() -> void:
	for pokemon: TPokemon in members:
		pokemon.heal()
	changed.emit()


## The party as a Showdown packed team. Eggs are left out; `only_able` also leaves out the fainted.
func to_packed(only_able: bool = false) -> String:
	var entries: PackedStringArray = PackedStringArray()
	for index: int in battle_indices(only_able):
		entries.append(members[index].to_packed())
	return "]".join(entries)


## The party indices `to_packed` writes, in order: entry `i` of the team is member `result[i]`.
func battle_indices(only_able: bool = false) -> PackedInt32Array:
	var result: PackedInt32Array = PackedInt32Array()
	for i: int in members.size():
		if members[i].egg or (only_able and not members[i].is_able()):
			continue
		result.append(i)
	return result


## Writes back what a battle changed, from a request of the player's side: HP and status of every
## member, and the PP of the active ones (a request only lists the moves of the active Pokémon).
## `indices` is `battle_indices()` as it was when the battle started; members are matched to the
## request by what cannot change in battle (name, species, level, gender, moves). Returns how many
## were matched.
func apply_battle_request(request: TBattleRequest, indices: PackedInt32Array = PackedInt32Array()) -> int:
	if request == null:
		return 0
	var pool: PackedInt32Array = indices if not indices.is_empty() else battle_indices()
	var free: Array[int] = []
	for index: int in pool:
		if has_index(index):
			free.append(index)
	var matched: int = 0
	var active_slot: int = 0
	for member: TBattleRequest.TeamMember in request.team:
		var slot: int = -1
		if member.active:
			slot = active_slot
			active_slot += 1
		if member.partner:
			continue
		var found: int = _match(member, free)
		if found < 0:
			continue
		free.erase(found)
		matched += 1
		var pokemon: TPokemon = members[found]
		pokemon.hp = 0 if member.fainted else clampi(member.hp, 0, pokemon.max_hp())
		pokemon.status = member.status if TPokemon.STATUSES.has(member.status) and not member.fainted else ""
		if slot >= 0 and slot < request.active.size():
			_apply_pp(pokemon, request.active[slot])
	if matched > 0:
		changed.emit()
	return matched


func to_data() -> Array:
	var list: Array = []
	for pokemon: TPokemon in members:
		list.append(pokemon.to_dict())
	return list


## Small data for a Continue screen: one entry per member.
func summary() -> Array:
	var list: Array = []
	for pokemon: TPokemon in members:
		list.append({"species": BattleUtils.to_id(pokemon.base_species()), "form": pokemon.form(), "shiny": pokemon.shiny,
			"level": pokemon.level, "female": pokemon.gender == "F", "egg": pokemon.egg})
	return list


func _match(member: TBattleRequest.TeamMember, free: Array[int]) -> int:
	var best: int = -1
	var best_score: int = 0
	for index: int in free:
		var pokemon: TPokemon = members[index]
		if pokemon.level != member.level:
			continue
		var score: int = 1
		if pokemon.display_name() == member.name:
			score += 4
		if BattleUtils.to_id(pokemon.base_species()) == BattleUtils.to_id(member.species.get_slice("-", 0)):
			score += 4
		if (pokemon.gender if pokemon.gender != "N" else "") == member.gender:
			score += 1
		if pokemon.shiny == member.shiny:
			score += 1
		var same_moves: bool = pokemon.moves.size() == member.moves.size()
		for known_move: String in member.moves:
			same_moves = same_moves and pokemon.moves.has(BattleUtils.to_id(known_move))
		if same_moves:
			score += 2
		if score > best_score:
			best_score = score
			best = index
	return best if best_score >= 9 else -1


func _apply_pp(pokemon: TPokemon, active: TBattleRequest.ActiveSlot) -> void:
	for option: TBattleRequest.MoveOption in active.moves:
		var index: int = pokemon.moves.find(BattleUtils.to_id(option.id))
		if index >= 0 and index < pokemon.move_pp.size() and option.max_pp > 0:
			var own_max: int = pokemon.move_max_pp(index)
			pokemon.move_pp[index] = clampi(own_max - (option.max_pp - option.pp), 0, own_max)
