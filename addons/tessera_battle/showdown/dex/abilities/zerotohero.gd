extends BattleAbility

func on_switch_out(battle: Variant, pokemon: Variant = null) -> Variant:
	if (not (JS.getp(pokemon.baseSpecies, "baseSpecies") == "Palafin")):
		return null
	if (not (JS.getp(pokemon.species, "forme") == "Hero")):
		pokemon.formeChange("Palafin-Hero", battle.effect, true)
		pokemon.heroMessageDisplayed = false
	return null

func on_switch_in(battle: Variant, pokemon: Variant = null) -> Variant:
	if (not (JS.getp(pokemon.baseSpecies, "baseSpecies") == "Palafin")):
		return null
	if ((not (pokemon.heroMessageDisplayed)) and ((JS.getp(pokemon.species, "forme") == "Hero"))):
		battle.add("-activate", pokemon, "ability: Zero to Hero")
		pokemon.heroMessageDisplayed = true
	return null
