extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_crit_ratio(battle: Variant, critRatio: Variant = null, source: Variant = null, target: Variant = null) -> Variant:
	if ((target) and (JS.includes(["psn", "tox"], target.status))):
		return 5
	return null
