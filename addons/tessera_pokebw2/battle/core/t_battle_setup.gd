class_name TBattleSetup
extends Resource
## Everything a battle starts from: format, one team per side, seed, options, player names and who
## sits in each seat. With the ordered choices of a `TBattleRecord` it is enough to replay a battle.

enum Seat { LOCAL, AI, REMOTE }

const SIDES: PackedStringArray = ["p1", "p2"]

@export var format: String = TBattleBackend.SINGLES
@export var teams: Dictionary[String, String] = {}
@export var names: Dictionary[String, String] = {}
@export var seats: Dictionary[String, Seat] = {}
@export var battle_seed: String = ""
@export var options: Dictionary = {}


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


static func random_seed() -> String:
	return "sodium," + Crypto.new().generate_random_bytes(16).hex_encode()


func _set_names(name_1: String, name_2: String) -> void:
	if not name_1.is_empty():
		names["p1"] = name_1
	if not name_2.is_empty():
		names["p2"] = name_2


func seat_of(side: String) -> Seat:
	return seats.get(side, Seat.LOCAL)


func name_of(side: String) -> String:
	var value: String = names.get(side, "")
	return value if not value.is_empty() else side.to_upper()


func other_side(side: String) -> String:
	return "p2" if side == "p1" else "p1"


func is_valid() -> bool:
	if format != TBattleBackend.SINGLES and format != TBattleBackend.DOUBLES:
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
	return setup
