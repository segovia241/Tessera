extends BattleMove

func base_power_callback(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if JS.seq(pokemon.moveLastTurnResult, false):
		battle.debug("doubling Stomping Tantrum BP due to previous move failure")
		return (JS.getp(move, "basePower") * 2)
	return JS.getp(move, "basePower")
