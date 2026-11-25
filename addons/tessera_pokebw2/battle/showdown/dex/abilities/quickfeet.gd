extends BattleAbility

func on_modify_spe(battle: Variant, spe: Variant = null, pokemon: Variant = null) -> Variant:
	if JS.truthy(pokemon.status):
		return battle.chainModify(1.5)
	return null
