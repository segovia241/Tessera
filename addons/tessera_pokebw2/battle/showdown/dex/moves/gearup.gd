extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit_side(battle: Variant, side: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	var _f4: Variant = func(target: Variant = null) -> Variant:
		var _t1: Variant = target.hasAbility(["plus", "minus"])
		var _t3: Variant = _t1
		if (_t3):
			var _t2: Variant = (not JS.truthy(JS.getp(target.volatiles, "maxguard")))
			_t3 = ((_t2 if (_t2) else battle.runEvent("TryHit", target, source, move)))
		return (_t3)
	var targets: Variant = JS.filter(side.allies(), _f4)
	if not (JS.truthy(targets.size())):
		return false
	var didSomething: Variant = false
	var _it5: Variant = targets
	var _i6: Variant = 0
	while _i6 < _it5.size():
		var target_2: Variant = _it5[_i6]
		_i6 += 1
		var _t7: Variant = battle.boost({"atk": 1, "spa": 1}, target_2, source, move, false, true)
		didSomething = (_t7 if JS.truthy(_t7) else didSomething)
	return didSomething
