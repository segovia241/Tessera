extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_immunity(battle: Variant, pokemon: Variant = null, source: Variant = null) -> Variant:
	return (((((pokemon.gender == "M")) and ((source.gender == "F")))) or ((((pokemon.gender == "F")) and ((source.gender == "M")))))
