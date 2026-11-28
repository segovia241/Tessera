extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_hit(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.side.removeSideCondition("reflect")
	pokemon.side.removeSideCondition("lightscreen")
	pokemon.side.removeSideCondition("auroraveil")
	return null
