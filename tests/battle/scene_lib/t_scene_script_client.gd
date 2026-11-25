class_name TSceneScriptClient
extends TBattleClient
## A seat that plays a recorded battle: the protocol lines and requests one side received from
## Showdown (see make_scene_fixtures.js), emitted in order. It stops at each request until the
## scene chooses, records every choice, and emits `ended` after the last step.

var steps: Array[Dictionary] = []
var expected_choices: PackedStringArray = PackedStringArray()
var choices: PackedStringArray = PackedStringArray()
var winner_name: String = ""
var undo_count: int = 0
var forfeited: bool = false
var hold: bool = false

var _index: int = 0
var _waiting: bool = false
var _active: bool = false
var _held: bool = false


static func from_fixture(path: String, seat: String) -> TSceneScriptClient:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var client: TSceneScriptClient = TSceneScriptClient.new()
	client.side = seat
	client.format = str(data.get("format", ""))
	client.winner_name = str(data.get("winner", ""))
	for step: Variant in (data["sides"] as Dictionary)[seat]:
		client.steps.append(step as Dictionary)
	for choice: Variant in (data["choices"] as Dictionary)[seat]:
		client.expected_choices.append(str(choice))
	return client


func start() -> void:
	_active = true
	_emit_until_request.call_deferred()


func choose(choice: String) -> void:
	choices.append(choice)
	if not _waiting:
		return
	_waiting = false
	if hold:
		_held = true
		return
	_emit_until_request.call_deferred()


func release() -> void:
	if _held:
		_held = false
		_emit_until_request.call_deferred()


func undo() -> void:
	if not _held:
		return
	undo_count += 1
	_held = false
	_waiting = true
	choices.remove_at(choices.size() - 1)


func forfeit() -> void:
	forfeited = true


func is_active() -> bool:
	return _active


func request_count() -> int:
	var count: int = 0
	for step: Dictionary in steps:
		if step.has("request") and not (step["request"] as Dictionary).get("wait", false):
			count += 1
	return count


func remaining_steps() -> int:
	return steps.size() - _index


func _emit_until_request() -> void:
	while _index < steps.size():
		var step: Dictionary = steps[_index]
		_index += 1
		if step.has("events"):
			var events: Array[TBattleEvent] = []
			for line: Variant in step["events"]:
				events.append(TBattleEvent.parse(str(line)))
			events_received.emit(events)
		else:
			var request: TBattleRequest = TBattleRequest.from_dict(side, step["request"] as Dictionary)
			last_request = request
			request_received.emit(request)
			if not request.is_wait():
				_waiting = true
				return
	_active = false
	ended.emit(winner_name)
