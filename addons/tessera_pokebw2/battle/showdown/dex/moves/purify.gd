extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	if not (target.cureStatus()):
		battle.add("-fail", source)
		battle.attrLastMove("[still]")
		return battle.NOT_FAIL
	battle.heal(JS.ceil_((source.maxhp * 0.5)), source)
	return null
