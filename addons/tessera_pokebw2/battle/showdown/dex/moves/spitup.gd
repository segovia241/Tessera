extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func base_power_callback(battle: Variant, pokemon: Variant = null) -> Variant:
	if not (JS.truthy((null if JS.nullish(JS.getp(pokemon.volatiles, "stockpile")) else JS.getp(JS.getp(pokemon.volatiles, "stockpile"), "layers")))):
		return false
	return (JS.to_num(JS.getp(JS.getp(pokemon.volatiles, "stockpile"), "layers")) * 100)

func on_try(battle: Variant, source: Variant = null) -> Variant:
	return (not not (JS.truthy(JS.getp(source.volatiles, "stockpile"))))

func on_after_move(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.removeVolatile("stockpile")
	return null
