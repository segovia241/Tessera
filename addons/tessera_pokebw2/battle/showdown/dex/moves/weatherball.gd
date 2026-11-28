extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_type(battle: Variant, move: Variant = null, pokemon: Variant = null) -> Variant:
	var _sw1: Variant = pokemon.effectiveWeather()
	if JS.seq(_sw1, "sunnyday") or JS.seq(_sw1, "desolateland"):
		JS.setp(move, "type", "Fire")
	elif JS.seq(_sw1, "raindance") or JS.seq(_sw1, "primordialsea"):
		JS.setp(move, "type", "Water")
	elif JS.seq(_sw1, "sandstorm"):
		JS.setp(move, "type", "Rock")
	elif JS.seq(_sw1, "hail") or JS.seq(_sw1, "snowscape"):
		JS.setp(move, "type", "Ice")
	return null

func on_modify_move(battle: Variant, move: Variant = null, pokemon: Variant = null) -> Variant:
	var _sw1: Variant = pokemon.effectiveWeather()
	if JS.seq(_sw1, "sunnyday") or JS.seq(_sw1, "desolateland"):
		JS.setp(move, "basePower", JS.getp(move, "basePower") * 2)
	elif JS.seq(_sw1, "raindance") or JS.seq(_sw1, "primordialsea"):
		JS.setp(move, "basePower", JS.getp(move, "basePower") * 2)
	elif JS.seq(_sw1, "sandstorm"):
		JS.setp(move, "basePower", JS.getp(move, "basePower") * 2)
	elif JS.seq(_sw1, "hail") or JS.seq(_sw1, "snowscape"):
		JS.setp(move, "basePower", JS.getp(move, "basePower") * 2)
	battle.debug(("BP: " + JS.string(JS.getp(move, "basePower"))))
	return null
