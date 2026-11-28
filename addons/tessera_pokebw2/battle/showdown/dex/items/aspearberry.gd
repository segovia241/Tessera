extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_update(battle: Variant, pokemon: Variant = null) -> Variant:
	if JS.seq(pokemon.status, "frz"):
		pokemon.eatItem()
	return null

func on_eat(battle: Variant, pokemon: Variant = null) -> Variant:
	if JS.seq(pokemon.status, "frz"):
		pokemon.cureStatus()
	return null
