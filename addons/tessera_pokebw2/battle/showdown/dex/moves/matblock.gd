extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try(battle: Variant, source: Variant = null) -> Variant:
	if (JS.to_num(source.activeMoveActions) > 1):
		battle.hint("Mat Block only works on your first turn out.")
		return false
	return (not not (JS.truthy(battle.queue.willAct())))

func condition__on_side_start(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	battle.add("-singleturn", source, "Mat Block")
	return null

func condition__on_try_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if (JS.getp(move, "target") == "self"):
		return null
	if battle.checkMoveBypassesProtect(move, source, target, false):
		return null
	battle.add("-activate", target, "move: Mat Block", JS.getp(move, "name"))
	var lockedmove: Variant = source.getVolatile("lockedmove")
	if JS.truthy(lockedmove):
		if JS.seq(JS.getp(JS.getp(source.volatiles, "lockedmove"), "duration"), 2):
			JS.del(source.volatiles, "lockedmove")
	return battle.NOT_FAIL
