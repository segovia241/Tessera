extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_boost(battle: Variant, boost: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((source) and (JS.seq(target, source))):
		return null
	if ((JS.truthy(JS.getp(boost, "accuracy"))) and ((JS.to_num(JS.getp(boost, "accuracy")) < 0))):
		JS.del(boost, "accuracy")
		if not (JS.truthy(JS.getp((effect), "secondaries"))):
			battle.add("-fail", target, "unboost", "accuracy", "[from] ability: Mind's Eye", ("[of] " + JS.string(target)))
	return null

func on_modify_move(battle: Variant, move: Variant = null) -> Variant:
	JS.setp(move, "ignoreEvasion", true)
	if not (JS.truthy(JS.getp(move, "ignoreImmunity"))):
		JS.setp(move, "ignoreImmunity", {})
	if (not JS.seq(JS.getp(move, "ignoreImmunity"), true)):
		JS.setp(JS.getp(move, "ignoreImmunity"), "Fighting", true)
		JS.setp(JS.getp(move, "ignoreImmunity"), "Normal", true)
	return null
