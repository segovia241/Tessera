extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_base_power(battle: Variant, basePower: Variant = null, pokemon: Variant = null, target: Variant = null) -> Variant:
	if ((target.hp * 2) <= JS.to_num(target.maxhp)):
		return battle.chainModify(2)
	return null
