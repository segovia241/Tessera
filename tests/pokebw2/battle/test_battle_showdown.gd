extends TTest

const FIXTURES: String = "res://tests/pokebw2/battle/fixtures/showdown"
const FULL_ENV: String = "TESSERA_BATTLE_FULL"
const FILTER_ENV: String = "TESSERA_BATTLE_FILTER"
const FULL_TIME_LIMIT: float = 900.0
const SUBSET: PackedStringArray = [
	"singles_001", "singles_002", "singles_003", "singles_004", "singles_005",
	"doubles_001", "doubles_002", "doubles_003", "doubles_004", "doubles_005",
	"mech_mega_rayquaza", "mech_mega_charizarditex", "mech_doubles_mega_charizarditey", "mech_doubles_mega_kangaskhanite",
	"mech_primal_groudon", "mech_doubles_primal_kyogre",
	"mech_z_electriumz", "mech_z_fairiumz_status", "mech_doubles_z_aloraichiumz", "mech_z_ultranecroziumz",
	"mech_ultra_dawnwings", "mech_doubles_ultra_duskmane",
	"mech_dynamax_garchomp", "mech_doubles_dynamax_garchomp_status",
	"mech_gmax_charizard", "mech_doubles_gmax_gengar",
	"mech_tera_stellar", "mech_tera_ogerponhearthflame", "mech_doubles_tera_terapagos", "mech_doubles_tera_ogerpon",
]

var _rejected: Array[int] = []
var _input_index: int = -1
var _requests: int = 0
var _private_pairs: int = 0


func _initialize() -> void:
	if OS.get_environment(FULL_ENV) == "1" and OS.get_environment(TIME_LIMIT_ENV).is_empty():
		time_limit = FULL_TIME_LIMIT
	super()


func run() -> void:
	var files: PackedStringArray = _fixture_files()
	check(not files.is_empty(), "fixtures found")
	var passed: int = 0
	var started: int = Time.get_ticks_msec()
	for file: String in files:
		if _replay(FIXTURES.path_join(file)):
			passed += 1
		await process_frame
	print("%d/%d battles identical to Showdown (%.1f s)" % [passed, files.size(), (Time.get_ticks_msec() - started) / 1000.0])
	check_eq(passed, files.size(), "battles identical to Showdown")
	check(_requests > 0, "requests emitted")
	check(_private_pairs > 0, "split lines paired")
	_check_forfeit_and_requests()
	TShowdownEngine.release_caches()


func _check_forfeit_and_requests() -> void:
	var team: String = "Pikachu||lightball|static|thunderbolt,quickattack||||||50|]Eevee||||tackle||||||50|"
	var engine: TShowdownEngine = TShowdownEngine.new()
	var rqids: Dictionary[String, int] = {}
	var increasing: Array[bool] = [true]
	engine.request.connect(func(side: String, battle_request: TBattleRequest) -> void:
		if rqids.has(side) and battle_request.rqid <= rqids[side]:
			increasing[0] = false
		rqids[side] = battle_request.rqid)
	var winners: Array[String] = []
	engine.ended.connect(func(winner: String) -> void: winners.append(winner))
	var switches: Array[TBattleEvent] = []
	engine.update.connect(func(events: Array[TBattleEvent]) -> void:
		for e: TBattleEvent in events:
			if e.type == "switch":
				switches.append(e))
	engine.start(TBattleBackend.SINGLES, {"p1": team, "p2": team}, "sodium," + "0123456789abcdef".repeat(2))
	check(engine.is_waiting_for("p1") and engine.is_waiting_for("p2"), "both sides asked at team preview")
	engine.choose("p1", "default")
	engine.choose("p2", "default")
	engine.choose("p1", "move 1")
	engine.choose("p2", "move 2")
	check(engine.turn() >= 1, "battle with a sodium seed runs")
	var hidden: bool = not switches.is_empty()
	for e: TBattleEvent in switches:
		var own: String = e.arg(2)
		var foe: String = e.seen_by("p2" if e.private_side == "p1" else "p1").arg(2)
		hidden = hidden and e.is_private() and own != foe and foe.ends_with("/100")
	check(hidden, "the other side sees HP as a percentage, only the owner the exact HP (Showdown's custom game reports it exactly)")
	switches.clear()
	check(increasing[0], "rqid increases")
	engine.forfeit("p1")
	check(engine.is_ended, "forfeit ends the battle")
	check_eq(winners, ["P2"] as Array[String], "forfeit winner")
	check_eq(engine.winner_side, "p2", "forfeit winner side")
	check(not engine.is_waiting_for("p2"), "no requests after the end")


