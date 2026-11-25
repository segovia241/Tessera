extends BattleAbility

func on_modify_atk(battle: Variant, atk: Variant = null, pokemon: Variant = null) -> Variant:
	if (JS.to_num(pokemon.hp) <= JS.div(pokemon.maxhp, 2)):
		return battle.chainModify(0.5)
	return null

func on_modify_sp_a(battle: Variant, atk: Variant = null, pokemon: Variant = null) -> Variant:
	if (JS.to_num(pokemon.hp) <= JS.div(pokemon.maxhp, 2)):
		return battle.chainModify(0.5)
	return null
