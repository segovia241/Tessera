extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_weather(battle: Variant, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if (not JS.seq(target.effectiveWeather(), JS.getp(effect, "id"))):
		return null
	if ((JS.seq(JS.getp(effect, "id"), "raindance")) or (JS.seq(JS.getp(effect, "id"), "primordialsea"))):
		battle.heal(JS.div(target.baseMaxhp, 16))
	return null
