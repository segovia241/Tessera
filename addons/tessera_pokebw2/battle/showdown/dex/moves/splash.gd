extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try(battle: Variant, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if battle.field.getPseudoWeather("Gravity"):
		battle.add("cant", source, "move: Gravity", move)
		return JS.NULL
	return null

func on_try_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	battle.add("-nothing")
	return null
