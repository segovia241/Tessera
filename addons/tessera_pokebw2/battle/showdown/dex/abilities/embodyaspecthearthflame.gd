extends BattleAbility

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if (((((JS.getp(pokemon.baseSpecies, "name") == "Ogerpon-Hearthflame-Tera")) and (pokemon.terastallized))) and (not (JS.truthy(JS.getp(battle.effectState, "embodied"))))):
		JS.setp(battle.effectState, "embodied", true)
		battle.boost({"atk": 1}, pokemon)
	return null
