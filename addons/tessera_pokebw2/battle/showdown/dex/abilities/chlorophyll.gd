extends BattleAbility

func on_modify_spe(battle: Variant, spe: Variant = null, pokemon: Variant = null) -> Variant:
	if JS.includes(["sunnyday", "desolateland"], pokemon.effectiveWeather()):
		return battle.chainModify(2)
	return null
