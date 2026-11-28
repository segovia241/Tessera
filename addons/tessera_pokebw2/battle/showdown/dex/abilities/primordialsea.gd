extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, source: Variant = null) -> Variant:
	battle.field.setWeather("primordialsea")
	return null

func on_any_set_weather(battle: Variant, target: Variant = null, source: Variant = null, weather: Variant = null) -> Variant:
	var strongWeathers: Variant = ["desolateland", "primordialsea", "deltastream"]
	if ((JS.seq(JS.getp(battle.field.getWeather(), "id"), "primordialsea")) and (not (JS.includes(strongWeathers, JS.getp(weather, "id"))))):
		return false
	return null

func on_end(battle: Variant, pokemon: Variant = null) -> Variant:
	if (not JS.seq(JS.getp(battle.field.weatherState, "source"), pokemon)):
		return null
	var _it1: Variant = battle.getAllActive()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var target: Variant = _it1[_i2]
		_i2 += 1
		if JS.seq(target, pokemon):
			continue
		if target.hasAbility("primordialsea"):
			JS.setp(battle.field.weatherState, "source", target)
			return null
	battle.field.clearWeather()
	return null
