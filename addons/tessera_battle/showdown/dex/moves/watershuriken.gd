extends BattleMove

func base_power_callback(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if (((((JS.getp(pokemon.species, "name") == "Greninja-Ash")) and (pokemon.hasAbility("battlebond")))) and (not (pokemon.transformed))):
		return (JS.getp(move, "basePower") + 5)
	return JS.getp(move, "basePower")
