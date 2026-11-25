extends BattleAbility

func on_switch_in(battle: Variant, pokemon: Variant = null) -> Variant:
	if (not (JS.getp(pokemon.baseSpecies, "baseSpecies") == "Terapagos")):
		return null
	if (not (JS.getp(pokemon.species, "forme") == "Terastal")):
		battle.add("-activate", pokemon, "ability: Tera Shift")
		pokemon.formeChange("Terapagos-Terastal", battle.effect, true)
	return null
