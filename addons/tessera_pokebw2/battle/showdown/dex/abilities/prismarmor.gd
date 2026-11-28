extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_source_modify_damage(battle: Variant, damage: Variant = null, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if (JS.to_num(JS.getp(target.getMoveHitData(move), "typeMod")) > 0):
		battle.debug("Prism Armor neutralize")
		return battle.chainModify(0.75)
	return null
