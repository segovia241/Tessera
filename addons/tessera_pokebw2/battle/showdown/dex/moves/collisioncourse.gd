extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_base_power(battle: Variant, basePower: Variant = null, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if (target.runEffectiveness(move) > 0):
		battle.debug("collision course super effective buff")
		return battle.chainModify([5461, 4096])
	return null
