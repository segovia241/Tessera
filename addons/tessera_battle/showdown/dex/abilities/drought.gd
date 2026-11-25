extends BattleAbility

func on_start(battle: Variant, source: Variant = null) -> Variant:
	if ((JS.seq(JS.getp(source.species, "id"), "groudon")) and (JS.seq(source.item, "redorb"))):
		return null
	battle.field.setWeather("sunnyday")
	return null
