extends BattleAbility

func on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	if (((not (JS.getp(pokemon.species, "baseSpecies") == "Morpeko"))) or (pokemon.terastallized)):
		return null
	var targetForme: Variant = ("Morpeko-Hangry" if (JS.getp(pokemon.species, "name") == "Morpeko") else "Morpeko")
	pokemon.formeChange(targetForme)
	return null
