extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_source_after_faint(battle: Variant, length: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((null if JS.nullish(effect) else JS.getp(effect, "effectType")) == "Move"):
		var bestStat: Variant = source.getBestStat(true, true)
		battle.boost({JS.key(bestStat): length}, source)
	return null
