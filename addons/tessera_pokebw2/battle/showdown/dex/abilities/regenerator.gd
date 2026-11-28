extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_switch_out(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.heal(JS.div(pokemon.baseMaxhp, 3))
	return null
