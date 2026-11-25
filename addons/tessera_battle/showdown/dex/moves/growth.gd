extends BattleMove

func on_modify_move(battle: Variant, move: Variant = null, pokemon: Variant = null) -> Variant:
	if JS.includes(["sunnyday", "desolateland"], pokemon.effectiveWeather()):
		JS.setp(move, "boosts", {"atk": 2, "spa": 2})
	return null
