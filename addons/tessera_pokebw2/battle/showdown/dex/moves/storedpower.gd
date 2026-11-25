extends BattleMove

func base_power_callback(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	var bp: Variant = (JS.getp(move, "basePower") + (20 * pokemon.positiveBoosts()))
	battle.debug(("BP: " + JS.string(bp)))
	return bp
