class_name PSBattleStream
extends RefCounted

signal message(type: String, data: String)

var battle: PSBattle = null
var output: Array = []


func write(chunk: String) -> void:
	for line: Variant in chunk.split("\n"):
		if line.begins_with(">"):
			var parts: Variant = PSUtils.splitFirst(line.substr(1), " ")
			_write_line(parts[0], parts[1])
	if battle != null:
		battle.sendUpdates()


func _push(type: String, data: Variant) -> void:
	var text: String = JS.join(data, "\n") if data is Array else JS.string(data)
	output.append([type, text])
	message.emit(type, text)


func _write_line(type: String, msg: String) -> void:
	match type:
		"start":
			var options: Variant = JS.json_parse(msg)
			options["send"] = func(t: Variant, data: Variant) -> void: _push(JS.string(t), data)
			battle = PSBattle.new(options)
		"player":
			var parts: Variant = PSUtils.splitFirst(msg, " ")
			battle.setPlayer(parts[0], JS.json_parse(parts[1]))
		"p1", "p2", "p3", "p4":
			if msg == "undo":
				battle.undoChoice(type)
			else:
				battle.choose(type, msg)
		"forcewin", "forcetie":
			battle.win(type == "forcewin" and msg if not msg.is_empty() else JS.NULL)
			if not msg.is_empty():
				battle.inputLog.append(">%s %s" % [type, msg])
			else:
				battle.inputLog.append(">%s" % type)
		"forcelose":
			battle.lose(msg)
			battle.inputLog.append(">forcelose %s" % msg)
		"reseed":
			battle.resetRNG(msg if not msg.is_empty() else null)
			battle.inputLog.append(">reseed %s" % battle.prng.getSeed())
		"tiebreak":
			battle.tiebreak()
		_:
			push_warning("PSBattleStream: comando no soportado: " + type)


func get_log() -> Array:
	return battle.log if battle != null else []
