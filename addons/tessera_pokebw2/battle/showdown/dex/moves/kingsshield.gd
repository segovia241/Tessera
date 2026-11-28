extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_prepare_hit(battle: Variant, pokemon: Variant = null) -> Variant:
	var _t1: Variant = (not not (JS.truthy(battle.queue.willAct())))
	return (battle.runEvent("StallMove", pokemon) if (_t1) else _t1)

func on_hit(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.addVolatile("stall")
	return null

func condition__on_start(battle: Variant, target: Variant = null) -> Variant:
	battle.add("-singleturn", target, "Protect")
	return null

func condition__on_try_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if battle.checkMoveBypassesProtect(move, source, target, false):
		return null
	if JS.getp(move, "smartTarget"):
		JS.setp(move, "smartTarget", false)
	else:
		battle.add("-activate", target, "move: Protect")
	var lockedmove: Variant = source.getVolatile("lockedmove")
	if JS.truthy(lockedmove):
		if JS.seq(JS.getp(JS.getp(source.volatiles, "lockedmove"), "duration"), 2):
			JS.del(source.volatiles, "lockedmove")
	if battle.checkMoveMakesContact(move, source, target):
		battle.boost({"atk": -1}, source, target, battle.dex.getActiveMove("King's Shield"))
	return battle.NOT_FAIL

func condition__on_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((JS.getp(move, "isZOrMaxPowered")) and (battle.checkMoveMakesContact(move, source, target))):
		battle.boost({"atk": -1}, source, target, battle.dex.getActiveMove("King's Shield"))
	return null
