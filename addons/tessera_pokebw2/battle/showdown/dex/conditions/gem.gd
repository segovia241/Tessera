extends BattleCondition
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_base_power(battle: Variant, basePower: Variant = null, user: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	battle.debug("Gem Boost")
	return battle.chainModify([5325, 4096])
