extends BattleAbility

func on_modify_spe(battle: Variant, spe: Variant = null, pokemon: Variant = null) -> Variant:
	if battle.field.isWeather(["hail", "snowscape"]):
		return battle.chainModify(2)
	return null
