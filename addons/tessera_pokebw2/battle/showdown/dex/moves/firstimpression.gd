extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try(battle: Variant, source: Variant = null) -> Variant:
	if (JS.to_num(source.activeMoveActions) > 1):
		battle.hint("First Impression only works on your first turn out.")
		return false
	return null
