extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func base_power_callback(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((target.newlySwitched) or (JS.truthy(battle.queue.willMove(target)))):
		battle.debug("Fishious Rend damage boost")
		return (JS.getp(move, "basePower") * 2)
	battle.debug("Fishious Rend NOT boosted")
	return JS.getp(move, "basePower")
