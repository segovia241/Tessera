extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_move(battle: Variant, move: Variant = null) -> Variant:
	if (not (JS.getp(move, "category") == "Status")):
		battle.debug("Adding Stench flinch")
		if not (JS.truthy(JS.getp(move, "secondaries"))):
			JS.setp(move, "secondaries", [])
		var _it1: Variant = JS.getp(move, "secondaries")
		var _i2: Variant = 0
		while _i2 < _it1.size():
			var secondary: Variant = _it1[_i2]
			_i2 += 1
			if JS.seq(JS.getp(secondary, "volatileStatus"), "flinch"):
				return null
		JS.getp(move, "secondaries").append({"chance": 10, "volatileStatus": "flinch"})
	return null
