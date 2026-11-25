extends BattleMove

func on_base_power(battle: Variant, basePower: Variant = null, source: Variant = null) -> Variant:
	if source.statsLoweredThisTurn:
		battle.debug("lashout buff")
		return battle.chainModify(2)
	return null
