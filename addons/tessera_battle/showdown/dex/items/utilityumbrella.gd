extends BattleItem

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if not (pokemon.ignoringItem()):
		return null
	if JS.includes(["sunnyday", "raindance", "desolateland", "primordialsea"], battle.field.effectiveWeather()):
		battle.runEvent("WeatherChange", pokemon, pokemon, battle.effect)
	return null

func on_update(battle: Variant, pokemon: Variant = null) -> Variant:
	if not (JS.truthy(JS.getp(battle.effectState, "inactive"))):
		return null
	JS.setp(battle.effectState, "inactive", false)
	if JS.includes(["sunnyday", "raindance", "desolateland", "primordialsea"], battle.field.effectiveWeather()):
		battle.runEvent("WeatherChange", pokemon, pokemon, battle.effect)
	return null

func on_end(battle: Variant, pokemon: Variant = null) -> Variant:
	if JS.includes(["sunnyday", "raindance", "desolateland", "primordialsea"], battle.field.effectiveWeather()):
		battle.runEvent("WeatherChange", pokemon, pokemon, battle.effect)
	JS.setp(battle.effectState, "inactive", true)
	return null
