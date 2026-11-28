extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_boost(battle: Variant, boost: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((((((not (source)) or (JS.seq(target, source)))) or (not (JS.truthy(boost))))) or ((JS.getp(effect, "name") == "Mirror Armor"))):
		return null
	var b: Variant = null
	for _k1: Variant in JS.keys(boost):
		b = _k1
		if (JS.to_num(JS.getp(boost, b)) < 0):
			if JS.seq(JS.getp(target.boosts, b), -6):
				continue
			var negativeBoost: Variant = {}
			JS.setp(negativeBoost, b, JS.getp(boost, b))
			JS.del(boost, b)
			if JS.truthy(source.hp):
				battle.add("-ability", target, "Mirror Armor")
				battle.boost(negativeBoost, source, target, JS.NULL, true)
	return null
