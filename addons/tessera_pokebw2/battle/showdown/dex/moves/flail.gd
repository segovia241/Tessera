extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func base_power_callback(battle: Variant, pokemon: Variant = null) -> Variant:
	var ratio: Variant = JS.max_(JS.floor_(JS.div((pokemon.hp * 48), pokemon.maxhp)), 1)
	var bp: Variant = null
	if (ratio < 2):
		bp = 200
	elif (ratio < 5):
		bp = 150
	elif (ratio < 10):
		bp = 100
	elif (ratio < 17):
		bp = 80
	elif (ratio < 33):
		bp = 40
	else:
		bp = 20
	battle.debug(("BP: " + JS.string(bp)))
	return bp
