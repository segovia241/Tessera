extends BattleItem

func on_modify_def(battle: Variant, def: Variant = null, pokemon: Variant = null) -> Variant:
	if JS.getp(pokemon.baseSpecies, "nfe"):
		return battle.chainModify(1.5)
	return null

func on_modify_sp_d(battle: Variant, spd: Variant = null, pokemon: Variant = null) -> Variant:
	if JS.getp(pokemon.baseSpecies, "nfe"):
		return battle.chainModify(1.5)
	return null
