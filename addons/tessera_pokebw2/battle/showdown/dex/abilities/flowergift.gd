extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.singleEvent("WeatherChange", battle.effect, battle.effectState, pokemon)
	return null

func on_weather_change(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((((not (pokemon.isActive)) or ((not (JS.getp(pokemon.baseSpecies, "baseSpecies") == "Cherrim"))))) or (pokemon.transformed)):
		return null
	if not (JS.truthy(pokemon.hp)):
		return null
	if JS.includes(["sunnyday", "desolateland"], pokemon.effectiveWeather()):
		if (not JS.seq(JS.getp(pokemon.species, "id"), "cherrimsunshine")):
			pokemon.formeChange("Cherrim-Sunshine", battle.effect, false, "0", "[msg]")
	else:
		if JS.seq(JS.getp(pokemon.species, "id"), "cherrimsunshine"):
			pokemon.formeChange("Cherrim", battle.effect, false, "0", "[msg]")
	return null

func on_ally_modify_atk(battle: Variant, atk: Variant = null, pokemon: Variant = null) -> Variant:
	if (not JS.seq(JS.getp(JS.getp(JS.getp(battle.effectState, "target"), "baseSpecies"), "baseSpecies"), "Cherrim")):
		return null
	if JS.includes(["sunnyday", "desolateland"], pokemon.effectiveWeather()):
		return battle.chainModify(1.5)
	return null

func on_ally_modify_sp_d(battle: Variant, spd: Variant = null, pokemon: Variant = null) -> Variant:
	if (not JS.seq(JS.getp(JS.getp(JS.getp(battle.effectState, "target"), "baseSpecies"), "baseSpecies"), "Cherrim")):
		return null
	if JS.includes(["sunnyday", "desolateland"], pokemon.effectiveWeather()):
		return battle.chainModify(1.5)
	return null
