extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_hit(battle: Variant, target: Variant = null) -> Variant:
	if ((not (JS.truthy(battle.queue.willMove(target)))) and (JS.truthy(target.activeTurns))):
		return false
	return null

func condition__on_start(battle: Variant, target: Variant = null) -> Variant:
	battle.add("-singleturn", target, "move: Electrify")
	return null

func condition__on_modify_type(battle: Variant, move: Variant = null) -> Variant:
	if (not JS.seq(JS.getp(move, "id"), "struggle")):
		battle.debug("Electrify making move type electric")
		JS.setp(move, "type", "Electric")
	return null
