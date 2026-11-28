class_name PSBattlePlayer
extends PSObject

var stream: Variant = null
## Named as Showdown's BattlePlayer field (read by the translated code).
@warning_ignore("shadowed_global_identifier")
var log: Array = []
var debug: bool = false


func _init(playerStream: Variant = null, debug_: Variant = null) -> void:
	if PSObject._skip_init:
		return
	stream = playerStream
	debug = JS.truthy(debug_)


func receive(chunk: Variant = null) -> void:
	for line: String in JS.string(chunk).split("\n"):
		receiveLine(line)


func receiveLine(line: Variant = null) -> void:
	var l: String = JS.string(line)
	if not l.begins_with("|"):
		return
	var parts: Array = PSUtils.splitFirst(l.substr(1), "|")
	if parts[0] == "request":
		receiveRequest(JS.json_parse(parts[1]))
		return
	if parts[0] == "error":
		receiveError(JS.error(parts[1]))
		return
	log.append(l)


func receiveRequest(_request: Variant = null) -> Variant:
	return null


func receiveError(error: Variant = null) -> Variant:
	JS.throw_error(error)
	return null


func choose(choice: Variant = null) -> void:
	if stream != null:
		JS.call_fn(stream, null, [choice])
