extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_move(battle: Variant, move: Variant = null) -> Variant:
	if JS.truthy(JS.getp(move, "secondaries")):
		battle.debug("doubling secondary chance")
		var _it1: Variant = JS.getp(move, "secondaries")
		var _i2: Variant = 0
		while _i2 < _it1.size():
			var secondary: Variant = _it1[_i2]
			_i2 += 1
			if JS.truthy(JS.getp(secondary, "chance")):
				JS.setp(secondary, "chance", JS.getp(secondary, "chance") * 2)
	if JS.truthy((null if JS.nullish(JS.getp(move, "self")) else JS.getp(JS.getp(move, "self"), "chance"))):
		JS.setp(JS.getp(move, "self"), "chance", JS.getp(JS.getp(move, "self"), "chance") * 2)
	return null
