extends BattleAbility

func on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((((JS.truthy(pokemon.hp)) and (JS.truthy(pokemon.status)))) and (battle.randomChance(33, 100))):
		battle.debug("shed skin")
		battle.add("-activate", pokemon, "ability: Shed Skin")
		pokemon.cureStatus()
	return null
