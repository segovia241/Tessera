extends BattleItem

func on_modify_sp_a(battle: Variant, spa: Variant = null, pokemon: Variant = null) -> Variant:
	if (JS.getp(pokemon.baseSpecies, "name") == "Clamperl"):
		return battle.chainModify(2)
	return null
