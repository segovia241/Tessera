extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_ally_base_power(battle: Variant, basePower: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if (((not JS.seq(attacker, JS.getp(battle.effectState, "target")))) and ((JS.getp(move, "category") == "Special"))):
		battle.debug("Battery boost")
		return battle.chainModify([5325, 4096])
	return null
