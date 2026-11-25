extends BattleMove

func base_power_callback(battle: Variant, pokemon: Variant = null) -> Variant:
	var _t1: Variant = JS.floor_(JS.div(((((255 - pokemon.happiness)) * 10)), 25))
	return (_t1 if JS.truthy(_t1) else 1)
