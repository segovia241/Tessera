extends BattleMove

func base_power_callback(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	var bp: Variant = JS.div((JS.getp(move, "basePower") * pokemon.hp), pokemon.maxhp)
	battle.debug(("BP: " + JS.string(bp)))
	return bp
