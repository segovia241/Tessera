extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_move(battle: Variant, move: Variant = null) -> Variant:
	if battle.field.isWeather(["hail", "snowscape"]):
		JS.setp(move, "accuracy", true)
	return null