func _fixture_files() -> PackedStringArray:
	var all: PackedStringArray = PackedStringArray()
	for file: String in DirAccess.get_files_at(FIXTURES):
		if file.ends_with(".json"):
			all.append(file)
	all.sort()
	var filter: String = OS.get_environment(FILTER_ENV)
	if not filter.is_empty():
		return PackedStringArray(Array(all).filter(func(file: String) -> bool: return file.contains(filter)))
	if OS.get_environment(FULL_ENV) == "1":
		return all
	var subset: PackedStringArray = PackedStringArray()
	for name: String in SUBSET:
		check(all.has(name + ".json"), "subset fixture %s exists" % name)
		subset.append(name + ".json")
	return subset


func _replay(path: String) -> bool:
	var name: String = path.get_file()
	var fixture: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var inputs: Array = fixture["inputLog"]
	var options: Dictionary = fixture.get("options", {})
	var start: Dictionary = JSON.parse_string(String(inputs[0]).substr(7))
	var full_format: String = String(start["formatid"])
	var base_format: String = full_format.get_slice("@@@", 0)
	var battle_format: String = TBattleBackend.DOUBLES if base_format == TShowdownEngine.DOUBLES_FORMAT else TBattleBackend.SINGLES
	var teams: Dictionary[String, String] = {}
	var names: Dictionary = {}
	var index: int = 1
	while index < inputs.size() and String(inputs[index]).begins_with(">player "):
		var parts: PackedStringArray = String(inputs[index]).substr(8).split(" ", true, 1)
		var player: Dictionary = JSON.parse_string(parts[1])
		teams[parts[0]] = String(player["team"])
		names[parts[0]] = player["name"]
		index += 1
	JS.errors.clear()
	_rejected.clear()
	var engine: TShowdownEngine = TShowdownEngine.new()
	engine.choice_rejected.connect(_on_rejected)
	engine.request.connect(_on_request)
	engine.update.connect(_on_update)
	_input_index = 0
	engine.start(battle_format, teams, String(start["seed"]), {"names": names, "dynamax": bool(options.get("dynamax", false)),
		"mega_rayquaza": bool(options.get("mega_rayquaza", false)), "exact_hp": true})
	if engine.showdown_format != full_format:
		print("  FAIL %s: format %s instead of %s" % [name, engine.showdown_format, full_format])
		return false
	for i: int in range(index, inputs.size()):
		_input_index = i
		var line: String = String(inputs[i])
		var space: int = line.find(" ")
		engine.choose(line.substr(1, space - 1), line.substr(space + 1))
	engine.close()
	var got: Array = Array(engine.raw_log()).filter(func(text: String) -> bool: return not text.begins_with("|t:|"))
	var want: Array = (fixture["log"] as Array).filter(func(text: Variant) -> bool: return not String(text).begins_with("|t:|"))
	for i: int in maxi(got.size(), want.size()):
		var got_line: String = String(got[i]) if i < got.size() else "<end>"
		var want_line: String = String(want[i]) if i < want.size() else "<end>"
		if got_line != want_line:
			print("  FAIL %s: line %d of %d" % [name, i, want.size()])
			print("    Showdown: %s" % want_line)
			print("    Engine  : %s" % got_line)
			if not JS.errors.is_empty():
				print("    JS errors: %s" % "; ".join(JS.errors.slice(0, 5)))
			return false
	var expected_rejected: Array[int] = []
	for value: Variant in fixture.get("rejected", []):
		expected_rejected.append(int(value))
	if _rejected != expected_rejected:
		print("  FAIL %s: rejected inputs %s instead of %s" % [name, _rejected, expected_rejected])
		return false
	if not JS.errors.is_empty():
		print("  FAIL %s: identical log but JS errors: %s" % [name, "; ".join(JS.errors.slice(0, 5))])
		return false
	return true


func _on_rejected(_side: String, _message: String) -> void:
	if not _rejected.has(_input_index):
		_rejected.append(_input_index)


func _on_request(_side: String, _request: TBattleRequest) -> void:
	_requests += 1


func _on_update(events: Array[TBattleEvent]) -> void:
	for event: TBattleEvent in events:
		if event.is_private():
			_private_pairs += 1
			if event.public_event == null or event.seen_by("p3") != event.public_event:
				check(false, "private event has its public version")
