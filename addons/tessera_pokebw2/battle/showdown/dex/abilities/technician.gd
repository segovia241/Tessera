extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_base_power(battle: Variant, basePower: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	var basePowerAfterMultiplier: Variant = battle.modify(basePower, JS.getp(battle.event, "modifier"))
	battle.debug(("Base Power: " + JS.string(basePowerAfterMultiplier)))
	if (basePowerAfterMultiplier <= 60):
		battle.debug("Technician boost")
		return battle.chainModify(1.5)
	return null
