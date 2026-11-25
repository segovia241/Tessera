extends BattleAbility

func on_modify_def(battle: Variant, def: Variant = null, pokemon: Variant = null) -> Variant:
	if JS.truthy(pokemon.status):
		return battle.chainModify(1.5)
	return null
