extends BattleMove

func base_power_callback(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((target.newlySwitched) or (JS.truthy(battle.queue.willMove(target)))):
		battle.debug("Fishious Rend damage boost")
		return (JS.getp(move, "basePower") * 2)
	battle.debug("Fishious Rend NOT boosted")
	return JS.getp(move, "basePower")
