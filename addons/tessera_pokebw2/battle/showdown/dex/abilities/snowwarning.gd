extends BattleAbility

func on_start(battle: Variant, source: Variant = null) -> Variant:
	battle.field.setWeather("snowscape")
	return null
