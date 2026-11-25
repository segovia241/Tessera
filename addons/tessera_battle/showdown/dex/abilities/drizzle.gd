extends BattleAbility

func on_start(battle: Variant, source: Variant = null) -> Variant:
	if ((JS.seq(JS.getp(source.species, "id"), "kyogre")) and (JS.seq(source.item, "blueorb"))):
		return null
	battle.field.setWeather("raindance")
	return null
