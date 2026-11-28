extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_crit_ratio(battle: Variant, critRatio: Variant = null, user: Variant = null) -> Variant:
	if JS.includes(["farfetchd", "sirfetchd"], JS.call_fn(battle.toID, battle, [JS.getp(user.baseSpecies, "baseSpecies")])):
		return (critRatio + 2)
	return null
