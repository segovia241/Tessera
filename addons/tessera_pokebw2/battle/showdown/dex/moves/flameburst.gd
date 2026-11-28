extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	var _it1: Variant = target.adjacentAllies()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var ally: Variant = _it1[_i2]
		_i2 += 1
		battle.damage(JS.div(ally.baseMaxhp, 16), ally, source, battle.dex.conditions.get_("Flame Burst"))
	return null

func on_after_sub_damage(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	var _it1: Variant = target.adjacentAllies()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var ally: Variant = _it1[_i2]
		_i2 += 1
		battle.damage(JS.div(ally.baseMaxhp, 16), ally, source, battle.dex.conditions.get_("Flame Burst"))
	return null
