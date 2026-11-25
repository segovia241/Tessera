extends BattleMove

func base_power_callback(battle: Variant, pokemon: Variant = null) -> Variant:
	return JS.min_(350, (50 + (50 * pokemon.timesAttacked)))
