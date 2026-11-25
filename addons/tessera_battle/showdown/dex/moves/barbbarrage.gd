extends BattleMove

func on_base_power(battle: Variant, basePower: Variant = null, pokemon: Variant = null, target: Variant = null) -> Variant:
	if ((JS.seq(target.status, "psn")) or (JS.seq(target.status, "tox"))):
		return battle.chainModify(2)
	return null
