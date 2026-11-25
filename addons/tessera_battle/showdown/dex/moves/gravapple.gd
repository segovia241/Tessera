extends BattleMove

func on_base_power(battle: Variant, basePower: Variant = null) -> Variant:
	if battle.field.getPseudoWeather("gravity"):
		return battle.chainModify(1.5)
	return null
