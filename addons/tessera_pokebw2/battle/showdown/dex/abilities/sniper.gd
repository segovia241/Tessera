extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_damage(battle: Variant, damage: Variant = null, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if JS.getp(target.getMoveHitData(move), "crit"):
		battle.debug("Sniper boost")
		return battle.chainModify(1.5)
	return null
