extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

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
