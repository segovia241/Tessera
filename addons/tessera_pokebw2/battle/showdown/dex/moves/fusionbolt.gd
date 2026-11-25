extends BattleMove

func on_base_power(battle: Variant, basePower: Variant = null, pokemon: Variant = null) -> Variant:
	if JS.seq(battle.lastSuccessfulMoveThisTurn, "fusionflare"):
		battle.debug("double power")
		return battle.chainModify(2)
	return null
