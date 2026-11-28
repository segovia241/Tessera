extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_disable_move(battle: Variant, pokemon: Variant = null) -> Variant:
	if not (pokemon.ateBerry):
		pokemon.disableMove("belch")
	return null

func on_try(battle: Variant, source: Variant = null) -> Variant:
	return source.ateBerry
