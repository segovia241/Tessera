extends BattleItem

func on_modify_atk(battle: Variant, atk: Variant = null, pokemon: Variant = null) -> Variant:
	if (JS.getp(pokemon.baseSpecies, "baseSpecies") == "Pikachu"):
		return battle.chainModify(2)
	return null

func on_modify_sp_a(battle: Variant, spa: Variant = null, pokemon: Variant = null) -> Variant:
	if (JS.getp(pokemon.baseSpecies, "baseSpecies") == "Pikachu"):
		return battle.chainModify(2)
	return null
