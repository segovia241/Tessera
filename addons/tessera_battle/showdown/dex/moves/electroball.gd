extends BattleMove

func base_power_callback(battle: Variant, pokemon: Variant = null, target: Variant = null) -> Variant:
	var ratio: Variant = JS.floor_(JS.div(pokemon.getStat("spe"), target.getStat("spe")))
	if not ((not is_inf(float(JS.to_num(ratio))) and not JS.is_nan_(ratio))):
		ratio = 0
	var bp: Variant = JS.getp([40, 60, 80, 120, 150], JS.min_(ratio, 4))
	battle.debug(("BP: " + JS.string(bp)))
	return bp
