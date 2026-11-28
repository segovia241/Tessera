extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func self__on_hit(battle: Variant, source: Variant = null) -> Variant:
	var _it1: Variant = source.side.foeSidesWithConditions()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var side: Variant = _it1[_i2]
		_i2 += 1
		side.addSideCondition("gmaxcannonade")
	return null

func condition__on_side_start(battle: Variant, targetSide: Variant = null) -> Variant:
	battle.add("-sidestart", targetSide, "G-Max Cannonade")
	return null

func condition__on_residual(battle: Variant, target: Variant = null) -> Variant:
	if not (target.hasType("Water")):
		battle.damage(JS.div(target.baseMaxhp, 6), target)
	return null

func condition__on_side_end(battle: Variant, targetSide: Variant = null) -> Variant:
	battle.add("-sideend", targetSide, "G-Max Cannonade")
	return null
