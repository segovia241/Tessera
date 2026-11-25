extends BattleItem

func on_modify_def(battle: Variant, def: Variant = null, pokemon: Variant = null) -> Variant:
	if (((JS.getp(pokemon.species, "name") == "Ditto")) and (not (pokemon.transformed))):
		return battle.chainModify(2)
	return null
