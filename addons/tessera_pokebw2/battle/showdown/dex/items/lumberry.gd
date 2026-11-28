extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_after_set_status(battle: Variant, status: Variant = null, pokemon: Variant = null) -> Variant:
	pokemon.eatItem()
	return null

func on_update(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((JS.truthy(pokemon.status)) or (JS.truthy(JS.getp(pokemon.volatiles, "confusion")))):
		pokemon.eatItem()
	return null

func on_eat(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.cureStatus()
	pokemon.removeVolatile("confusion")
	return null
