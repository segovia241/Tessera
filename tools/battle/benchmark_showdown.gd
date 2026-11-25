extends SceneTree
## Measures TShowdownEngine: first load, turn time in singles and doubles (both sides played by
## TShowdownRandomAI, teams of the first fixtures) and process memory before battles, after them and
## after `release_caches()`. Usage:
## `godot --headless --path . -s res://tools/battle/benchmark_showdown.gd -- [battles per format]`

const FIXTURES: String = "res://tests/battle/fixtures/showdown"
const ENGINE_PATH: String = "res://addons/tessera_battle/showdown/t_showdown_engine.gd"
const AI_PATH: String = "res://addons/tessera_battle/showdown/t_showdown_random_ai.gd"

var _turn_times: Array[float] = []
var _last_turn_usec: int = 0


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var battles: int = int(args[0]) if not args.is_empty() and args[0].is_valid_int() else 20
	print("rss before: %.1f MiB, objects %d" % [_rss_mib(), Performance.get_monitor(Performance.OBJECT_COUNT)])
	var started: int = Time.get_ticks_usec()
	var engine_script: GDScript = load(ENGINE_PATH)
	var compiled: int = Time.get_ticks_usec()
	engine_script.call("warm_up")
	var warmed: int = Time.get_ticks_usec()
	print("first load: compile %.2f s, warm_up battle %.2f s, total %.2f s" % [(compiled - started) / 1e6,
		(warmed - compiled) / 1e6, (warmed - started) / 1e6])
	print("rss after warm_up: %.1f MiB" % _rss_mib())
	for format: String in ["singles", "doubles"]:
		_turn_times.clear()
		var battle_started: int = Time.get_ticks_usec()
		var turns: int = 0
		for i: int in battles:
			turns += _play(format, i + 1)
		_turn_times.sort()
		var total: float = 0.0
		for value: float in _turn_times:
			total += value
		print("%s: %d battles, %.2f s per battle, %.1f turns, turn mean %.1f ms, p95 %.1f ms, max %.1f ms" % [format,
			battles, (Time.get_ticks_usec() - battle_started) / 1e6 / battles, float(turns) / battles,
			total / _turn_times.size(), _turn_times[int(_turn_times.size() * 0.95)], _turn_times[_turn_times.size() - 1]])
	print("rss after %d battles: %.1f MiB, objects %d" % [battles * 2, _rss_mib(), Performance.get_monitor(Performance.OBJECT_COUNT)])
	engine_script.call("release_caches")
	print("rss after release_caches: %.1f MiB, objects %d" % [_rss_mib(), Performance.get_monitor(Performance.OBJECT_COUNT)])
	quit()


func _play(format: String, number: int) -> int:
	var prefix: String = format + "_"
	var fixture: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURES.path_join("%s%03d.json" % [prefix, number])))
	var teams: Dictionary[String, String] = {}
	for input: Variant in fixture["inputLog"]:
		var line: String = String(input)
		if line.begins_with(">player "):
			var parts: PackedStringArray = line.substr(8).split(" ", true, 1)
			teams[parts[0]] = String((JSON.parse_string(parts[1]) as Dictionary)["team"])
	var engine: Object = (load(ENGINE_PATH) as GDScript).new()
	var ai_script: GDScript = load(AI_PATH)
	var players: Dictionary[String, Object] = {"p1": ai_script.new("%d,1,1,1" % number), "p2": ai_script.new("%d,2,2,2" % number)}
	var pending: Dictionary[String, TBattleRequest] = {}
	engine.connect("request", func(side: String, request: TBattleRequest) -> void: pending[side] = request)
	engine.connect("update", _on_update)
	_last_turn_usec = 0
	engine.call("start", format, teams, "%d,%d,%d,%d" % [number, number + 1, number + 2, number + 3])
	while not engine.get("is_ended"):
		if pending.is_empty():
			break
		var side: String = pending.keys()[0]
		var request: TBattleRequest = pending[side]
		pending.erase(side)
		var choice: String = players[side].call("choose", request)
		if not choice.is_empty():
			engine.call("choose", side, choice)
	return _count_turns(engine.call("raw_log"))


func _count_turns(lines: PackedStringArray) -> int:
	var turns: int = 0
	for line: String in lines:
		if line.begins_with("|turn|"):
			turns += 1
	return turns


func _on_update(events: Array[TBattleEvent]) -> void:
	for event: TBattleEvent in events:
		if event.type == "turn":
			var now: int = Time.get_ticks_usec()
			if _last_turn_usec > 0:
				_turn_times.append((now - _last_turn_usec) / 1000.0)
			_last_turn_usec = now


func _rss_mib() -> float:
	var file: FileAccess = FileAccess.open("/proc/self/status", FileAccess.READ)
	if file == null:
		return 0.0
	while not file.eof_reached():
		var line: String = file.get_line()
		if line.begins_with("VmRSS:"):
			return line.substr(6).strip_edges().to_int() / 1024.0
		if line.is_empty():
			break
	return 0.0
