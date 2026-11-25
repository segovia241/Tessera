extends BattleMove

func on_base_power(battle: Variant, basePower: Variant = null, pokemon: Variant = null) -> Variant:
	if ((JS.truthy(pokemon.status)) and ((not JS.seq(pokemon.status, "slp")))):
		return battle.chainModify(2)
	return null
