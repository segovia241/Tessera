extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if (((not JS.seq(target, source))) and ((JS.getp(move, "type") == "Water"))):
		if not (JS.truthy(battle.heal(JS.div(target.baseMaxhp, 4)))):
			battle.add("-immune", target, "[from] ability: Dry Skin")
		return JS.NULL
	return null

func on_source_base_power(battle: Variant, basePower: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if (JS.getp(move, "type") == "Fire"):
		return battle.chainModify(1.25)
	return null

func on_weather(battle: Variant, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if (not JS.seq(target.effectiveWeather(), JS.getp(effect, "id"))):
		return null
	if ((JS.seq(JS.getp(effect, "id"), "raindance")) or (JS.seq(JS.getp(effect, "id"), "primordialsea"))):
		battle.heal(JS.div(target.baseMaxhp, 8))
	elif ((JS.seq(JS.getp(effect, "id"), "sunnyday")) or (JS.seq(JS.getp(effect, "id"), "desolateland"))):
		battle.damage(JS.div(target.baseMaxhp, 8), target, target)
	return null
