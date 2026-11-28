extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_base_power(battle: Variant, basePower: Variant = null, pokemon: Variant = null) -> Variant:
	var boosted: Variant = true
	var _it1: Variant = battle.getAllActive()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var target: Variant = _it1[_i2]
		_i2 += 1
		if JS.seq(target, pokemon):
			continue
		if JS.truthy(battle.queue.willMove(target)):
			boosted = false
			break
	if boosted:
		battle.debug("Analytic boost")
		return battle.chainModify([5325, 4096])
	return null
