extends BattleCondition
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func duration_callback(battle: Variant, source: Variant = null, effect: Variant = null) -> Variant:
	if (null if JS.nullish(source) else source.hasItem("damprock")):
		return 8
	return 5

func on_weather_modify_damage(battle: Variant, damage: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if (not JS.seq(defender.effectiveWeather(), "raindance")):
		return null
	if (JS.getp(move, "type") == "Water"):
		battle.debug("rain water boost")
		return battle.chainModify(1.5)
	if (JS.getp(move, "type") == "Fire"):
		battle.debug("rain fire suppress")
		return battle.chainModify(0.5)
	return null

func on_field_start(battle: Variant, field: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((null if JS.nullish(effect) else JS.getp(effect, "effectType")) == "Ability"):
		if (JS.to_num(battle.gen) <= 5):
			JS.setp(battle.effectState, "duration", 0)
		battle.add("-weather", "RainDance", ("[from] ability: " + JS.getp(effect, "name")), ("[of] " + JS.string(source)))
	else:
		battle.add("-weather", "RainDance")
	return null

func on_field_residual(battle: Variant) -> Variant:
	battle.add("-weather", "RainDance", "[upkeep]")
	battle.eachEvent("Weather")
	return null

func on_field_end(battle: Variant) -> Variant:
	battle.add("-weather", "none")
	return null
