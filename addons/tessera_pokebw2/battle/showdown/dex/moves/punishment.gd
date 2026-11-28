extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func base_power_callback(battle: Variant, pokemon: Variant = null, target: Variant = null) -> Variant:
	var power: Variant = (60 + (20 * target.positiveBoosts()))
	if (power > 200):
		power = 200
	battle.debug(("BP: " + JS.string(power)))
	return power
