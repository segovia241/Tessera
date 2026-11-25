extends BattleMove

func base_power_callback(battle: Variant, pokemon: Variant = null) -> Variant:
	var _t1: Variant = JS.floor_(JS.div(((pokemon.happiness * 10)), 25))
	var bp: Variant = (_t1 if JS.truthy(_t1) else 1)
	battle.debug(("BP: " + JS.string(bp)))
	return bp
