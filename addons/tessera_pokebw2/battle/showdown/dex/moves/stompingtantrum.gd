extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func base_power_callback(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if JS.seq(pokemon.moveLastTurnResult, false):
		battle.debug("doubling Stomping Tantrum BP due to previous move failure")
		return (JS.getp(move, "basePower") * 2)
	return JS.getp(move, "basePower")
