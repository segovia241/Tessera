extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.singleEvent("WeatherChange", battle.effect, battle.effectState, pokemon)
	return null

func on_weather_change(battle: Variant, pokemon: Variant = null) -> Variant:
	if (((not (JS.getp(pokemon.baseSpecies, "baseSpecies") == "Castform"))) or (pokemon.transformed)):
		return null
	var forme: Variant = JS.NULL
	var _sw1: Variant = pokemon.effectiveWeather()
	if JS.seq(_sw1, "sunnyday") or JS.seq(_sw1, "desolateland"):
		if (not JS.seq(JS.getp(pokemon.species, "id"), "castformsunny")):
			forme = "Castform-Sunny"
	elif JS.seq(_sw1, "raindance") or JS.seq(_sw1, "primordialsea"):
		if (not JS.seq(JS.getp(pokemon.species, "id"), "castformrainy")):
			forme = "Castform-Rainy"
	elif JS.seq(_sw1, "hail") or JS.seq(_sw1, "snowscape"):
		if (not JS.seq(JS.getp(pokemon.species, "id"), "castformsnowy")):
			forme = "Castform-Snowy"
	else:
		if (not JS.seq(JS.getp(pokemon.species, "id"), "castform")):
			forme = "Castform"
	if ((pokemon.isActive) and (forme)):
		pokemon.formeChange(forme, battle.effect, false, "0", "[msg]")
	return null
