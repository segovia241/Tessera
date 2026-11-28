extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try(battle: Variant) -> Variant:
	return (not not (JS.truthy(battle.queue.willAct())))

func on_hit_side(battle: Variant, side: Variant = null, source: Variant = null) -> Variant:
	source.addVolatile("stall")
	return null

func condition__on_side_start(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	battle.add("-singleturn", source, "Wide Guard")
	return null

func condition__on_try_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if (((not ((null if JS.nullish(move) else JS.getp(move, "target")) == "allAdjacent"))) and ((not (JS.getp(move, "target") == "allAdjacentFoes")))):
		return null
	if battle.checkMoveBypassesProtect(move, source, target):
		return null
	battle.add("-activate", target, "move: Wide Guard")
	var lockedmove: Variant = source.getVolatile("lockedmove")
	if JS.truthy(lockedmove):
		if JS.seq(JS.getp(JS.getp(source.volatiles, "lockedmove"), "duration"), 2):
			JS.del(source.volatiles, "lockedmove")
	return battle.NOT_FAIL
