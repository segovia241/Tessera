extends BattleMove

func on_modify_type(battle: Variant, move: Variant = null, pokemon: Variant = null) -> Variant:
	if (JS.getp(pokemon.species, "name") == "Terapagos-Stellar"):
		JS.setp(move, "type", "Stellar")
		if ((pokemon.terastallized) and ((pokemon.getStat("atk", false, true) > pokemon.getStat("spa", false, true)))):
			JS.setp(move, "category", "Physical")
	return null

func on_modify_move(battle: Variant, move: Variant = null, pokemon: Variant = null) -> Variant:
	if (JS.getp(pokemon.species, "name") == "Terapagos-Stellar"):
		JS.setp(move, "target", "allAdjacentFoes")
	return null
