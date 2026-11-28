extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if (((((JS.getp(pokemon.baseSpecies, "name") == "Ogerpon-Cornerstone-Tera")) and (pokemon.terastallized))) and (not (JS.truthy(JS.getp(battle.effectState, "embodied"))))):
		JS.setp(battle.effectState, "embodied", true)
		battle.boost({"def": 1}, pokemon)
	return null
