extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((((JS.truthy(pokemon.hp)) and (JS.truthy(pokemon.status)))) and (battle.randomChance(33, 100))):
		battle.debug("shed skin")
		battle.add("-activate", pokemon, "ability: Shed Skin")
		pokemon.cureStatus()
	return null
