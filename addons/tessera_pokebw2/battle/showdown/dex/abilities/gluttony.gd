extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	JS.setp(pokemon.abilityState, "gluttony", true)
	return null

func on_damage(battle: Variant, item: Variant = null, pokemon: Variant = null) -> Variant:
	JS.setp(pokemon.abilityState, "gluttony", true)
	return null
