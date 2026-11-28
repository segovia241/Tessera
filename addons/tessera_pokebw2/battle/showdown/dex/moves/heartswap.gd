extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	var targetBoosts: Variant = {}
	var sourceBoosts: Variant = {}
	var i: Variant = null
	for _k1: Variant in JS.keys(target.boosts):
		i = _k1
		JS.setp(targetBoosts, i, JS.getp(target.boosts, i))
		JS.setp(sourceBoosts, i, JS.getp(source.boosts, i))
	target.setBoost(sourceBoosts)
	source.setBoost(targetBoosts)
	battle.add("-swapboost", source, target, "[from] move: Heart Swap")
	return null
