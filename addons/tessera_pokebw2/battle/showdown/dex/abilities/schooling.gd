extends BattleAbility

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if (((((not (JS.getp(pokemon.baseSpecies, "baseSpecies") == "Wishiwashi"))) or ((JS.to_num(pokemon.level) < 20)))) or (pokemon.transformed)):
		return null
	if (JS.to_num(pokemon.hp) > JS.div(pokemon.maxhp, 4)):
		if JS.seq(JS.getp(pokemon.species, "id"), "wishiwashi"):
			pokemon.formeChange("Wishiwashi-School")
	else:
		if JS.seq(JS.getp(pokemon.species, "id"), "wishiwashischool"):
			pokemon.formeChange("Wishiwashi")
	return null

func on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	if (((((((not (JS.getp(pokemon.baseSpecies, "baseSpecies") == "Wishiwashi"))) or ((JS.to_num(pokemon.level) < 20)))) or (pokemon.transformed))) or (not (JS.truthy(pokemon.hp)))):
		return null
	if (JS.to_num(pokemon.hp) > JS.div(pokemon.maxhp, 4)):
		if JS.seq(JS.getp(pokemon.species, "id"), "wishiwashi"):
			pokemon.formeChange("Wishiwashi-School")
	else:
		if JS.seq(JS.getp(pokemon.species, "id"), "wishiwashischool"):
			pokemon.formeChange("Wishiwashi")
	return null
