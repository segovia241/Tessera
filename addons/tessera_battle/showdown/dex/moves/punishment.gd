extends BattleMove

func base_power_callback(battle: Variant, pokemon: Variant = null, target: Variant = null) -> Variant:
	var power: Variant = (60 + (20 * target.positiveBoosts()))
	if (power > 200):
		power = 200
	battle.debug(("BP: " + JS.string(power)))
	return power
