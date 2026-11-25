extends BattleAbility

func on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((JS.truthy(pokemon.status)) and (JS.includes(["raindance", "primordialsea"], pokemon.effectiveWeather()))):
		battle.debug("hydration")
		battle.add("-activate", pokemon, "ability: Hydration")
		pokemon.cureStatus()
	return null
