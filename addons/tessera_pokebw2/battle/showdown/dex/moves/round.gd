extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func base_power_callback(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if (JS.getp(move, "sourceEffect") == "round"):
		battle.debug("BP doubled")
		return (JS.getp(move, "basePower") * 2)
	return JS.getp(move, "basePower")

func on_try(battle: Variant, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	var _it1: Variant = battle.queue.list
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var action: Variant = _it1[_i2]
		_i2 += 1
		if ((((((not (JS.getp(action, "pokemon"))) or (not (JS.truthy(JS.getp(action, "move")))))) or (JS.getp(action, "maxMove")))) or (JS.getp(action, "zmove"))):
			continue
		if JS.seq(JS.getp(JS.getp(action, "move"), "id"), "round"):
			battle.queue.prioritizeAction(action, move)
			return null
	return null
