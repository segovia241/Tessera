extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_move(battle: Variant, move: Variant = null, pokemon: Variant = null) -> Variant:
	if JS.includes(["sunnyday", "desolateland"], pokemon.effectiveWeather()):
		JS.setp(move, "boosts", {"atk": 2, "spa": 2})
	return null
