extends BattleMove

func on_base_power(battle: Variant, basePower: Variant = null, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if (target.runEffectiveness(move) > 0):
		battle.debug("collision course super effective buff")
		return battle.chainModify([5461, 4096])
	return null
