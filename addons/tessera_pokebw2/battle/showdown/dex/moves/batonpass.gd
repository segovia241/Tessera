extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, target: Variant = null) -> Variant:
	if ((not (JS.truthy(battle.canSwitch(target.side)))) or (JS.truthy(JS.getp(target.volatiles, "commanded")))):
		battle.attrLastMove("[still]")
		battle.add("-fail", target)
		return battle.NOT_FAIL
	return null

func self__on_hit(battle: Variant, source: Variant = null) -> Variant:
	source.skipPursuit = true
	return null
