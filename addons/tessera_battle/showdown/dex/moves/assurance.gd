extends BattleMove

func base_power_callback(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if JS.truthy(target.hurtThisTurn):
		battle.debug("BP doubled on damaged target")
		return (JS.getp(move, "basePower") * 2)
	return JS.getp(move, "basePower")
