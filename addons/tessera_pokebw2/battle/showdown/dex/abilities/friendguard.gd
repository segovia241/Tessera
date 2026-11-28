extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_any_modify_damage(battle: Variant, damage: Variant = null, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if (((not JS.seq(target, JS.getp(battle.effectState, "target")))) and (target.isAlly(JS.getp(battle.effectState, "target")))):
		battle.debug("Friend Guard weaken")
		return battle.chainModify(0.75)
	return null
