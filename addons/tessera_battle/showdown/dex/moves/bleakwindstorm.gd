extends BattleMove

func on_modify_move(battle: Variant, move: Variant = null, pokemon: Variant = null, target: Variant = null) -> Variant:
	if ((target) and (JS.includes(["raindance", "primordialsea"], target.effectiveWeather()))):
		JS.setp(move, "accuracy", true)
	return null
