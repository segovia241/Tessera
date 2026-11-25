extends BattleAbility

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if (((((JS.getp(pokemon.baseSpecies, "name") == "Ogerpon-Cornerstone-Tera")) and (pokemon.terastallized))) and (not (JS.truthy(JS.getp(battle.effectState, "embodied"))))):
		JS.setp(battle.effectState, "embodied", true)
		battle.boost({"def": 1}, pokemon)
	return null
