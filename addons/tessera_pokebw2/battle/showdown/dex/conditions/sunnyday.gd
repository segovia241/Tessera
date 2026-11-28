extends BattleCondition
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func duration_callback(battle: Variant, source: Variant = null, effect: Variant = null) -> Variant:
	if (null if JS.nullish(source) else source.hasItem("heatrock")):
		return 8
	return 5

func on_weather_modify_damage(battle: Variant, damage: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if ((JS.seq(JS.getp(move, "id"), "hydrosteam")) and (JS.seq(attacker.effectiveWeather(), "sunnyday"))):
		battle.debug("Sunny Day Hydro Steam boost")
		return battle.chainModify(1.5)
	if (not JS.seq(defender.effectiveWeather(), "sunnyday")):
		return null
	if (JS.getp(move, "type") == "Fire"):
		battle.debug("Sunny Day fire boost")
		return battle.chainModify(1.5)
	if (JS.getp(move, "type") == "Water"):
		battle.debug("Sunny Day water suppress")
		return battle.chainModify(0.5)
	return null

func on_field_start(this_battle: Variant, battle: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((null if JS.nullish(effect) else JS.getp(effect, "effectType")) == "Ability"):
		if (JS.to_num(this_battle.gen) <= 5):
			JS.setp(this_battle.effectState, "duration", 0)
		this_battle.add("-weather", "SunnyDay", ("[from] ability: " + JS.getp(effect, "name")), ("[of] " + JS.string(source)))
	else:
		this_battle.add("-weather", "SunnyDay")
	return null

func on_immunity(battle: Variant, type: Variant = null, pokemon: Variant = null) -> Variant:
	if (not JS.seq(pokemon.effectiveWeather(), "sunnyday")):
		return null
	if (type == "frz"):
		return false
	return null

func on_field_residual(battle: Variant) -> Variant:
	battle.add("-weather", "SunnyDay", "[upkeep]")
	battle.eachEvent("Weather")
	return null

func on_field_end(battle: Variant) -> Variant:
	battle.add("-weather", "none")
	return null
