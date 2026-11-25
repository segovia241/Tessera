extends BattleMove

func on_base_power(battle: Variant, basePower: Variant = null, pokemon: Variant = null, target: Variant = null) -> Variant:
	if ((target.hp * 2) <= JS.to_num(target.maxhp)):
		return battle.chainModify(2)
	return null
