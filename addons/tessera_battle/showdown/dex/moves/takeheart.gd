extends BattleMove

func on_hit(battle: Variant, pokemon: Variant = null) -> Variant:
	var success: Variant = (not not (JS.truthy(battle.boost({"spa": 1, "spd": 1}))))
	return ((pokemon.cureStatus()) or (success))
