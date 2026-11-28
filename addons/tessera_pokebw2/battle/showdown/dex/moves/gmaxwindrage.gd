extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func self__on_hit(battle: Variant, source: Variant = null) -> Variant:
	var success: Variant = false
	var removeAll: Variant = ["spikes", "toxicspikes", "stealthrock", "stickyweb", "gmaxsteelsurge"]
	var removeTarget: Variant = ([] + ["reflect"] + ["lightscreen"] + ["auroraveil"] + ["safeguard"] + ["mist"] + JS.iter(removeAll))
	var _it1: Variant = removeTarget
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var targetCondition: Variant = _it1[_i2]
		_i2 += 1
		if source.side.foe.removeSideCondition(targetCondition):
			if not (JS.includes(removeAll, targetCondition)):
				continue
			battle.add("-sideend", source.side.foe, JS.getp(battle.dex.conditions.get_(targetCondition), "name"), "[from] move: G-Max Wind Rage", ("[of] " + JS.string(source)))
			success = true
	var _it3: Variant = removeAll
	var _i4: Variant = 0
	while _i4 < _it3.size():
		var sideCondition: Variant = _it3[_i4]
		_i4 += 1
		if source.side.removeSideCondition(sideCondition):
			battle.add("-sideend", source.side, JS.getp(battle.dex.conditions.get_(sideCondition), "name"), "[from] move: G-Max Wind Rage", ("[of] " + JS.string(source)))
			success = true
	battle.field.clearTerrain()
	return success
