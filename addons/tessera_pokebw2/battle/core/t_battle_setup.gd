class_name TBattleSetup
extends Resource
## Everything a battle starts from: format, one team per side, seed, options, player names and who
## sits in each seat. With the ordered choices of a `TBattleRecord` it is enough to replay a battle.
##
## Partners: two players may share one doubles side. `partner_teams` then holds one team per
## partner seat ("p1a", "p1b"), `seats` and `names` are keyed by those seats, and the side's team
## in `teams` is built from them by `merge_partner_teams()` (the session calls it): partner a's
## first member, partner b's first member (the two leads), then a's other members, then b's.

enum Seat { LOCAL, AI, REMOTE }

const SIDES: PackedStringArray = ["p1", "p2"]
const PARTNER_LETTERS: String = "ab"

@export var format: String = TBattleBackend.SINGLES
@export var teams: Dictionary[String, String] = {}
@export var names: Dictionary[String, String] = {}
@export var seats: Dictionary[String, Seat] = {}
@export var battle_seed: String = ""
@export var options: Dictionary = {}
## Partner seat ("p1a", "p1b") to that partner's own team (Showdown export or packed text).
@export var partner_teams: Dictionary[String, String] = {}
## How many Pokémon each partner may bring.
@export var partner_team_size: int = 3


static func vs_ai(player_team: String, ai_team: String, battle_format: String = TBattleBackend.SINGLES,
		player_name: String = "", ai_name: String = "") -> TBattleSetup:
	var setup: TBattleSetup = TBattleSetup.new()
	setup.format = battle_format
	setup.teams = {"p1": player_team, "p2": ai_team}
	setup.seats = {"p1": Seat.LOCAL, "p2": Seat.AI}
	setup._set_names(player_name, ai_name)
	return setup


static func hot_seat(team_1: String, team_2: String, battle_format: String = TBattleBackend.SINGLES,
		name_1: String = "", name_2: String = "") -> TBattleSetup:
	var setup: TBattleSetup = TBattleSetup.new()
	setup.format = battle_format
	setup.teams = {"p1": team_1, "p2": team_2}
	setup.seats = {"p1": Seat.LOCAL, "p2": Seat.LOCAL}
	setup._set_names(name_1, name_2)
	return setup


## Two players on p1 ("p1a" with `team_a`, "p1b" with `team_b`), each playing one slot of a doubles
## side, against the computer on p2.
static func team_vs_ai(team_a: String, team_b: String, ai_team: String, name_a: String = "",
		name_b: String = "", ai_name: String = "") -> TBattleSetup:
	var setup: TBattleSetup = TBattleSetup.new()
	setup.format = TBattleBackend.DOUBLES
	setup.partner_teams = {"p1a": team_a, "p1b": team_b}
	setup.teams = {"p2": ai_team}
	setup.seats = {"p1a": Seat.LOCAL, "p1b": Seat.LOCAL, "p2": Seat.AI}
	if not name_a.is_empty():
		setup.names["p1a"] = name_a
	if not name_b.is_empty():
		setup.names["p1b"] = name_b
	if not ai_name.is_empty():
		setup.names["p2"] = ai_name
	setup.merge_partner_teams()
	return setup


static func side_of(seat: String) -> String:
	return seat.substr(0, 2)


## The members of a team text, one entry each (export blocks or packed entries).
static func team_members(team: String) -> PackedStringArray:
	var text: String = team.strip_edges()
	var result: PackedStringArray = PackedStringArray()
	if text.is_empty():
		return result
	if text.contains("|"):
		for entry: String in text.split("]"):
			if not entry.strip_edges().is_empty():
				result.append(entry.strip_edges())
		return result
	var block: PackedStringArray = PackedStringArray()
	for line: String in text.split("\n"):
		if line.strip_edges().is_empty():
			if not block.is_empty():
				result.append("\n".join(block))
				block.clear()
			continue
		block.append(line.strip_edges(false, true))
	if not block.is_empty():
		result.append("\n".join(block))
	return result


static func join_members(members: PackedStringArray) -> String:
	var packed: bool = false
	var exported: bool = false
	for member: String in members:
		if member.contains("|"):
			packed = true
		else:
			exported = true
	if packed and exported:
		var converted: PackedStringArray = PackedStringArray()
		for member: String in members:
			converted.append(member if member.contains("|") else TShowdownEngine.pack_team(member))
		return "]".join(converted)
	return "]".join(members) if packed else "\n\n".join(members)


