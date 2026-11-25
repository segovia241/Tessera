extends BattleMove

func base_power_callback(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	return (20 * JS.getp(move, "hit"))
