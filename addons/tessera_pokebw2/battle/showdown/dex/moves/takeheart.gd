extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, pokemon: Variant = null) -> Variant:
	var success: Variant = (not not (JS.truthy(battle.boost({"spa": 1, "spd": 1}))))
	return ((pokemon.cureStatus()) or (success))
