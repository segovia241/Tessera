extends BattleMove

func on_base_power(battle: Variant, basePower: Variant = null, pokemon: Variant = null) -> Variant:
	if pokemon.side.faintedLastTurn:
		battle.debug("Boosted for a faint last turn")
		return battle.chainModify(2)
	return null