static func random_seed() -> String:
	return "sodium," + Crypto.new().generate_random_bytes(16).hex_encode()


func _set_names(name_1: String, name_2: String) -> void:
	if not name_1.is_empty():
		names["p1"] = name_1
	if not name_2.is_empty():
		names["p2"] = name_2


func seat_of(seat: String) -> Seat:
	return seats.get(seat, Seat.LOCAL)


func name_of(seat: String) -> String:
	var value: String = names.get(seat, "")
	if not value.is_empty():
		return value
	if has_partners(seat):
		var partner_names: PackedStringArray = PackedStringArray()
		for partner: String in partner_seats(seat):
			partner_names.append(name_of(partner))
		return " & ".join(partner_names)
	return seat.to_upper()


func has_partners(side: String) -> bool:
	return not partner_seats(side).is_empty()


## The partner seats of `side` in slot order ("p1a", "p1b"), or none.
func partner_seats(side: String) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for i: int in PARTNER_LETTERS.length():
		var seat: String = side + PARTNER_LETTERS[i]
		if partner_teams.has(seat):
			result.append(seat)
	return result


## Every seat of the battle: a side, or its partner seats when it has them.
func seat_ids() -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for side: String in SIDES:
		if has_partners(side):
			result.append_array(partner_seats(side))
		else:
			result.append(side)
	return result


func has_seat(seat: String) -> bool:
	return seat_ids().has(seat)


## The active slot a seat starts with: [0] for "p1a", [1] for "p1b", none for a whole side.
func initial_slots(seat: String) -> PackedInt32Array:
	var result: PackedInt32Array = PackedInt32Array()
	if seat.length() == 3 and partner_teams.has(seat):
		result.append(PARTNER_LETTERS.find(seat[2]))
	return result


## Team position (1-based, in the merged side team) to the partner seat it belongs to.
func partner_owners(side: String) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	var seats_of: PackedStringArray = partner_seats(side)
	var counts: Array[int] = []
	for seat: String in seats_of:
		counts.append(team_members(partner_teams[seat]).size())
	for i: int in seats_of.size():
		if counts[i] > 0:
			result.append(seats_of[i])
	for i: int in seats_of.size():
		for j: int in range(1, counts[i]):
			result.append(seats_of[i])
	return result


## Builds `teams[side]` of every side with partners: the leads first, then the rest of each team.
func merge_partner_teams() -> void:
	for side: String in SIDES:
		var seats_of: PackedStringArray = partner_seats(side)
		if seats_of.is_empty():
			continue
		var all: Array[PackedStringArray] = []
		for seat: String in seats_of:
			all.append(team_members(partner_teams[seat]))
		var merged: PackedStringArray = PackedStringArray()
		for members: PackedStringArray in all:
			if not members.is_empty():
				merged.append(members[0])
		for members: PackedStringArray in all:
			merged.append_array(members.slice(1))
		teams[side] = join_members(merged)


func other_side(side: String) -> String:
	return "p2" if side == "p1" else "p1"


func is_valid() -> bool:
	if format != TBattleBackend.SINGLES and format != TBattleBackend.DOUBLES:
		return false
	for side: String in SIDES:
		var seats_of: PackedStringArray = partner_seats(side)
		if seats_of.is_empty():
			continue
		if format != TBattleBackend.DOUBLES or seats_of.size() != 2:
			return false
		for seat: String in seats_of:
			var count: int = team_members(partner_teams[seat]).size()
			if count < 1 or count > partner_team_size:
				return false
	for side: String in SIDES:
		if String(teams.get(side, "")).strip_edges().is_empty():
			return false
	return true


func backend_options() -> Dictionary:
	var result: Dictionary = options.duplicate(true)
	var all_names: Dictionary = {}
	for side: String in SIDES:
		all_names[side] = name_of(side)
	result["names"] = all_names
	return result


func copy() -> TBattleSetup:
	var setup: TBattleSetup = TBattleSetup.new()
	setup.format = format
	setup.teams = teams.duplicate()
	setup.names = names.duplicate()
	setup.seats = seats.duplicate()
	setup.battle_seed = battle_seed
	setup.options = options.duplicate(true)
	setup.partner_teams = partner_teams.duplicate()
	setup.partner_team_size = partner_team_size
	return setup
