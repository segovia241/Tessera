extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, target: Variant = null) -> Variant:
	if (((JS.join(target.getTypes()) == "Water")) or (not (target.setType("Water")))):
		battle.add("-fail", target)
		return JS.NULL
	battle.add("-start", target, "typechange", "Water")
	return null
