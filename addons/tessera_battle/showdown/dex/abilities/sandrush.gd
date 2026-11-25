extends BattleAbility

func on_modify_spe(battle: Variant, spe: Variant = null, pokemon: Variant = null) -> Variant:
	if battle.field.isWeather("sandstorm"):
		return battle.chainModify(2)
	return null

func on_immunity(battle: Variant, type: Variant = null, pokemon: Variant = null) -> Variant:
	if (type == "sandstorm"):
		return false
	return null
