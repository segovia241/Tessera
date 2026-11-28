extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func base_power_callback(battle: Variant, pokemon: Variant = null) -> Variant:
	var _t1: Variant = JS.floor_(JS.div(((((255 - pokemon.happiness)) * 10)), 25))
	return (_t1 if JS.truthy(_t1) else 1)
