extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_boost(battle: Variant, boost: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((source) and (JS.seq(target, source))):
		return null
	var showMsg: Variant = false
	var i: Variant = null
	for _k1: Variant in JS.keys(boost):
		i = _k1
		if (JS.to_num(JS.getp(boost, i)) < 0):
			JS.del(boost, i)
			showMsg = true
	if ((((showMsg) and (not (JS.truthy(JS.getp((effect), "secondaries")))))) and ((not JS.seq(JS.getp(effect, "id"), "octolock")))):
		battle.add("-fail", target, "unboost", "[from] ability: Full Metal Body", ("[of] " + JS.string(target)))
	return null
