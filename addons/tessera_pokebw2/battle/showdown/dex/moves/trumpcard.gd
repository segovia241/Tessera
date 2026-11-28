extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func base_power_callback(battle: Variant, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	var callerMoveId: Variant = (JS.getp(move, "sourceEffect") if (JS.getp(move, "sourceEffect")) else JS.getp(move, "id"))
	var moveSlot: Variant = (source.getMoveData(JS.getp(move, "id")) if (callerMoveId == "instruct") else source.getMoveData(callerMoveId))
	var bp: Variant = null
	if not (JS.truthy(moveSlot)):
		bp = 40
	else:
		var _sw1: Variant = JS.getp(moveSlot, "pp")
		if JS.seq(_sw1, 0):
			bp = 200
		elif JS.seq(_sw1, 1):
			bp = 80
		elif JS.seq(_sw1, 2):
			bp = 60
		elif JS.seq(_sw1, 3):
			bp = 50
		else:
			bp = 40
	battle.debug(("BP: " + JS.string(bp)))
	return bp
