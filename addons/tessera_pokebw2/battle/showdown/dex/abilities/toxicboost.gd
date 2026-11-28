extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_base_power(battle: Variant, basePower: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if ((((JS.seq(attacker.status, "psn")) or (JS.seq(attacker.status, "tox")))) and ((JS.getp(move, "category") == "Physical"))):
		return battle.chainModify(1.5)
	return null
