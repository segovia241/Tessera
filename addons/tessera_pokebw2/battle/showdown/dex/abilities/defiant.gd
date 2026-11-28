extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_after_each_boost(battle: Variant, boost: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((not (source)) or (target.isAlly(source))):
		return null
	var statsLowered: Variant = false
	var i: Variant = null
	for _k1: Variant in JS.keys(boost):
		i = _k1
		if (JS.to_num(JS.getp(boost, i)) < 0):
			statsLowered = true
	if statsLowered:
		battle.boost({"atk": 2}, target, target, JS.NULL, false, true)
	return null
