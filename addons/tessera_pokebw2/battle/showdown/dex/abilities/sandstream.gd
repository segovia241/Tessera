extends BattleAbility

func on_start(battle: Variant, source: Variant = null) -> Variant:
	battle.field.setWeather("sandstorm")
	return null
