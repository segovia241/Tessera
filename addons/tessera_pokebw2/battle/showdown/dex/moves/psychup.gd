extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	var i: Variant = null
	for _k1: Variant in JS.keys(target.boosts):
		i = _k1
		JS.setp(source.boosts, i, JS.getp(target.boosts, i))
	var volatilesToCopy: Variant = ["dragoncheer", "focusenergy", "gmaxchistrike", "laserfocus"]
	var _it2: Variant = volatilesToCopy
	var _i3: Variant = 0
	while _i3 < _it2.size():
		var volatile: Variant = _it2[_i3]
		_i3 += 1
		source.removeVolatile(volatile)
	var _it4: Variant = volatilesToCopy
	var _i5: Variant = 0
	while _i5 < _it4.size():
		var volatile_2: Variant = _it4[_i5]
		_i5 += 1
		if JS.truthy(JS.getp(target.volatiles, volatile_2)):
			source.addVolatile(volatile_2)
			if (volatile_2 == "gmaxchistrike"):
				JS.setp(JS.getp(source.volatiles, volatile_2), "layers", JS.getp(JS.getp(target.volatiles, volatile_2), "layers"))
			if (volatile_2 == "dragoncheer"):
				JS.setp(JS.getp(source.volatiles, volatile_2), "hasDragonType", JS.getp(JS.getp(target.volatiles, volatile_2), "hasDragonType"))
	battle.add("-copyboost", source, target, "[from] move: Psych Up")
	return null
