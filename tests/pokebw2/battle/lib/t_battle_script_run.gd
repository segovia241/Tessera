class_name TBattleScriptRun
extends RefCounted
## Plays a real battle against the AI with scripted choices for p1 (team preview answered with
## "default", a forfeit after the last choice) and keeps what p1 saw: the log lines and, per move
## request, whether the active Pokémon could Mega Evolve and its name.

var lines: PackedStringArray = PackedStringArray()
var mega_flags: Array[bool] = []
var active_names: PackedStringArray = PackedStringArray()
var rejected: PackedStringArray = PackedStringArray()
var client: TBattleLocalClient = null
var choices: PackedStringArray = PackedStringArray()
var next: int = 0
var done: bool = false


static func play(tree: SceneTree, team: String, foe: String, script: PackedStringArray, options: Dictionary = {}) -> TBattleScriptRun:
	var run: TBattleScriptRun = TBattleScriptRun.new()
	var setup: TBattleSetup = TBattleSetup.vs_ai(team, foe, TBattleBackend.SINGLES, "Nate", "Rival")
	setup.options = options
	var session: TBattleSession = TBattleSession.new(setup)
	var seat: TBattleLocalClient = session.client("p1")
	run.client = seat
	run.choices = script
	seat.events_received.connect(run.on_events)
	seat.choice_rejected.connect(run.on_rejected)
	seat.ended.connect(run.on_ended)
	seat.request_received.connect(run.on_request)
	session.start()
	var limit: int = Time.get_ticks_msec() + 60000
	while Time.get_ticks_msec() < limit and (not run.done or session.has_thread()):
		await tree.process_frame
	seat.events_received.disconnect(run.on_events)
	seat.choice_rejected.disconnect(run.on_rejected)
	seat.ended.disconnect(run.on_ended)
	seat.request_received.disconnect(run.on_request)
	run.client = null
	session.close()
	return run


func index_of(part: String, from: int = 0) -> int:
	for i: int in range(from, lines.size()):
		if lines[i].contains(part):
			return i
	return -1


func count_of(part: String) -> int:
	var total: int = 0
	for line: String in lines:
		if line.contains(part):
			total += 1
	return total


func on_events(events: Array[TBattleEvent]) -> void:
	for event: TBattleEvent in events:
		lines.append(event.line)


func on_rejected(message: String) -> void:
	rejected.append(message)


func on_ended(_winner: String) -> void:
	done = true


func on_request(request: TBattleRequest) -> void:
	if request.kind == TBattleRequest.Kind.WAIT:
		return
	if request.kind == TBattleRequest.Kind.TEAM_PREVIEW:
		client.choose("default")
		return
	if request.kind == TBattleRequest.Kind.MOVE and not request.active.is_empty():
		mega_flags.append(request.active[0].can_mega_evolve)
		active_names.append(request.team[0].name if not request.team.is_empty() else "")
	if next < choices.size():
		next += 1
		client.choose(choices[next - 1])
	else:
		client.forfeit()
