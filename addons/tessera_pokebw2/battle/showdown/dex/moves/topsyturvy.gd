extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, target: Variant = null) -> Variant:
	var success: Variant = false
	var i: Variant = null
	for _k1: Variant in JS.keys(target.boosts):
		i = _k1
		if JS.seq(JS.getp(target.boosts, i), 0):
			continue
		JS.setp(target.boosts, i, (-JS.to_num(JS.getp(target.boosts, i))))
		success = true
	if not (success):
		return false
	battle.add("-invertboost", target, "[from] move: Topsy-Turvy")
	return null
