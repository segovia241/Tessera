extends BattleItem

func on_modify_atk(battle: Variant, atk: Variant = null, pokemon: Variant = null) -> Variant:
	if (((JS.getp(pokemon.baseSpecies, "baseSpecies") == "Cubone")) or ((JS.getp(pokemon.baseSpecies, "baseSpecies") == "Marowak"))):
		return battle.chainModify(2)
	return null
