extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_trap_pokemon(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.trapped = false
	return null

func on_maybe_trap_pokemon(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.maybeTrapped = false
	return null
