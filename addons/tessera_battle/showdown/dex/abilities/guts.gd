extends BattleAbility

func on_modify_atk(battle: Variant, atk: Variant = null, pokemon: Variant = null) -> Variant:
	if JS.truthy(pokemon.status):
		return battle.chainModify(1.5)
	return null
