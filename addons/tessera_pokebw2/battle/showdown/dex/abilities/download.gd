extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	var totaldef: Variant = 0
	var totalspd: Variant = 0
	var _it1: Variant = pokemon.foes()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var target: Variant = _it1[_i2]
		_i2 += 1
		totaldef = totaldef + target.getStat("def", false, true)
		totalspd = totalspd + target.getStat("spd", false, true)
	if ((JS.truthy(totaldef)) and ((totaldef >= totalspd))):
		battle.boost({"spa": 1})
	elif JS.truthy(totalspd):
		battle.boost({"atk": 1})
	return null
