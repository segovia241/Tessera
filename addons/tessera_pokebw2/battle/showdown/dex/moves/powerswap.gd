extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	var targetBoosts: Variant = {}
	var sourceBoosts: Variant = {}
	var atkSpa: Variant = ["atk", "spa"]
	var _it1: Variant = atkSpa
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var stat: Variant = _it1[_i2]
		_i2 += 1
		JS.setp(targetBoosts, stat, JS.getp(target.boosts, stat))
		JS.setp(sourceBoosts, stat, JS.getp(source.boosts, stat))
	source.setBoost(targetBoosts)
	target.setBoost(sourceBoosts)
	battle.add("-swapboost", source, target, "atk, spa", "[from] move: Power Swap")
	return null
