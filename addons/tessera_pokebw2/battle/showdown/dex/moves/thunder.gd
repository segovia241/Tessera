extends BattleMove

func on_modify_move(battle: Variant, move: Variant = null, pokemon: Variant = null, target: Variant = null) -> Variant:
	var _sw1: Variant = (null if JS.nullish(target) else target.effectiveWeather())
	if JS.seq(_sw1, "raindance") or JS.seq(_sw1, "primordialsea"):
		JS.setp(move, "accuracy", true)
	elif JS.seq(_sw1, "sunnyday") or JS.seq(_sw1, "desolateland"):
		JS.setp(move, "accuracy", 50)
	return null
