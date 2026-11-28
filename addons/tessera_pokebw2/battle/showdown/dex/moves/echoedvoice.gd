extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func base_power_callback(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	var bp: Variant = JS.getp(move, "basePower")
	if JS.truthy(JS.getp(battle.field.pseudoWeather, "echoedvoice")):
		bp = (JS.getp(move, "basePower") * JS.to_num(JS.getp(JS.getp(battle.field.pseudoWeather, "echoedvoice"), "multiplier")))
	battle.debug(("BP: " + JS.string(JS.getp(move, "basePower"))))
	return bp

func on_try_move(battle: Variant) -> Variant:
	battle.field.addPseudoWeather("echoedvoice")
	return null

func condition__on_field_start(battle: Variant) -> Variant:
	JS.setp(battle.effectState, "multiplier", 1)
	return null

func condition__on_field_restart(battle: Variant) -> Variant:
	if (not JS.seq(JS.getp(battle.effectState, "duration"), 2)):
		JS.setp(battle.effectState, "duration", 2)
		if (JS.to_num(JS.getp(battle.effectState, "multiplier")) < 5):
			JS.setp(battle.effectState, "multiplier", JS.to_num(JS.getp(battle.effectState, "multiplier")) + 1)
	return null
