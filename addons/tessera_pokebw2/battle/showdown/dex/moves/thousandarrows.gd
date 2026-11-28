extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_effectiveness(battle: Variant, typeMod: Variant = null, target: Variant = null, type: Variant = null, move: Variant = null) -> Variant:
	if (not (JS.getp(move, "type") == "Ground")):
		return null
	if not (target):
		return null
	if not (target.runImmunity("Ground")):
		if target.hasType("Flying"):
			return 0
	return null
