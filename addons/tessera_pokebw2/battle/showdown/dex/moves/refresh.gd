extends BattleMove

func on_hit(battle: Variant, pokemon: Variant = null) -> Variant:
	if JS.includes(["", "slp", "frz"], pokemon.status):
		return false
	pokemon.cureStatus()
	return null
