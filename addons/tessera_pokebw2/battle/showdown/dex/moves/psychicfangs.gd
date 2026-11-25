extends BattleMove

func on_try_hit(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.side.removeSideCondition("reflect")
	pokemon.side.removeSideCondition("lightscreen")
	pokemon.side.removeSideCondition("auroraveil")
	return null
