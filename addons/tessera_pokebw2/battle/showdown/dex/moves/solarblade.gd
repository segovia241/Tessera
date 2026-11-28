extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_move(battle: Variant, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if attacker.removeVolatile(JS.getp(move, "id")):
		return null
	battle.add("-prepare", attacker, JS.getp(move, "name"))
	if JS.includes(["sunnyday", "desolateland"], attacker.effectiveWeather(null, true)):
		battle.attrLastMove("[still]")
		battle.addMove("-anim", attacker, JS.getp(move, "name"), defender)
		return null
	if not (JS.truthy(battle.runEvent("ChargeMove", attacker, defender, move))):
		return null
	attacker.addVolatile("twoturnmove", defender)
	return JS.NULL

func on_base_power(battle: Variant, basePower: Variant = null, pokemon: Variant = null, target: Variant = null) -> Variant:
	var weakWeathers: Variant = ["raindance", "primordialsea", "sandstorm", "hail", "snowscape"]
	if JS.includes(weakWeathers, pokemon.effectiveWeather()):
		battle.debug("weakened by weather")
		return battle.chainModify(0.5)
	return null
