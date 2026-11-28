extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_after_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if not (JS.getp(move, "hasSheerForce")):
		var _it1: Variant = source.side.foeSidesWithConditions()
		var _i2: Variant = 0
		while _i2 < _it1.size():
			var side: Variant = _it1[_i2]
			_i2 += 1
			side.addSideCondition("stealthrock")
	return null

func on_after_sub_damage(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((not (JS.getp(move, "hasSheerForce"))) and (JS.truthy(source.hp))):
		var _it1: Variant = source.side.foeSidesWithConditions()
		var _i2: Variant = 0
		while _i2 < _it1.size():
			var side: Variant = _it1[_i2]
			_i2 += 1
			side.addSideCondition("stealthrock")
	return null
