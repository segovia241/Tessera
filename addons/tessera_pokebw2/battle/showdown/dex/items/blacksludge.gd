extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	if pokemon.hasType("Poison"):
		battle.heal(JS.div(pokemon.baseMaxhp, 16))
	else:
		battle.damage(JS.div(pokemon.baseMaxhp, 8))
	return null
