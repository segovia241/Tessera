extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_move(battle: Variant, move: Variant = null, pokemon: Variant = null, target: Variant = null) -> Variant:
	var _sw1: Variant = (null if JS.nullish(target) else target.effectiveWeather())
	if JS.seq(_sw1, "raindance") or JS.seq(_sw1, "primordialsea"):
		JS.setp(move, "accuracy", true)
	elif JS.seq(_sw1, "sunnyday") or JS.seq(_sw1, "desolateland"):
		JS.setp(move, "accuracy", 50)
	return null
